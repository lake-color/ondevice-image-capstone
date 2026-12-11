import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ondevice_image_capstone/app/app_theme.dart';
import 'package:ondevice_image_capstone/page/result_page.dart';

import '../support/fakes.dart';

void main() {
  testWidgets('share opens the OS share sheet with the result text', (
    tester,
  ) async {
    final calls = mockShareChannel(tester);
    final result = sampleResult('tabby', confidence: 0.9);
    await tester.binding.setSurfaceSize(const Size(800, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: ResultPage(result: result),
      ),
    );

    await tester.tap(find.text('결과 공유하기'));
    await tester.pumpAndSettle();

    expect(calls.single.method, 'share');
    expect((calls.single.arguments as Map)['text'], result.shareText);
  });
}
