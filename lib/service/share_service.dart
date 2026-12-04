import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../domain/analysis_result.dart';

/// 결과 텍스트로 OS 공유 시트 열기
/// (시트 자체가 피드백이라 실패만 알림)
Future<void> shareResult(BuildContext context, AnalysisResult result) async {
  final messenger = ScaffoldMessenger.of(context);
  // iPad는 팝오버 위치 기준 사각형이 필요함
  final box = context.findRenderObject() as RenderBox?;
  final origin = box == null || !box.hasSize
      ? null
      : box.localToGlobal(Offset.zero) & box.size;
  try {
    await SharePlus.instance.share(
      ShareParams(text: result.shareText, sharePositionOrigin: origin),
    );
  } catch (_) {
    messenger.showSnackBar(
      const SnackBar(content: Text('공유 화면을 열지 못했습니다. 다시 시도해 주세요.')),
    );
  }
}
