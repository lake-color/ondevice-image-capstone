import 'package:flutter_test/flutter_test.dart';
import 'package:ondevice_image_capstone/app/app_router.dart';
import 'package:ondevice_image_capstone/domain/analysis_method.dart';
import 'package:ondevice_image_capstone/domain/exceptions.dart';
import 'package:ondevice_image_capstone/service/analysis_service.dart';

import '../support/app_harness.dart';
import '../support/fakes.dart';

void main() {
  testWidgets('a failed analysis explains why and saves nothing', (
    tester,
  ) async {
    final store = await loadedStore();
    final navigator = await pumpRoutedApp(
      tester,
      store: store,
      analysisService: AnalysisService(
        FakeOcr(error: const AnalysisException('사진에서 인식할 텍스트를 찾지 못했습니다.')),
        FakeClassifier(),
      ),
    );

    navigator.pushNamed(
      AppRoutes.loading,
      arguments: const AnalysisRequest(
        method: AnalysisMethod.ocr,
        input: sampleInput,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('인식 불가'), findsOneWidget);
    expect(find.text('사진에서 인식할 텍스트를 찾지 못했습니다.'), findsOneWidget);
    expect(store.entries, isEmpty);
  });
}
