import 'package:flutter/material.dart';

import '../data/analysis_history_store.dart';
import '../service/analysis_service.dart';
import '../service/image_input_service.dart';
import '../service/ocr_analyzer.dart';
import '../service/mobilenet_classifier.dart';
import 'app_router.dart';
import 'app_theme.dart';

/// 앱 루트. 서비스·이력 저장소를 만들어 라우터에 연결
class App extends StatefulWidget {
  const App({super.key});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  late final AnalysisHistoryStore _historyStore;
  late final AppRouter _router;

  @override
  void initState() {
    super.initState();
    _historyStore = AnalysisHistoryStore();
    _historyStore.load();
    _router = AppRouter(
      inputService: ImageInputService(),
      analysisService: AnalysisService(
        const MlKitOcrAnalyzer(),
        MobileNetClassifier(),
      ),
      historyStore: _historyStore,
    );
  }

  @override
  void dispose() {
    _historyStore.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '온디바이스 이미지 분석',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      initialRoute: AppRoutes.home,
      onGenerateRoute: _router.onGenerateRoute,
    );
  }
}
