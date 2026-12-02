import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// 이력 JSON 파일 읽기·쓰기 (앱 전용 저장 폴더)
/// 쓰기는 임시 파일 → 교체 순서라 중간에 꺼져도 기존 파일 유지
class FileHistoryStorage {
  Future<File> _file() async {
    final directory = await getApplicationSupportDirectory();
    await directory.create(recursive: true);
    return File('${directory.path}/analysis_history.json');
  }

  Future<String?> read() async {
    final file = await _file();
    if (!await file.exists()) return null;
    return file.readAsString();
  }

  Future<void> write(String value) async {
    final file = await _file();
    final temporary = File('${file.path}.tmp');
    await temporary.writeAsString(value, flush: true);
    await temporary.rename(file.path);
  }
}
