import 'dart:io';
import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:gal/gal.dart';
import 'package:http/http.dart' as http;
import 'package:lockerroom/model/four_cut_item.dart';
import 'package:lockerroom/page/intution_record/baseball_four_cut_studio_page.dart';
import 'package:lockerroom/provider/four_cut_archive_provider.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:lockerroom/widgets/ilu_share_card.dart';
import 'package:lockerroom/widgets/liquid_glass_ui.dart';
import 'package:lockerroom/widgets/team_wordmark.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

/// 야구네컷 저장 뷰 상세 화면 — 기기 갤러리 저장은 완전 별도 액션으로 분리
class FourCutDetailPage extends StatefulWidget {
  final String itemId;

  const FourCutDetailPage({super.key, required this.itemId});

  @override
  State<FourCutDetailPage> createState() => _FourCutDetailPageState();
}

class _FourCutDetailPageState extends State<FourCutDetailPage> {
  bool _isExportingGallery = false;
  bool _isSharing = false;
  bool _isDeleting = false;

  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: '야구네컷_상세뷰',
      screenClass: 'FourCutDetailPage',
    );
  }

  Future<File?> _downloadCompositeToTemp(String url) async {
    try {
      final resp = await http.get(Uri.parse(url));
      if (resp.statusCode != 200) return null;
      final dir = await getTemporaryDirectory();
      final file = File(
        '${dir.path}/ilu_fourcut_dl_${DateTime.now().millisecondsSinceEpoch}.png',
      );
      await file.writeAsBytes(resp.bodyBytes);
      return file;
    } catch (_) {
      return null;
    }
  }

  Future<void> _exportToGallery(FourCutItem item) async {
    if (_isExportingGallery) return;
    setState(() => _isExportingGallery = true);
    try {
      final file = await _downloadCompositeToTemp(item.compositeUrl);
      if (file == null) {
        if (!mounted) return;
        LiquidGlassToast.show(
          context,
          '네컷 이미지를 불러오지 못했습니다.',
          type: LiquidGlassToastType.warning,
        );
        return;
      }
      await Gal.putImage(file.path);
      if (!mounted) return;
      await context.read<FourCutArchiveProvider>().markExportedToGallery(
        item.id,
      );
      if (!mounted) return;
      LiquidGlassToast.show(
        context,
        '사진첩에 저장했어요.',
        type: LiquidGlassToastType.success,
      );
    } catch (_) {
      if (!mounted) return;
      LiquidGlassToast.show(
        context,
        '사진첩 저장에 실패했습니다. 권한을 확인해 주세요.',
        type: LiquidGlassToastType.warning,
      );
    } finally {
      if (mounted) setState(() => _isExportingGallery = false);
    }
  }

  Future<void> _shareItem(FourCutItem item) async {
    if (_isSharing) return;
    setState(() => _isSharing = true);
    try {
      final file = await _downloadCompositeToTemp(item.compositeUrl);
      if (file == null || !mounted) return;
      await showIluWatermarkShareSheet(
        context: context,
        watermarkSubtitle: '1루부터 홈까지 · inning film',
        shareText: '나의 inning film 기록 #inningfilm',
        shareContent: Container(
          color: Colors.white,
          padding: const EdgeInsets.all(14),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.file(file, fit: BoxFit.contain),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  Future<void> _reEditInStudio(FourCutItem item) async {
    final teamProvider = context.read<TeamProvider>();
    final cfg = item.config;
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => BaseballFourCutStudioPage(
          editingFourCutId: item.id,
          initialTeam: item.teamName.isNotEmpty
              ? teamProvider.findTeamByName(item.teamName)
              : null,
          opponentName: item.opponentName.isNotEmpty ? item.opponentName : null,
          stadium: item.stadium.isNotEmpty ? item.stadium : null,
          dateText: item.gameDate.isNotEmpty ? item.gameDate : null,
          initialCutPhotoUrls: item.sourceUrls,
          hasLegacyCompositeOnly: item.sourceUrls.every((u) => u.isEmpty),
          initialLayout: FourCutLayout.values
              .where((e) => e.name == item.layout)
              .firstOrNull,
          initialDesign: FourCutFrameDesign.values
              .where((e) => e.name == item.design)
              .firstOrNull,
          initialTheme: FourCutTheme.values
              .where((e) => e.name == item.theme)
              .firstOrNull,
          initialWordmarkMode: WordmarkMode.values
              .where((e) => e.name == cfg['wordmarkMode'])
              .firstOrNull,
          initialSticker: cfg['sticker'] as String?,
          initialComment: cfg['comment'] as String?,
          initialConfig: cfg,
        ),
      ),
    );
  }

  Future<void> _confirmDelete(FourCutItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 28),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF1F3),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(
                  Icons.delete_outline_rounded,
                  color: Color(0xFFF43F5E),
                  size: 26,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                '네컷을 삭제할까요?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 17.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                  color: Color(0xFF0E1528),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                item.isLinkedToRecord
                    ? '직관기록과 연결된 네컷이에요.\n보관함에서만 삭제되고 직관기록은 유지돼요.'
                    : '앱 내 네컷 보관함에서 삭제돼요.\n기기 사진첩에 저장한 파일은 그대로 남아요.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13.5,
                  height: 1.55,
                  color: Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: const Color(0xFFF8FAFC),
                        foregroundColor: const Color(0xFF475569),
                        side: const BorderSide(color: Color(0xFFE2E8F0)),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                      ),
                      child: const Text(
                        '취소',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFF43F5E),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                      ),
                      child: const Text(
                        '삭제하기',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (confirmed != true || !mounted) return;
    setState(() => _isDeleting = true);
    try {
      await context.read<FourCutArchiveProvider>().deleteFourCut(item);
      if (!mounted) return;
      Navigator.pop(context);
      LiquidGlassToast.show(
        context,
        '네컷 보관함에서 삭제했습니다.',
        type: LiquidGlassToastType.info,
      );
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final archiveProvider = context.watch<FourCutArchiveProvider>();
    final item = archiveProvider.findById(widget.itemId);
    final selectedTeam = context.watch<TeamProvider>().selectedTeam;
    final accentColor = selectedTeam?.color ?? const Color(0xFF0E1528);

    if (item == null) {
      return Scaffold(
        backgroundColor: const Color(0xFFF9FAFC),
        appBar: AppBar(
          backgroundColor: const Color(0xFFF9FAFC),
          elevation: 0,
        ),
        body: const Center(
          child: Text(
            '네컷 정보를 찾을 수 없습니다.',
            style: TextStyle(color: Color(0xFF64748B)),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFC),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF9FAFC),
        foregroundColor: const Color(0xFF0E1528),
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        title: item.displayTitle.contains('inning film')
            ? Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: item.displayTitle.replaceFirst('inning film', ''),
                    ),
                    const TextSpan(
                      text: 'inning film',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontStyle: FontStyle.italic,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0E1528),
                ),
              )
            : Text(
                item.displayTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0E1528),
                ),
              ),
        actions: [
          IconButton(
            tooltip: '삭제',
            onPressed: _isDeleting ? null : () => _confirmDelete(item),
            icon: const Icon(
              Icons.delete_outline_rounded,
              color: Color(0xFF64748B),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 28),
          child: Column(
            children: [
              // 메타 상태 바
              Wrap(
                spacing: 6,
                runSpacing: 6,
                alignment: WrapAlignment.center,
                children: [
                  if (item.gameDate.isNotEmpty)
                    _metaChip(
                      label: item.gameDate,
                      bg: Colors.white,
                      fg: const Color(0xFF334155),
                    ),
                  if (item.isLinkedToRecord)
                    _metaChip(
                      label: '직관기록 연결됨',
                      bg: const Color(0xFFECFDF5),
                      fg: const Color(0xFF047857),
                    ),
                  if (item.exportedToGallery)
                    _metaChip(
                      label: '사진첩 저장됨',
                      bg: const Color(0xFFEFF6FF),
                      fg: const Color(0xFF1D4ED8),
                    ),
                ],
              ),
              const SizedBox(height: 16),

              // 네컷 원본 비율 뷰어 (Hero 전환 · 자연광 3D 틸트 · 핀치 줌)
              _TiltGlareCard(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 490),
                  child: InteractiveViewer(
                    minScale: 1.0,
                    maxScale: 3.0,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        boxShadow: [
                          BoxShadow(
                            color: const Color(
                              0xFF0E1528,
                            ).withValues(alpha: 0.14),
                            blurRadius: 24,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: AspectRatio(
                        aspectRatio: item.aspectRatio,
                        child: Hero(
                          tag: 'fourcut_${item.id}',
                          child: CachedNetworkImage(
                            imageUrl: item.compositeUrl,
                            fit: BoxFit.contain,
                            placeholder: (_, _) => const Center(
                              child: CircularProgressIndicator(),
                            ),
                            errorWidget: (_, _, _) => const Center(
                              child: Icon(
                                Icons.broken_image_outlined,
                                size: 40,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // 4가지 독립 액션 카드 (포토북 2x2 연동 제거, 갤러리 저장 완전 분리)
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 2.15,
                children: [
                  _actionTile(
                    icon: Icons.download_rounded,
                    title: _isExportingGallery ? '저장 중...' : '갤러리 저장',
                    subtitle: '폰 사진첩으로 내보내기',
                    bg: const Color(0xFFEFF6FF),
                    borderColor: const Color(0xFFBFDBFE),
                    iconColor: const Color(0xFF1D4ED8),
                    titleColor: const Color(0xFF1E40AF),
                    onTap: _isExportingGallery
                        ? null
                        : () => _exportToGallery(item),
                  ),
                  _actionTile(
                    icon: Icons.auto_awesome_rounded,
                    title: '다시 꾸미기',
                    subtitle: '프레임·스티커 수정',
                    bg: Colors.white,
                    borderColor: const Color(0xFFE6EAF2),
                    iconColor: accentColor,
                    titleColor: const Color(0xFF0E1528),
                    onTap: () => _reEditInStudio(item),
                  ),
                  _actionTile(
                    icon: Icons.ios_share_rounded,
                    title: _isSharing ? '준비 중...' : '공유하기',
                    subtitle: '인스타·외부 공유',
                    bg: Colors.white,
                    borderColor: const Color(0xFFE6EAF2),
                    iconColor: const Color(0xFF334155),
                    titleColor: const Color(0xFF0E1528),
                    onTap: _isSharing ? null : () => _shareItem(item),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _metaChip({
    required String label,
    required Color bg,
    required Color fg,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0xFFE6EAF2)),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }

  Widget _actionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color bg,
    required Color borderColor,
    required Color iconColor,
    required Color titleColor,
    required VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: borderColor),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 18, color: iconColor),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: titleColor,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: Color(0xFF64748B),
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

/// 포토카드/야구네컷 3D 틸트 + 반사광 래퍼 (단일 터치 반응, 핀치 줌 충돌 없음)
class _TiltGlareCard extends StatefulWidget {
  final Widget child;

  const _TiltGlareCard({required this.child});

  @override
  State<_TiltGlareCard> createState() => _TiltGlareCardState();
}

class _TiltGlareCardState extends State<_TiltGlareCard>
    with SingleTickerProviderStateMixin {
  final Set<int> _activePointers = {};
  final ValueNotifier<({double rx, double ry, double scale, double sx, double sy, double sheen})> _tilt =
      ValueNotifier((rx: 0.0, ry: 0.0, scale: 1.0, sx: 0.0, sy: 0.0, sheen: 0.0));
  final ValueNotifier<bool> _hasInteracted = ValueNotifier(false);
  late final AnimationController _resetCtrl;
  double _resetFromRx = 0.0;
  double _resetFromRy = 0.0;
  double _resetFromScale = 1.0;
  double _resetFromSx = 0.0;
  double _resetFromSy = 0.0;
  double _resetFromSheen = 0.0;

  @override
  void initState() {
    super.initState();
    _resetCtrl =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 260),
        )..addListener(() {
          final t = Curves.easeOutCubic.transform(_resetCtrl.value);
          _tilt.value = (
            rx: _resetFromRx * (1 - t),
            ry: _resetFromRy * (1 - t),
            scale: _resetFromScale + (1.0 - _resetFromScale) * t,
            sx: _resetFromSx * (1 - t),
            sy: _resetFromSy * (1 - t),
            sheen: _resetFromSheen * (1 - t),
          );
        });
  }

  @override
  void dispose() {
    _resetCtrl.dispose();
    _tilt.dispose();
    _hasInteracted.dispose();
    super.dispose();
  }

  void _updateFromLocal(Offset localPos, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    if (_resetCtrl.isAnimating) _resetCtrl.stop();
    if (!_hasInteracted.value) _hasInteracted.value = true;
    final px = (localPos.dx / size.width).clamp(0.0, 1.0);
    final py = (localPos.dy / size.height).clamp(0.0, 1.0);
    _tilt.value = (
      rx: -(py - 0.5) * 0.22,
      ry: (px - 0.5) * 0.22,
      scale: 1.015,
      sx: (px - 0.5) * 2.0,
      sy: (py - 0.5) * 2.0,
      sheen: 1.0,
    );
  }

  void _resetTilt() {
    final cur = _tilt.value;
    if (cur.rx == 0 && cur.ry == 0 && cur.scale == 1.0 && cur.sheen == 0.0) {
      return;
    }
    _resetFromRx = cur.rx;
    _resetFromRy = cur.ry;
    _resetFromScale = cur.scale;
    _resetFromSx = cur.sx;
    _resetFromSy = cur.sy;
    _resetFromSheen = cur.sheen;
    _resetCtrl.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return widget.child;
    }

    final cachedChild = RepaintBoundary(child: widget.child);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Listener(
          onPointerDown: (e) {
            _activePointers.add(e.pointer);
            if (_activePointers.length == 1) {
              final box = context.findRenderObject() as RenderBox?;
              if (box != null) {
                _updateFromLocal(box.globalToLocal(e.position), box.size);
              }
            } else {
              _resetTilt();
            }
          },
          onPointerMove: (e) {
            if (_activePointers.length != 1) return;
            final box = context.findRenderObject() as RenderBox?;
            if (box != null) {
              _updateFromLocal(box.globalToLocal(e.position), box.size);
            }
          },
          onPointerUp: (e) {
            _activePointers.remove(e.pointer);
            if (_activePointers.isEmpty) _resetTilt();
          },
          onPointerCancel: (e) {
            _activePointers.remove(e.pointer);
            if (_activePointers.isEmpty) _resetTilt();
          },
          child: ValueListenableBuilder<
            ({double rx, double ry, double scale, double sx, double sy, double sheen})
          >(
            valueListenable: _tilt,
            child: cachedChild,
            builder: (context, t, child) {
              final m = Matrix4.identity()
                ..setEntry(3, 2, 0.0014)
                ..rotateX(t.rx)
                ..rotateY(t.ry)
                ..scaleByDouble(t.scale, t.scale, 1.0, 1.0);
              return Transform(
                alignment: Alignment.center,
                transform: m,
                child: Stack(
                  children: [
                    child!,
                    if (t.sheen > 0.01)
                      Positioned.fill(
                        child: IgnorePointer(
                          child: ClipRect(
                            child: CustomPaint(
                              painter: _NaturalDaylightSheenPainter(
                                nx: t.sx,
                                ny: t.sy,
                                sheen: t.sheen,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
        ValueListenableBuilder<bool>(
          valueListenable: _hasInteracted,
          builder: (context, interacted, _) {
            return AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              height: interacted ? 0 : 28,
              padding: EdgeInsets.only(top: interacted ? 0 : 10),
              clipBehavior: Clip.hardEdge,
              decoration: const BoxDecoration(),
              child: interacted
                  ? const SizedBox.shrink()
                  : const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.swipe_rounded,
                          size: 13,
                          color: Color(0xFF94A3B8),
                        ),
                        SizedBox(width: 5),
                        Text(
                          '카드를 살짝 움직여 보세요',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF94A3B8),
                          ),
                        ),
                      ],
                    ),
            );
          },
        ),
      ],
    );
  }
}

/// E안 · 자연광 소프트 반사 (무광 인화지 질감, 그라데이션 0%)
class _NaturalDaylightSheenPainter extends CustomPainter {
  final double nx; // -1.0 ~ 1.0
  final double ny; // -1.0 ~ 1.0
  final double sheen; // 0.0 ~ 1.0

  const _NaturalDaylightSheenPainter({
    required this.nx,
    required this.ny,
    required this.sheen,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (sheen <= 0.01) return;

    // 1. 손가락 위치를 부드럽게 따라다니는 따뜻한 자연광 확산원
    final cx = size.width * (0.5 + nx * 0.42);
    final cy = size.height * (0.5 + ny * 0.42);
    final glowPaint = Paint()
      ..color = const Color(0xFFFFFAEE).withValues(alpha: 0.22 * sheen)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 42);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, cy),
        width: size.width * 0.65,
        height: size.height * 0.52,
      ),
      glowPaint,
    );

    // 2. 움직인 반대 방향으로 천천히 스치는 사선 자연광 띠
    final angle = math.atan2(ny, nx) * 0.14 - 0.38;
    canvas.save();
    canvas.translate(
      size.width * 0.5 - nx * size.width * 0.22,
      size.height * 0.5 - ny * size.height * 0.16,
    );
    canvas.rotate(angle);
    final bandPaint = Paint()
      ..color = const Color(0xFFFFFCF5).withValues(alpha: 0.14 * sheen)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 26);
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset.zero,
        width: size.width * 0.28,
        height: size.height * 1.9,
      ),
      bandPaint,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _NaturalDaylightSheenPainter oldDelegate) =>
      oldDelegate.nx != nx ||
      oldDelegate.ny != ny ||
      oldDelegate.sheen != sheen;
}
