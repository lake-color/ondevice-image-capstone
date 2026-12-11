import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:ondevice_image_capstone/data/history_storage.dart';
import 'package:ondevice_image_capstone/domain/analysis_method.dart';
import 'package:ondevice_image_capstone/domain/analysis_result.dart';
import 'package:ondevice_image_capstone/service/image_input_service.dart';
import 'package:ondevice_image_capstone/service/mobilenet_classifier.dart';
import 'package:ondevice_image_capstone/service/ocr_analyzer.dart';

// 가짜 객체는 실제 클래스를 바로 implements
// (Dart 클래스는 모두 인터페이스라 별도 추상 타입 불필요)

class FakeOcr implements MlKitOcrAnalyzer {
  FakeOcr({this.error});

  final Object? error;

  @override
  Future<String> recognize(ImageInput input) async {
    if (error != null) throw error!;
    return '인식된 글자';
  }
}

class FakeClassifier implements MobileNetClassifier {
  FakeClassifier({this.label = 'tabby', this.confidence = 0.9});

  final String label;
  final double confidence;

  @override
  Future<ClassificationOutput> classify(ImageInput input) async =>
      ClassificationOutput(label: label, confidence: confidence);
}

/// 메모리 이력 파일
class MemoryStorage implements FileHistoryStorage {
  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String value) async => this.value = value;
}

/// 사진 선택기 대역: [file] 반환 또는 [error] 던짐
class FakePicker extends Fake implements ImagePicker {
  FakePicker({this.file, this.error});

  final XFile? file;
  final PlatformException? error;

  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async {
    if (error != null) throw error!;
    return file;
  }
}

const sampleInput = ImageInput(name: 'photo.jpg', path: '/tmp/photo.jpg');

AnalysisResult sampleResult(String content, {double? confidence}) =>
    AnalysisResult(
      method: confidence == null
          ? AnalysisMethod.ocr
          : AnalysisMethod.imageClassification,
      sourceName: '사진.jpg',
      title: confidence == null ? '인식된 텍스트' : '분류 결과',
      content: content,
      duration: const Duration(microseconds: 123456),
      createdAt: DateTime.utc(2026, 10, 27),
      confidence: confidence,
    );

/// 공유 시트 대신 공유 플러그인 호출만 기록
List<MethodCall> mockShareChannel(WidgetTester tester) {
  const channel = MethodChannel('dev.fluttercommunity.plus/share');
  final calls = <MethodCall>[];
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(channel, (call) async {
    calls.add(call);
    return 'dev.fluttercommunity.plus/share/unavailable';
  });
  addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
  return calls;
}
