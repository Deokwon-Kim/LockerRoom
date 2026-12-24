import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:gal/gal.dart';
import 'package:lockerroom/widgets/liquid_glass_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

enum StoryShareTone {
  white('화이트', Color(0xFFFFFFFF), Color(0xFF171A21), Color(0xFFE6EAF0)),
  ivory('아이보리', Color(0xFFFAF6EE), Color(0xFF1F1B16), Color(0xFFE5DEC9)),
  sage('세이지', Color(0xFFEDF3EE), Color(0xFF1F3327), Color(0xFFCED9CA)),
  team('구단 컬러', Color(0xFF131D36), Color(0xFFFFFFFF), Color(0x33FFFFFF));

  final String label;
  final Color bg;
  final Color fg;
  final Color border;
  const StoryShareTone(this.label, this.bg, this.fg, this.border);
}

/// 9:16 (1080×1920 비율) 인스타 스토리 / SNS 전용 에디토리얼 공유 카드 바텀시트
///
/// - 그라데이션 0% (솔리드 배경 4종 + 미세 보더)
/// - `inning film` 네컷, 직관 승률, 퀴즈 결과 어디서든 공용 호출 가능
Future<void> showStoryShareSheet({
  required BuildContext context,
  required String topLabel,
  required Widget content,
  Color teamColor = const Color(0xFF131D36),
  String watermark = 'ILU',
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _StoryShareSheetBody(
      topLabel: topLabel,
      content: content,
      teamColor: teamColor,
      watermark: watermark,
    ),
  );
}

class _StoryShareSheetBody extends StatefulWidget {
  final String topLabel;
  final Widget content;
  final Color teamColor;
  final String watermark;

  const _StoryShareSheetBody({
    required this.topLabel,
    required this.content,
    required this.teamColor,
    required this.watermark,
  });

  @override
  State<_StoryShareSheetBody> createState() => _StoryShareSheetBodyState();
}

class _StoryShareSheetBodyState extends State<_StoryShareSheetBody> {
  final GlobalKey _captureKey = GlobalKey();
  StoryShareTone _tone = StoryShareTone.white;
  bool _busy = false;

  Color _bgFor(StoryShareTone tone) =>
      tone == StoryShareTone.team ? widget.teamColor : tone.bg;

  Color _fgFor(StoryShareTone tone) {
    final bg = _bgFor(tone);
    return bg.computeLuminance() > 0.5
        ? const Color(0xFF171A21)
        : Colors.white;
  }

  Future<File?> _capturePng() async {
    try {
      final boundary =
          _captureKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary == null) return null;
      final image = await boundary.toImage(pixelRatio: 3.5);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return null;
      final dir = await getTemporaryDirectory();
      final file = File(
        '${dir.path}/ilu_story_${DateTime.now().millisecondsSinceEpoch}.png',
      );
      await file.writeAsBytes(byteData.buffer.asUint8List());
      return file;
    } catch (_) {
      return null;
    }
  }

  Future<void> _saveImage() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final file = await _capturePng();
      if (file == null) {
        if (mounted) LiquidGlassToast.show(context, '이미지를 생성하지 못했어요');
        return;
      }
      await Gal.putImage(file.path, album: 'ILU');
      if (mounted) LiquidGlassToast.show(context, '스토리 카드가 갤러리에 저장됐어요');
    } catch (_) {
      if (mounted) LiquidGlassToast.show(context, '저장 권한을 확인해 주세요');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _shareImage() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final file = await _capturePng();
      if (file == null) {
        if (mounted) LiquidGlassToast.show(context, '이미지를 생성하지 못했어요');
        return;
      }
      await Share.shareXFiles([XFile(file.path)], text: 'ILU · ${widget.topLabel}');
    } catch (_) {
      if (mounted) LiquidGlassToast.show(context, '공유 창을 열지 못했어요');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bg = _bgFor(_tone);
    final fg = _fgFor(_tone);
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 12, 20, bottomInset + 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: const Color(0xFFD1D5DB),
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            '9:16 스토리 공유 카드',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: Color(0xFF171A21),
            ),
          ),
          const SizedBox(height: 14),
          RepaintBoundary(
            key: _captureKey,
            child: AspectRatio(
              aspectRatio: 9 / 16,
              child: Container(
                constraints: const BoxConstraints(maxHeight: 380),
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 20,
                ),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _tone.border),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      widget.topLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.4,
                        color: fg.withValues(alpha: 0.65),
                      ),
                    ),
                    Expanded(
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: widget.content,
                        ),
                      ),
                    ),
                    RichText(
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: 'inning film  ',
                            style: TextStyle(
                              fontStyle: FontStyle.italic,
                              fontWeight: FontWeight.w900,
                              fontSize: 10.5,
                              color: fg.withValues(alpha: 0.78),
                            ),
                          ),
                          TextSpan(
                            text: widget.watermark,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 10,
                              letterSpacing: 1.1,
                              color: fg.withValues(alpha: 0.56),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: StoryShareTone.values.map((t) {
              final selected = _tone == t;
              final sw = _bgFor(t);
              return GestureDetector(
                onTap: () => setState(() => _tone = t),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 7),
                  child: Column(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: sw,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: selected
                                ? const Color(0xFF171A21)
                                : const Color(0xFFD1D5DB),
                            width: selected ? 2.4 : 1,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        t.label,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: selected
                              ? FontWeight.w800
                              : FontWeight.w500,
                          color: const Color(0xFF475569),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _busy ? null : _saveImage,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF171A21),
                    side: const BorderSide(color: Color(0xFFD1D5DB)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    '이미지 저장',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: _busy ? null : _shareImage,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF131D36),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _busy
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          '스토리 · SNS 공유',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
