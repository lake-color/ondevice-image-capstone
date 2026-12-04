import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../domain/analysis_history.dart';
import '../domain/analysis_result.dart';
import '../domain/exceptions.dart';
import 'history_storage.dart';

/// 분석 이력 관리
/// - 파일에서 불러오기 / 추가 / 삭제
/// - 바뀌면 화면에 알림 (ChangeNotifier)
/// - 불러오기에 실패하면 기존 파일을 덮어쓰지 않음
class AnalysisHistoryStore extends ChangeNotifier {
  AnalysisHistoryStore({FileHistoryStorage? storage})
    : _storage = storage ?? FileHistoryStorage();

  final FileHistoryStorage _storage;
  List<AnalysisHistory> _entries = [];
  Future<void> _pending = Future.value();
  bool _loaded = false;
  String? _loadError;

  List<AnalysisHistory> get entries => List.unmodifiable(_entries);
  bool get isLoaded => _loaded;
  String? get loadError => _loadError;

  // 작업을 순서대로 실행 (늦게 끝난 쓰기가 최신 데이터를 덮지 않도록)
  Future<void> _enqueue(Future<void> Function() operation) {
    final task = _pending.then((_) => operation());
    _pending = task.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return task;
  }

  Future<void> load() => _enqueue(_load);

  /// 이력 파일 읽기. 이미 불러왔으면 생략, 실패하면 loadError만 설정
  Future<void> _load() async {
    if (_loaded) return;
    _loadError = null;
    try {
      final source = await _storage.read();
      final entries = <AnalysisHistory>[];
      if (source != null) {
        final document = jsonDecode(source) as Map<String, dynamic>;
        if (document['version'] != 1) {
          throw const FormatException('Unsupported history version');
        }
        for (final item in document['entries'] as List<dynamic>) {
          final json = item as Map<String, dynamic>;
          entries.add(
            AnalysisHistory(
              id: json['id'] as String,
              result: AnalysisResult.fromJson(
                json['result'] as Map<String, dynamic>,
              ),
            ),
          );
        }
      }
      _entries = entries;
      _loaded = true;
    } catch (_) {
      // 읽지 못한 파일은 빈 이력으로 덮어쓰지 않고 그대로 보존
      _loadError = '저장된 이력을 불러오지 못했어요. 다시 시도해 주세요.';
    }
    notifyListeners();
  }

  /// 추가·삭제 공통 처리
  /// 불러오기 → 목록 변경 → 파일 저장 → 저장 성공 시에만 메모리 반영
  Future<void> _change(
    List<AnalysisHistory> Function(List<AnalysisHistory>) transform,
  ) => _enqueue(() async {
    await _load();
    if (!_loaded) throw HistoryStorageException(_loadError!);
    final next = transform(List.of(_entries));
    try {
      await _storage.write(
        jsonEncode({
          'version': 1,
          'entries': [
            for (final entry in next)
              {'id': entry.id, 'result': entry.result.toJson()},
          ],
        }),
      );
    } catch (_) {
      throw const HistoryStorageException(
        '이력을 저장하지 못했어요. 저장 공간을 확인하고 다시 시도해 주세요.',
      );
    }
    _entries = next;
    notifyListeners();
  });

  /// 새 결과를 맨 앞에 추가. ID는 생성 시각 기준 (겹치면 -1, -2 …)
  Future<void> add(AnalysisResult result) => _change((entries) {
    final base = result.createdAt.microsecondsSinceEpoch.toString();
    var id = base;
    var suffix = 1;
    while (entries.any((entry) => entry.id == id)) {
      id = '$base-${suffix++}';
    }
    return [AnalysisHistory(id: id, result: result), ...entries];
  });

  /// ID로 이력 삭제
  Future<void> delete(String id) => _change((entries) {
    entries.removeWhere((entry) => entry.id == id);
    return entries;
  });
}
