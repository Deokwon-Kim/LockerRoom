import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/model/post_model.dart';
import 'package:path_provider/path_provider.dart';
import 'package:screenshot/screenshot.dart';
import 'package:share_plus/share_plus.dart';

/// 피드 게시물 외부 공유 & 이미지 저장 바텀시트
Future<void> showFeedShareSheet(
  BuildContext context,
  PostModel post, {
  Color? accentColor,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _FeedShareSheet(
      post: post,
      accentColor: accentColor ?? BUTTON,
    ),
  );
}

class _FeedShareSheet extends StatefulWidget {
  final PostModel post;
  final Color accentColor;

  const _FeedShareSheet({
    required this.post,
    required this.accentColor,
  });

  @override
  State<_FeedShareSheet> createState() => _FeedShareSheetState();
}

class _FeedShareSheetState extends State<_FeedShareSheet> {
  final ScreenshotController _screenshotController = ScreenshotController();
  bool _isProcessing = false;

  String? get _firstImageUrl {
    final info = widget.post.mediaInfo;
    if (info != null && info.isNotEmpty) {
      for (final item in info) {
        final type = item['type']?.toString();
        final url = item['url']?.toString();
        if (type != 'video' && url != null && url.isNotEmpty) {
          return url;
        }
      }
    }
    if (widget.post.mediaUrls.isNotEmpty) {
      return widget.post.mediaUrls.first;
    }
    return null;
  }

  Rect _safeOrigin(BuildContext ctx) {
    final box = ctx.findRenderObject() as RenderBox?;
    if (box != null &&
        box.hasSize &&
        box.size.width > 0 &&
        box.size.height > 0) {
      return box.localToGlobal(Offset.zero) & box.size;
    }
    return const Rect.fromLTWH(0, 0, 1, 1);
  }

  String _buildShareText() {
    final buffer = StringBuffer();
    if (widget.post.text.trim().isNotEmpty) {
      buffer.writeln(widget.post.text.trim());
    }
    if (widget.post.hashtags.isNotEmpty) {
      buffer.writeln();
      buffer.write(widget.post.hashtags.map((t) => '#$t').join(' '));
    }
    if (buffer.isEmpty) {
      buffer.write('iLU 야구 팬 피드에서 공유된 게시물 ⚾');
    }
    return buffer.toString();
  }

  Future<Uint8List?> _captureShareCard() async {
    return _screenshotController.captureFromWidget(
      Material(
        color: Colors.transparent,
        child: SizedBox(
          width: 360,
          child: _buildPolaroidShareCard(isForCapture: true),
        ),
      ),
      pixelRatio: 3.0,
      delay: const Duration(milliseconds: 120),
      context: context,
    );
  }

  Future<void> _shareToExternalApps() async {
    if (_isProcessing) return;
    final origin = _safeOrigin(context);
    setState(() => _isProcessing = true);

    try {
      final bytes = await _captureShareCard();
      final text = _buildShareText();
      if (bytes != null) {
        final dir = await getTemporaryDirectory();
        final file = File(
          '${dir.path}/ilu_feed_${DateTime.now().millisecondsSinceEpoch}.png',
        );
        await file.writeAsBytes(bytes);
        await Share.shareXFiles(
          [XFile(file.path, mimeType: 'image/png')],
          text: text,
          sharePositionOrigin: origin,
        );
      } else {
        await Share.share(text, sharePositionOrigin: origin);
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('공유 실패: $e')),
      );
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _saveCardToGallery() async {
    if (_isProcessing) return;
    setState(() => _isProcessing = true);
    try {
      final bytes = await _captureShareCard();
      if (bytes == null) throw Exception('이미지 생성 실패');
      await Gal.putImageBytes(bytes);
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('피드 공유 카드가 갤러리에 저장되었습니다!')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('이미지 저장 실패: $e')),
      );
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _copyText() async {
    await Clipboard.setData(ClipboardData(text: _buildShareText()));
    if (!mounted) return;
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('게시물 본문과 해시태그가 복사되었습니다!')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode =
        MediaQuery.of(context).platformBrightness == Brightness.dark;
    final sheetBg = isDarkMode ? const Color(0xFF161D2E) : WHITE;

    return Container(
      decoration: BoxDecoration(
        color: sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
      ),
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: isDarkMode ? Colors.white24 : GRAYSCALE_LABEL_300,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            const SizedBox(height: 14),
            _buildPolaroidShareCard(isForCapture: false),
            const SizedBox(height: 14),
            if (_isProcessing)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: CircularProgressIndicator(strokeWidth: 2.5),
              )
            else ...[
              _buildOptionTile(
                isDarkMode: isDarkMode,
                icon: Icons.share_rounded,
                iconBg: const Color(0xFFFFEDD5),
                iconColor: const Color(0xFFEA580C),
                title: '공유 카드로 SNS 공유하기',
                subtitle: 'Instagram, Threads, 카카오톡 등 외부 앱 공유',
                onTap: _shareToExternalApps,
              ),
              const SizedBox(height: 8),
              _buildOptionTile(
                isDarkMode: isDarkMode,
                icon: Icons.download_rounded,
                iconBg: const Color(0xFFDCFCE7),
                iconColor: const Color(0xFF15803D),
                title: '이미지로 저장하기',
                subtitle: '피드 공유 카드를 내 폰 앨범에 소장',
                onTap: _saveCardToGallery,
              ),
              const SizedBox(height: 8),
              _buildOptionTile(
                isDarkMode: isDarkMode,
                icon: Icons.copy_rounded,
                iconBg: isDarkMode
                    ? Colors.white10
                    : const Color(0xFFF1F5F9),
                iconColor: isDarkMode ? WHITE : GRAYSCALE_LABEL_700,
                title: '본문 텍스트 복사',
                subtitle: '작성된 글과 해시태그 클립보드 복사',
                onTap: _copyText,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPolaroidShareCard({required bool isForCapture}) {
    final imageUrl = _firstImageUrl;
    final body = widget.post.text.trim();
    final nick = widget.post.userNickName.isNotEmpty
        ? widget.post.userNickName
        : widget.post.userName;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: WHITE,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
        boxShadow: isForCapture
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: widget.accentColor,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  nick,
                  style: const TextStyle(
                    color: WHITE,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const Text(
                'ILU FEED',
                style: TextStyle(
                  color: Color(0xFF64748B),
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
          if (imageUrl != null) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.network(
                imageUrl,
                height: isForCapture ? 180 : 120,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
          ],
          if (body.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              body,
              maxLines: isForCapture ? 6 : 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF1E293B),
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                height: 1.48,
              ),
            ),
          ],
          if (widget.post.hashtags.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 5,
              runSpacing: 4,
              children: widget.post.hashtags.take(4).map((tag) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '#$tag',
                    style: const TextStyle(
                      color: Color(0xFF475569),
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: Image.asset(
                  'assets/images/applogo/ilu_app_icon.png',
                  width: 16,
                  height: 16,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 5),
              const Text(
                'made with iLU',
                style: TextStyle(
                  color: Color(0xFF64748B),
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOptionTile({
    required bool isDarkMode,
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isDarkMode
              ? Colors.white.withValues(alpha: 0.06)
              : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isDarkMode ? Colors.white12 : const Color(0xFFE2E8F0),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(11),
              ),
              alignment: Alignment.center,
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: isDarkMode ? WHITE : GRAYSCALE_LABEL_900,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: isDarkMode ? Colors.white60 : GRAYSCALE_LABEL_600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
