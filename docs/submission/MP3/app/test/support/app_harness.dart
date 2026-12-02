import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ondevice_image_capstone/app/app_router.dart';
import 'package:ondevice_image_capstone/app/app_theme.dart';
import 'package:ondevice_image_capstone/data/analysis_history_store.dart';
import 'package:ondevice_image_capstone/service/analysis_service.dart';
import 'package:ondevice_image_capstone/service/image_input_service.dart';

import 'fakes.dart';

/// 실제 라우터·테마에 가짜 서비스를 끼워 앱 실행
/// (버튼이 다 보이도록 폰 크기 화면 사용, navigator 반환)
Future<NavigatorState> pumpRoutedApp(
  WidgetTester tester, {
  required AnalysisHistoryStore store,
  ImageInputService? inputService,
  AnalysisService? analysisService,
}) async {
  await tester.binding.setSurfaceSize(const Size(800, 1400));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final navigatorKey = GlobalKey<NavigatorState>();
  final router = AppRouter(
    inputService: inputService ?? ImageInputService(imagePicker: FakePicker()),
    analysisService:
        analysisService ?? AnalysisService(FakeOcr(), FakeClassifier()),
    historyStore: store,
  );
  await tester.pumpWidget(
    MaterialApp(
      navigatorKey: navigatorKey,
      theme: AppTheme.light,
      initialRoute: AppRoutes.home,
      onGenerateRoute: router.onGenerateRoute,
    ),
  );
  return navigatorKey.currentState!;
}

/// 메모리 저장소 기반 이력 저장소 (테스트 끝나면 정리)
Future<AnalysisHistoryStore> loadedStore([MemoryStorage? storage]) async {
  final store = AnalysisHistoryStore(storage: storage ?? MemoryStorage());
  addTearDown(store.dispose);
  await store.load();
  return store;
}
