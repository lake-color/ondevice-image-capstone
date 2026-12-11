import 'package:flutter_test/flutter_test.dart';
import 'package:ondevice_image_capstone/data/analysis_history_store.dart';

import '../support/fakes.dart';

void main() {
  test('saved entries survive reopening and deletion', () async {
    final storage = MemoryStorage();
    final store = AnalysisHistoryStore(storage: storage);
    addTearDown(store.dispose);
    await store.load();
    final first = sampleResult('한글\nOCR 텍스트');
    final second = sampleResult('고양이', confidence: 0.95);
    await store.add(first);
    await store.add(second);

    // 앱 재시작: 같은 파일로 새로 열면 최신순으로 복원
    final reopened = AnalysisHistoryStore(storage: storage);
    addTearDown(reopened.dispose);
    await reopened.load();
    expect(reopened.entries.map((entry) => entry.result.content), [
      second.content,
      first.content,
    ]);

    await reopened.delete(reopened.entries.first.id);
    final afterDelete = AnalysisHistoryStore(storage: storage);
    addTearDown(afterDelete.dispose);
    await afterDelete.load();
    expect(afterDelete.entries.single.result.content, first.content);
  });
}
