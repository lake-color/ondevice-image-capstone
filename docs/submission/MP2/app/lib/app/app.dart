import 'package:flutter/material.dart';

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
  late final AppRouter _router;

  @override
  void initState() {
    super.initState();
    _router = AppRouter(
      inputService: ImageInputService(),
      analysisService: AnalysisService(
        const MlKitOcrAnalyzer(),
        MobileNetClassifier(),
      ),
    );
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
