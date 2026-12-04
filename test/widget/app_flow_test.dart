import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:ondevice_image_capstone/service/analysis_service.dart';
import 'package:ondevice_image_capstone/service/image_input_service.dart';

import '../support/app_harness.dart';
import '../support/fakes.dart';

void main() {
  testWidgets(
    'start, pick a photo, analyse, see the result, then find it in history',
    (tester) async {
      final store = await loadedStore();
      await pumpRoutedApp(
        tester,
        store: store,
        inputService: ImageInputService(
          imagePicker: FakePicker(file: XFile('/tmp/picked.jpg')),
        ),
        analysisService: AnalysisService(
          FakeOcr(),
          FakeClassifier(label: 'tabby', confidence: 0.9),
        ),
      );

      // 시작 화면
      expect(find.text('사진 속 정보를\n기기에서 바로 분석해요'), findsOneWidget);
      await tester.tap(find.text('시작하기'));
      await tester.pumpAndSettle();

      // 사진 선택
      expect(find.text('사진 선택'), findsOneWidget);
      await tester.tap(find.text('사진 가져오기'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('갤러리에서 선택'));
      await tester.pumpAndSettle();

      // 로딩 화면을 거쳐 결과 화면으로
      await tester.tap(find.text('사물 분석'));
      await tester.pumpAndSettle();
      expect(find.text('분석 결과'), findsOneWidget);
      expect(find.text('tabby'), findsOneWidget);
      expect(find.text('90%'), findsOneWidget);

      // 사진 선택 화면으로 돌아오면 같은 사진 유지
      await tester.tap(find.text('다른 사진 분석'));
      await tester.pumpAndSettle();
      expect(find.text('사진 선택'), findsOneWidget);
      expect(find.text('분석할 사진을 추가해 주세요'), findsNothing);

      // 결과가 이력에 저장됨
      await tester.tap(find.text('분석 이력 보기'));
      await tester.pumpAndSettle();
      expect(find.text('분석 이력'), findsOneWidget);
      expect(find.text('tabby'), findsOneWidget);

      await tester.tap(find.text('돌아가기'));
      await tester.pumpAndSettle();
      expect(find.text('사진 선택'), findsOneWidget);
    },
  );
}
