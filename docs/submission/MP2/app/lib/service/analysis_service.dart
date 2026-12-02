import '../domain/analysis_method.dart';
import '../domain/analysis_result.dart';
import 'image_input_service.dart';
import 'mobilenet_classifier.dart';
import 'ocr_analyzer.dart';

/// 분석 요청 (방식 + 사진)
class AnalysisRequest {
  const AnalysisRequest({required this.method, required this.input});

  final AnalysisMethod method;
  final ImageInput input;
}

/// 방식에 맞는 분석기를 호출해 결과 생성 (처리 시간도 여기서 측정)
class AnalysisService {
  const AnalysisService(this._ocr, this._classifier);

  final MlKitOcrAnalyzer _ocr;
  final MobileNetClassifier _classifier;

  Future<AnalysisResult> analyze(AnalysisRequest request) async {
    final stopwatch = Stopwatch()..start();

    final (title, content, confidence) = switch (request.method) {
      AnalysisMethod.ocr => (
        '인식된 텍스트',
        await _ocr.recognize(request.input),
        null,
      ),
      AnalysisMethod.imageClassification => await _classify(request.input),
    };

    stopwatch.stop();
    return AnalysisResult(
      method: request.method,
      sourceName: request.input.name,
      imagePath: request.input.path,
      title: title,
      content: content,
      confidence: confidence,
      duration: stopwatch.elapsed,
      createdAt: DateTime.now(),
    );
  }

  Future<(String, String, double?)> _classify(ImageInput input) async {
    final output = await _classifier.classify(input);
    return ('분류 결과', output.label, output.confidence);
  }
}
