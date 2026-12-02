import 'analysis_method.dart';

/// 분석 한 번의 결과
class AnalysisResult {
  const AnalysisResult({
    required this.method,
    required this.sourceName,
    required this.title,
    required this.content,
    required this.duration,
    required this.createdAt,
    this.confidence,
    this.imagePath,
  });

  final AnalysisMethod method;
  final String sourceName;
  final String title;
  final String content;
  final Duration duration;
  final DateTime createdAt;
  final double? confidence;

  /// 결과 화면 미리보기용. 저장 안 함
  final String? imagePath;
}
