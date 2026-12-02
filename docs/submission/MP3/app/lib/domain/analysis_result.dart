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

  // 이력 파일 저장 형식 (imagePath 제외)
  Map<String, Object?> toJson() => {
    'method': method.name,
    'sourceName': sourceName,
    'title': title,
    'content': content,
    'durationMicroseconds': duration.inMicroseconds,
    'createdAt': createdAt.toIso8601String(),
    'confidence': confidence,
  };

  factory AnalysisResult.fromJson(Map<String, dynamic> json) {
    return AnalysisResult(
      method: AnalysisMethod.values.byName(json['method'] as String),
      sourceName: json['sourceName'] as String,
      title: json['title'] as String,
      content: json['content'] as String,
      duration: Duration(microseconds: json['durationMicroseconds'] as int),
      createdAt: DateTime.parse(json['createdAt'] as String),
      confidence: (json['confidence'] as num?)?.toDouble(),
    );
  }

  /// 공유할 때 보내는 텍스트
  String get shareText {
    final confidence = this.confidence;
    return [
      title,
      content,
      if (confidence != null) '신뢰도: ${(confidence * 100).toStringAsFixed(1)}%',
      '분석 시간: ${duration.inMilliseconds}ms',
    ].join('\n');
  }
}
