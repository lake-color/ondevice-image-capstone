import 'package:flutter/material.dart';

import '../data/analysis_history_store.dart';
import '../domain/analysis_result.dart';
import '../page/analysis_page.dart';
import '../page/history_page.dart';
import '../page/loading_page.dart';
import '../page/result_page.dart';
import '../page/title_page.dart';
import '../service/analysis_service.dart';
import '../service/image_input_service.dart';

/// 화면 경로 이름
abstract final class AppRoutes {
  static const home = '/';
  static const analysis = '/analysis';
  static const loading = '/loading';
  static const result = '/result';
  static const history = '/history';
}

/// 경로 이름 → 화면 생성 (화면에 필요한 서비스 전달)
class AppRouter {
  const AppRouter({
    required this.inputService,
    required this.analysisService,
    required this.historyStore,
  });

  final ImageInputService inputService;
  final AnalysisService analysisService;
  final AnalysisHistoryStore historyStore;

  Route<void> onGenerateRoute(RouteSettings settings) {
    final Widget page = switch (settings.name) {
      AppRoutes.home => const TitlePage(),
      AppRoutes.analysis => AnalysisPage(inputService: inputService),
      AppRoutes.loading => LoadingPage(
        request: settings.arguments! as AnalysisRequest,
        analysisService: analysisService,
        historyStore: historyStore,
      ),
      AppRoutes.result => ResultPage(
        result: settings.arguments! as AnalysisResult,
      ),
      AppRoutes.history => HistoryPage(historyStore: historyStore),
      // 알 수 없는 경로 → 시작 화면
      _ => const TitlePage(),
    };

    return MaterialPageRoute<void>(builder: (_) => page, settings: settings);
  }
}
