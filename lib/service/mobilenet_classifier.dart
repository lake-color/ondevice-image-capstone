import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

import '../domain/exceptions.dart';
import 'image_input_service.dart';

// 내장 모델 MobileNetV3 Small
// 입력: 224x224 RGB float32 / 출력: ImageNet logits 1001개 (0번은 background)
const classificationInputSize = 224;
const classificationLabelCount = 1001;

/// 분류 결과 (라벨 + 신뢰도)
class ClassificationOutput {
  const ClassificationOutput({required this.label, required this.confidence});
  final String label;
  final double confidence;
}

/// 내장 모델로 사진 분류
///
/// 흐름: 모델·라벨 로드(캐시) → 백그라운드 isolate → 전처리 → 추론 → 후처리
/// 각 단계는 아래 최상위 함수로 분리
class MobileNetClassifier {
  static const modelAsset = 'assets/models/mobilenet_v3_small.tflite';
  static const labelsAsset = 'assets/models/imagenet_labels.txt';
  Future<(Uint8List, List<String>)>? _assets;

  // 모델·라벨 로드. 실패하면 캐시를 비워 다음에 다시 시도
  Future<(Uint8List, List<String>)> _loadAssets() async {
    try {
      final model = await rootBundle.load(modelAsset);
      final labels = parseClassificationLabels(
        await rootBundle.loadString(labelsAsset),
      );
      return (
        model.buffer.asUint8List(model.offsetInBytes, model.lengthInBytes),
        labels,
      );
    } catch (_) {
      _assets = null;
      throw const AnalysisException('분류 모델을 불러오지 못했습니다. 앱을 다시 실행해 주세요.');
    }
  }

  /// 사진 분류. 실패는 모두 AnalysisException으로 변환
  Future<ClassificationOutput> classify(ImageInput input) async {
    try {
      final (model, labels) = await (_assets ??= _loadAssets());
      return await compute(_classify, (model, labels, input.path));
    } on AnalysisException {
      rethrow;
    } catch (_) {
      throw const AnalysisException('사진을 분류하지 못했습니다. 다른 사진으로 다시 시도해 주세요.');
    }
  }
}

// isolate 진입점. 디코딩·추론을 UI 스레드 밖에서 처리
ClassificationOutput _classify((Uint8List, List<String>, String) request) {
  final (model, labels, path) = request;
  final file = File(path);
  // 너무 큰 파일은 거부 (메모리 보호)
  if (file.lengthSync() > 32 * 1024 * 1024) {
    throw const AnalysisException('사진 파일이 너무 큽니다. 32MB 이하 사진을 선택해 주세요.');
  }
  final input = prepareClassificationInput(file.readAsBytesSync());
  final logits = _runInference(model, input);
  return decodeClassificationOutput(logits, labels);
}

/// 라벨 파일 → 줄 단위 목록 (인덱스 = 모델 출력 번호)
List<String> parseClassificationLabels(String source) =>
    source.trim().split(RegExp(r'\r?\n'));

/// 전처리: 디코딩 → EXIF 방향 적용 → 가운데 정사각형 자르기 → 224로 축소 → 0~1 정규화
/// (모델 메타데이터 기준 mean=0, std=255, RGB float32)
Float32List prepareClassificationInput(Uint8List encoded) {
  final decoder = img.findDecoderForData(encoded);
  final info = decoder?.startDecode(encoded);
  if (info == null) {
    throw const AnalysisException(
      '지원하지 않거나 손상된 사진입니다. JPG 또는 PNG 사진으로 다시 시도해 주세요.',
    );
  }
  // 디코딩 전에 해상도 확인 (메모리 보호)
  if (info.width * info.height > 40000000) {
    throw const AnalysisException('사진 해상도가 너무 큽니다. 4천만 화소 이하 사진을 선택해 주세요.');
  }
  final decoded = decoder!.decodeFrame(0);
  if (decoded == null) {
    throw const AnalysisException('사진을 읽지 못했습니다. 다른 사진으로 다시 시도해 주세요.');
  }
  final oriented = img.bakeOrientation(decoded);
  final side = math.min(oriented.width, oriented.height);
  final cropped = img.copyCrop(
    oriented,
    x: (oriented.width - side) ~/ 2,
    y: (oriented.height - side) ~/ 2,
    width: side,
    height: side,
  );
  // 투명 영역은 미리보기와 같은 흰 배경으로 합성
  final rgb = img.Image(width: side, height: side, numChannels: 3);
  img.fill(rgb, color: img.ColorRgb8(255, 255, 255));
  img.compositeImage(rgb, cropped);
  final resized = img.copyResize(
    rgb,
    width: classificationInputSize,
    height: classificationInputSize,
    interpolation: img.Interpolation.linear,
  );
  final values = Float32List(
    classificationInputSize * classificationInputSize * 3,
  );
  var offset = 0;
  for (final pixel in resized) {
    values[offset++] = pixel.r / 255.0;
    values[offset++] = pixel.g / 255.0;
    values[offset++] = pixel.b / 255.0;
  }
  return values;
}

/// 추론: 요청마다 interpreter 생성, 실패해도 네이티브 자원 해제
List<double> _runInference(Uint8List model, Float32List input) {
  final options = InterpreterOptions()..threads = 2;
  Interpreter? interpreter;
  try {
    interpreter = Interpreter.fromBuffer(model, options: options);
    final output = [List<double>.filled(classificationLabelCount, 0)];
    interpreter.run(input.buffer, output);
    return output.single;
  } finally {
    interpreter?.close();
    options.delete();
  }
}

/// 후처리: 가장 높은 클래스 선택 → softmax 확률로 변환
/// 라벨은 모델 원문 그대로 반환
ClassificationOutput decodeClassificationOutput(
  List<double> logits,
  List<String> labels,
) {
  var best = 0;
  for (var i = 1; i < logits.length; i++) {
    if (logits[i] > logits[best]) best = i;
  }
  // background가 1등이면 사물 없음으로 처리
  if (best == 0) {
    throw const AnalysisException('뚜렷한 사물을 찾지 못했습니다. 사물이 중앙에 보이는 사진을 선택해 주세요.');
  }
  // 최댓값을 빼고 계산 (exp 오버플로 방지)
  final maximum = logits[best];
  final denominator = logits.fold<double>(
    0,
    (sum, value) => sum + math.exp(value - maximum),
  );
  return ClassificationOutput(label: labels[best], confidence: 1 / denominator);
}
