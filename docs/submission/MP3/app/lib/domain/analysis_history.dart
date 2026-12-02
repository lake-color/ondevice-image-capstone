import 'analysis_result.dart';

/// 이력 한 건 (원본 사진은 일부러 저장 안 함)
class AnalysisHistory {
  const AnalysisHistory({required this.id, required this.result});

  final String id;
  final AnalysisResult result;
}
