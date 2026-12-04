import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

import '../app/app_router.dart';
import '../app/app_theme.dart';
import '../domain/analysis_method.dart';
import '../domain/exceptions.dart';
import '../service/analysis_service.dart';
import '../service/image_input_service.dart';
import 'notice_card.dart';

const _previewAsset = 'assets/images/미리보기 이미지.png';

/// 사진 선택 화면
/// 사진 가져오기 → 분석 방식 선택 → 로딩 화면으로 이동
class AnalysisPage extends StatefulWidget {
  const AnalysisPage({super.key, required this.inputService});

  final ImageInputService inputService;

  @override
  State<AnalysisPage> createState() => _AnalysisPageState();
}

class _AnalysisPageState extends State<AnalysisPage> {
  ImageInput? _input;
  AnalysisMethod _selectedMethod = AnalysisMethod.imageClassification;
  bool _isPicking = false;

  bool get _canAnalyze => _input != null && !_isPicking;

  @override
  void dispose() {
    // 화면을 나가면 사진 임시 사본 삭제
    final input = _input;
    if (input != null) unawaited(widget.inputService.discard(input));
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // 사진 선택
  // ---------------------------------------------------------------------------

  /// 사진 가져오기 전체 흐름
  /// 카메라/갤러리 선택 → 사진 받기 → 화면에 표시
  /// 권한 거부면 설정 안내 창, 그 외 실패는 스낵바
  Future<void> _pickPhoto() async {
    if (_isPicking) return;
    final source = await showModalBottomSheet<ImageSourceType>(
      context: context,
      showDragHandle: true,
      builder: (context) => const _SourceSheet(),
    );
    if (source == null || !mounted) return;

    setState(() => _isPicking = true);
    var permissionDenied = false;
    try {
      final input = await widget.inputService.pick(source);
      if (input != null) await _showPhoto(input);
    } on ImagePermissionDeniedException {
      permissionDenied = true;
    } on ImageInputUnavailableException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } finally {
      if (mounted) setState(() => _isPicking = false);
    }

    // 로딩 표시를 끈 뒤에 띄움 (창 뒤에서 스피너가 계속 돌지 않도록)
    if (permissionDenied && mounted) await _showPermissionDialog(source);
  }

  /// 새 사진으로 교체하고 이전 사진 사본 삭제
  Future<void> _showPhoto(ImageInput input) async {
    // 같은 경로가 재사용될 수 있어 이미지 캐시 비움
    await FileImage(File(input.path)).evict();
    if (!mounted) return;
    final previous = _input;
    setState(() => _input = input);
    // 삭제는 기다리지 않음 (로딩 표시가 늦게 꺼지지 않도록)
    if (previous != null) unawaited(widget.inputService.discard(previous));
  }

  Future<void> _showPermissionDialog(ImageSourceType source) {
    return showDialog<void>(
      context: context,
      builder: (context) => _PermissionDialog(
        source: source,
        onOpenSettings: widget.inputService.openPermissionSettings,
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 분석 시작
  // ---------------------------------------------------------------------------

  /// 선택한 방식으로 로딩 화면 이동
  Future<void> _startAnalysis(AnalysisMethod method) async {
    if (!_canAnalyze) return;
    setState(() => _selectedMethod = method);
    await Navigator.pushNamed(
      context,
      AppRoutes.loading,
      arguments: AnalysisRequest(method: method, input: _input!),
    );
  }

  // ---------------------------------------------------------------------------
  // 화면
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final input = _input;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(30, 64, 30, 30),
              children: [
                // 제목
                Text(
                  '사진 선택',
                  style: textTheme.headlineLarge?.copyWith(fontSize: 34),
                ),
                const SizedBox(height: 6),
                Text(
                  '촬영하거나 갤러리에서 사진을 선택하세요.',
                  style: textTheme.bodyLarge?.copyWith(
                    color: const Color(0xFF737784),
                  ),
                ),
                const SizedBox(height: 32),

                // 사진
                _PhotoArea(
                  imagePath: input?.path,
                  isLoading: _isPicking,
                  onTap: _pickPhoto,
                ),
                if (input != null) ...[
                  const SizedBox(height: 14),
                  Text(
                    input.name,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall,
                  ),
                ],
                const SizedBox(height: 26),

                // 분석 방식
                Row(
                  children: [
                    Expanded(
                      child: _methodButton(AnalysisMethod.imageClassification),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: _methodButton(AnalysisMethod.ocr)),
                  ],
                ),
                const SizedBox(height: 22),

                // 기타 버튼
                FilledButton(
                  onPressed: _isPicking ? null : _pickPhoto,
                  child: Text(input == null ? '사진 가져오기' : '다른 사진 선택'),
                ),
                const SizedBox(height: 14),
                OutlinedButton(
                  onPressed: () =>
                      Navigator.pushNamed(context, AppRoutes.history),
                  child: const Text('분석 이력 보기'),
                ),
                const SizedBox(height: 18),
                Text(
                  '원본 사진은 이력에 저장되지 않습니다.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _methodButton(AnalysisMethod method) {
    return _AnalysisMethodButton(
      method: method,
      selected: method == _selectedMethod,
      onTap: _canAnalyze ? () => _startAnalysis(method) : null,
    );
  }
}

/// 카메라/갤러리 선택 시트. 고른 값을 돌려줌
class _SourceSheet extends StatelessWidget {
  const _SourceSheet();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('사진 가져오기', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('카메라로 촬영'),
              subtitle: const Text('촬영을 위해 카메라 권한을 요청해요. 사진은 기기 안에서만 사용합니다.'),
              onTap: () => Navigator.pop(context, ImageSourceType.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('갤러리에서 선택'),
              subtitle: const Text('직접 고른 사진 한 장만 앱에 전달됩니다.'),
              onTap: () => Navigator.pop(context, ImageSourceType.gallery),
            ),
          ],
        ),
      ),
    );
  }
}

/// 사진 영역. 선택 전엔 안내 그림, 선택 후엔 사진
class _PhotoArea extends StatelessWidget {
  const _PhotoArea({
    required this.imagePath,
    required this.isLoading,
    required this.onTap,
  });

  final String? imagePath;
  final bool isLoading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final path = imagePath;
    return AspectRatio(
      aspectRatio: 0.98,
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: AppColors.borderStrong, width: 1.2),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: isLoading ? null : onTap,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (path == null) _placeholder(context) else _photo(path),
              if (isLoading)
                const ColoredBox(
                  color: Color(0x66FFFFFF),
                  child: Center(child: CircularProgressIndicator()),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _photo(String path) {
    return Image.file(
      File(path),
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) =>
          const Center(child: Text('사진을 불러올 수 없습니다. 다시 선택해 주세요.')),
    );
  }

  Widget _placeholder(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(30, 34, 30, 22),
          child: Opacity(
            opacity: 0.3,
            child: Transform.scale(
              scale: 1.25,
              child: Image.asset(_previewAsset, fit: BoxFit.contain),
            ),
          ),
        ),
        Center(
          child: Text(
            '분석할 사진을 추가해 주세요',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontSize: 20),
          ),
        ),
      ],
    );
  }
}

/// 분석 방식 버튼 (선택되면 보라 테두리)
class _AnalysisMethodButton extends StatelessWidget {
  const _AnalysisMethodButton({
    required this.method,
    required this.selected,
    required this.onTap,
  });

  final AnalysisMethod method;
  final bool selected;

  /// null이면 비활성
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final primary = Theme.of(context).colorScheme.primary;
    final border = selected
        ? BorderSide(color: primary, width: 2)
        : const BorderSide(color: AppColors.border);

    return Semantics(
      button: true,
      enabled: enabled,
      child: Opacity(
        opacity: enabled ? 1 : 0.4,
        child: Material(
          color: selected ? const Color(0xFFEDEBFF) : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: border,
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 22),
              child: Column(
                children: [
                  Text(
                    method.title,
                    style: const TextStyle(
                      color: AppColors.text,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    method.description,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: const Color(0xFF777B88)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 권한 거부 안내 창 (설정 화면 이동 버튼 포함)
class _PermissionDialog extends StatelessWidget {
  const _PermissionDialog({required this.source, required this.onOpenSettings});

  /// 거부된 쪽 (문구 결정용)
  final ImageSourceType source;
  final Future<void> Function() onOpenSettings;

  // 창 닫고 설정 열기. 실패하면 직접 바꾸라고 안내
  Future<void> _openSettings(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    try {
      await onOpenSettings();
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('설정을 열지 못했습니다. 기기 설정에서 앱 권한을 직접 변경해 주세요.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final (title, body) = switch (source) {
      ImageSourceType.camera => (
        '카메라 권한이 필요해요',
        '사진을 촬영하려면 카메라 접근이 필요합니다.\n'
            '설정 > 권한 > 카메라에서 허용할 수 있어요.\n'
            '허용하지 않아도 갤러리 선택은 계속 사용할 수 있습니다.',
      ),
      ImageSourceType.gallery => (
        '사진 접근 권한이 필요해요',
        '갤러리에서 사진을 선택하려면 사진 접근이 필요합니다.\n'
            '설정 > 권한 > 사진에서 허용할 수 있어요.\n'
            '허용하지 않아도 카메라 촬영은 계속 사용할 수 있습니다.',
      ),
    };
    return Dialog(
      insetPadding: const EdgeInsets.all(14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: NoticeCard(
        badge: '권한 거부',
        title: title,
        message: body,
        actionLabel: '설정에서 권한 열기',
        onAction: () => _openSettings(context),
        onClose: () => Navigator.pop(context),
      ),
    );
  }
}
