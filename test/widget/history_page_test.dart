import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ondevice_image_capstone/app/app_theme.dart';
import 'package:ondevice_image_capstone/page/history_page.dart';

import '../support/app_harness.dart';
import '../support/fakes.dart';

void main() {
  testWidgets('delete asks first, and only confirming removes the entry', (
    tester,
  ) async {
    final store = await loadedStore();
    await store.add(sampleResult('안녕하세요'));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: HistoryPage(historyStore: store),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('삭제'));
    await tester.pumpAndSettle();
    expect(find.text('이 기록을 삭제할까요?'), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, '취소'));
    await tester.pumpAndSettle();
    expect(store.entries, hasLength(1));

    await tester.tap(find.text('삭제'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, '삭제'));
    await tester.pumpAndSettle();
    expect(store.entries, isEmpty);
    expect(find.text('안녕하세요'), findsNothing);
  });
}
