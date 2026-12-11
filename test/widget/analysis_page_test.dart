import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:ondevice_image_capstone/app/app_theme.dart';
import 'package:ondevice_image_capstone/page/analysis_page.dart';
import 'package:ondevice_image_capstone/service/image_input_service.dart';

import '../support/fakes.dart';

Future<void> pumpAnalysisPage(
  WidgetTester tester,
  FakePicker picker, {
  Future<void> Function()? openSettings,
}) async {
  await tester.binding.setSurfaceSize(const Size(800, 1400));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: AnalysisPage(
        inputService: ImageInputService(
          imagePicker: picker,
          openSettings: openSettings ?? () async {},
        ),
      ),
    ),
  );
}

/// 사진 가져오기 시트를 열고 [option] 선택
Future<void> pickFrom(WidgetTester tester, String option) async {
  await tester.tap(find.text('사진 가져오기'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(option));
  await tester.pumpAndSettle();
}

void main() {
  for (final option in ['카메라로 촬영', '갤러리에서 선택']) {
    testWidgets('a photo from "$option" is displayed', (tester) async {
      await pumpAnalysisPage(
        tester,
        FakePicker(file: XFile('/tmp/picked.jpg')),
      );

      await pickFrom(tester, option);

      expect(find.textContaining('picked.jpg'), findsOneWidget);
      expect(find.byType(Image), findsOneWidget);
    });
  }

  testWidgets('cancelling the picker keeps the page unchanged', (tester) async {
    await pumpAnalysisPage(tester, FakePicker());

    await pickFrom(tester, '갤러리에서 선택');

    expect(find.text('분석할 사진을 추가해 주세요'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final (option, code, title) in [
    ('카메라로 촬영', 'camera_access_denied', '카메라 권한이 필요해요'),
    ('갤러리에서 선택', 'photo_access_denied', '사진 접근 권한이 필요해요'),
  ]) {
    testWidgets('denied access shows guidance and opens settings: $option', (
      tester,
    ) async {
      var settingsOpened = 0;
      await pumpAnalysisPage(
        tester,
        FakePicker(error: PlatformException(code: code)),
        openSettings: () async => settingsOpened++,
      );

      await pickFrom(tester, option);
      expect(find.text(title), findsOneWidget);

      await tester.tap(find.text('설정에서 권한 열기'));
      await tester.pumpAndSettle();
      expect(settingsOpened, 1);
    });
  }
}
