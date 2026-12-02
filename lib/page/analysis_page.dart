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
    // Leaving the page ends the session for this photo.
    final input = _input;
    if (input != null) unawaited(widget.inputService.discard(input));
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Picking a photo
  // ---------------------------------------------------------------------------

  /// Asks camera or gallery, then picks the photo from there.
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

    // Shown after picking has ended so the spinner does not keep running
    // behind the dialog.
    if (permissionDenied && mounted) await _showPermissionDialog(source);
  }

  /// Replaces the shown photo and deletes the copy of the previous one.
  Future<void> _showPhoto(ImageInput input) async {
    // The picker can reuse a file path, so drop any cached image for it.
    await FileImage(File(input.path)).evict();
    if (!mounted) return;
    final previous = _input;
    setState(() => _input = input);
    // Not awaited: the spinner should not wait for file cleanup.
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
  // Starting an analysis
  // ---------------------------------------------------------------------------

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
  // Screen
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
                // Title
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

                // Photo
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

                // Analysis methods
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

                // Other actions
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

/// Bottom sheet that returns the chosen [ImageSourceType].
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

/// Tappable frame that shows the picked photo, or a placeholder before one is
/// picked.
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

class _AnalysisMethodButton extends StatelessWidget {
  const _AnalysisMethodButton({
    required this.method,
    required this.selected,
    required this.onTap,
  });

  final AnalysisMethod method;
  final bool selected;

  /// Null while the button is disabled.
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

class _PermissionDialog extends StatelessWidget {
  const _PermissionDialog({required this.source, required this.onOpenSettings});

  /// The source whose access was denied; decides which wording is shown.
  final ImageSourceType source;
  final Future<void> Function() onOpenSettings;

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
