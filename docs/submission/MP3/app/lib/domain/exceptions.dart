/// 앱이 의도해서 던지는 오류. [message]는 사용자에게 그대로 보여 줌
/// (그 밖의 오류는 예상 못 한 것으로 보고 일반 문구 표시)
abstract class AppException implements Exception {
  const AppException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// OCR·분류 결과를 못 얻음
class AnalysisException extends AppException {
  const AnalysisException(super.message);
}

/// 카메라·사진 접근 권한 거부
class ImagePermissionDeniedException extends AppException {
  const ImagePermissionDeniedException() : super('사진에 접근할 권한이 없습니다.');
}

/// 권한 외 이유로 카메라·갤러리 실패
class ImageInputUnavailableException extends AppException {
  const ImageInputUnavailableException() : super('사진을 불러오지 못했습니다. 다시 시도해 주세요.');
}

/// 이력 파일 읽기·쓰기 실패
class HistoryStorageException extends AppException {
  const HistoryStorageException(super.message);
}
