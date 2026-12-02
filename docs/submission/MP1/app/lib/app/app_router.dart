import 'package:flutter/material.dart';

import '../page/analysis_page.dart';
import '../page/title_page.dart';
import '../service/image_input_service.dart';

/// 화면 경로 이름
abstract final class AppRoutes {
  static const home = '/';
  static const analysis = '/analysis';
}

/// 경로 이름 → 화면 생성 (화면에 필요한 서비스 전달)
class AppRouter {
  const AppRouter({required this.inputService});

  final ImageInputService inputService;

  Route<void> onGenerateRoute(RouteSettings settings) {
    final Widget page = switch (settings.name) {
      AppRoutes.home => const TitlePage(),
      AppRoutes.analysis => AnalysisPage(inputService: inputService),
      // 알 수 없는 경로 → 시작 화면
      _ => const TitlePage(),
    };

    return MaterialPageRoute<void>(builder: (_) => page, settings: settings);
  }
}
