import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:gal/gal.dart';
import 'package:lockerroom/const/color.dart';
import 'package:path_provider/path_provider.dart';
import 'package:screenshot/screenshot.dart';
import 'package:share_plus/share_plus.dart';
import 'package:lockerroom/widgets/liquid_glass_ui.dart';

/// 공유 이미지 하단에 들어가는 ILU 앱 전용 워터마크 바
class IluWatermarkFooter extends StatelessWidget {
  final String? subtitle;

  const IluWatermarkFooter({super.key, this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: const BoxDecoration(
        color: BUTTON,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(16)),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(7),
            child: Image.asset(
              'assets/images/applogo/ilu_playstore_icon_512.png',
              width: 28,
              height: 28,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              subtitle ?? '1루부터 홈까지 · KBO 직관 커뮤니티',
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: WHITE,
              ),
            ),
          ),
          const Text(
            'ilu',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w900,
              fontStyle: FontStyle.italic,
              color: Color(0xFF94A3B8),
              letterSpacing: -0.4,
            ),
          ),
        ],
      ),
    );
  }
}

/// ILU 워터마크가 포함된 위젯을 미리보기 후 갤러리 저장/공유하는 바텀시트
Future<void> showIluWatermarkShareSheet({
  required BuildContext context,
  required Widget shareContent,
  required String shareText,
  String? watermarkSubtitle,
  Future<void> Function(File file, String caption)? onShareToLounge,
  String? loungeDefaultCaption,
  Color? loungeAccentColor,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: WHITE,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (sheetCtx) {
      return _IluWatermarkShareSheetBody(
        shareContent: shareContent,
        shareText: shareText,
        watermarkSubtitle: watermarkSubtitle,
        onShareToLounge: onShareToLounge,
        loungeDefaultCaption: loungeDefaultCaption,
        loungeAccentColor: loungeAccentColor,
      );
    },
  );
}

class _IluWatermarkShareSheetBody extends StatefulWidget {
  final Widget shareContent;
  final String shareText;
  final String? watermarkSubtitle;
  final Future<void> Function(File file, String caption)? onShareToLounge;
  final String? loungeDefaultCaption;
  final Color? loungeAccentColor;

  const _IluWatermarkShareSheetBody({
    required this.shareContent,
    required this.shareText,
    this.watermarkSubtitle,
    this.onShareToLounge,
    this.loungeDefaultCaption,
    this.loungeAccentColor,
  });

  @override
  State<_IluWatermarkShareSheetBody> createState() =>
      _IluWatermarkShareSheetBodyState();
}

class _IluWatermarkShareSheetBodyState
    extends State<_IluWatermarkShareSheetBody> {
  final ScreenshotController _screenshotController = ScreenshotController();
  final ScreenshotController _contentOnlyController = ScreenshotController();
  TextEditingController? _loungeCaptionCtrl;
  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    if (widget.onShareToLounge != null) {
      _loungeCaptionCtrl = TextEditingController(
        text: widget.loungeDefaultCaption ?? widget.shareText,
      );
    }
  }

  @override
  void dispose() {
    _loungeCaptionCtrl?.dispose();
    super.dispose();
  }

  Future<String?> _captureToFile({bool includeWatermark = true}) async {
    final ctrl = includeWatermark
        ? _screenshotController
        : _contentOnlyController;
    final bytes = await ctrl.capture(pixelRatio: 2.5);
    if (bytes == null) return null;
    final dir = await getTemporaryDirectory();
    final path =
        '${dir.path}/ilu_share_${DateTime.now().millisecondsSinceEpoch}.png';
    await File(path).writeAsBytes(bytes);
    return path;
  }

  @override
  Widget build(BuildContext context) {
    final onShareToLounge = widget.onShareToLounge;
    final loungeCaptionCtrl = _loungeCaptionCtrl;
    final shareText = widget.shareText;
    final loungeDefaultCaption = widget.loungeDefaultCaption;
    final loungeAccentColor = widget.loungeAccentColor;
    final watermarkSubtitle = widget.watermarkSubtitle;
    final shareContent = widget.shareContent;
    final ctx = context;
    final isBusy = _isBusy;
    final screenshotController = _screenshotController;
    final contentOnlyController = _contentOnlyController;
    void setSheetState(VoidCallback fn) {
      if (mounted) setState(fn);
    }
    Future<String?> captureToFile({bool includeWatermark = true}) =>
        _captureToFile(includeWatermark: includeWatermark);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          12,
          16,
          18 + MediaQuery.of(ctx).viewInsets.bottom,
        ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: GRAYSCALE_LABEL_200,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    '공유하기',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: GRAYSCALE_LABEL_950,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Flexible(
                    child: SingleChildScrollView(
                      child: Screenshot(
                        controller: screenshotController,
                        child: Container(
                          decoration: BoxDecoration(
                            color: WHITE,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: GRAYSCALE_LABEL_200),
                          ),
                          clipBehavior: Clip.hardEdge,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Screenshot(
                                controller: contentOnlyController,
                                child: shareContent,
                              ),
                              IluWatermarkFooter(subtitle: watermarkSubtitle),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (onShareToLounge != null && loungeCaptionCtrl != null) ...[
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              '라운지 한 줄 멘트 (선택)',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: GRAYSCALE_LABEL_600,
                              ),
                            ),
                            const Text(
                              '원본 네컷으로 올라가요',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: GRAYSCALE_LABEL_400,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: loungeCaptionCtrl,
                          maxLength: 120,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: GRAYSCALE_LABEL_950,
                          ),
                          decoration: InputDecoration(
                            counterText: '',
                            hintText: '한 줄 멘트를 입력해 보세요',
                            isDense: true,
                            filled: true,
                            fillColor: const Color(0xFFF9FAFC),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 11,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                color: GRAYSCALE_LABEL_200,
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                color: GRAYSCALE_LABEL_200,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          height: 48,
                          child: ElevatedButton.icon(
                            onPressed: isBusy
                                ? null
                                : () async {
                                    setSheetState(() => _isBusy = true);
                                    try {
                                      final path = await captureToFile(
                                        includeWatermark: false,
                                      );
                                      if (path == null) return;
                                      final caption =
                                          loungeCaptionCtrl.text.trim();
                                      if (ctx.mounted) {
                                        FocusScope.of(ctx).unfocus();
                                        Navigator.pop(ctx);
                                      }
                                      await onShareToLounge(
                                        File(path),
                                        caption.isNotEmpty
                                            ? caption
                                            : (loungeDefaultCaption ??
                                                  shareText),
                                      );
                                    } finally {
                                      if (mounted) {
                                        setSheetState(() => _isBusy = false);
                                      }
                                    }
                                  },
                            icon: const Icon(
                              Icons.forum_outlined,
                              size: 18,
                              color: WHITE,
                            ),
                            label: const Text(
                              '라운지에 공유하기',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: WHITE,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: loungeAccentColor ?? BUTTON,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(13),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 9),
                      ],
                    ),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 46,
                          child: OutlinedButton.icon(
                            onPressed: isBusy
                                ? null
                                : () async {
                                    setSheetState(() => _isBusy = true);
                                    try {
                                      final path = await captureToFile(
                                        includeWatermark: false,
                                      );
                                      if (path != null) {
                                        await Gal.putImage(path);
                                        if (ctx.mounted) {
                                          LiquidGlassToast.show(ctx, '갤러리에 저장되었습니다', type: LiquidGlassToastType.success, duration: const Duration(
                                              seconds: 2,
                                            ));
                                        }
                                      }
                                    } finally {
                                      if (mounted) {
                                        setSheetState(() => _isBusy = false);
                                      }
                                    }
                                  },
                            icon: const Icon(
                              Icons.download_rounded,
                              size: 18,
                              color: BUTTON,
                            ),
                            label: const Text(
                              '저장하기',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: BUTTON,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(
                                color: GRAYSCALE_LABEL_300,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: SizedBox(
                          height: 46,
                          child: ElevatedButton.icon(
                            onPressed: isBusy
                                ? null
                                : () async {
                                    setSheetState(() => _isBusy = true);
                                    try {
                                      final path = await captureToFile();
                                      if (path != null && ctx.mounted) {
                                        final box =
                                            ctx.findRenderObject()
                                                as RenderBox?;
                                        final origin = box != null
                                            ? box.localToGlobal(Offset.zero) &
                                                  box.size
                                            : null;
                                        await Share.shareXFiles(
                                          [XFile(path)],
                                          text: shareText,
                                          sharePositionOrigin: origin,
                                        );
                                      }
                                    } finally {
                                      if (mounted) {
                                        setSheetState(() => _isBusy = false);
                                      }
                                    }
                                  },
                            icon: const Icon(
                              CupertinoIcons.share,
                              size: 17,
                              color: WHITE,
                            ),
                            label: const Text(
                              '공유하기',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: WHITE,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: BUTTON,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
  }
}
