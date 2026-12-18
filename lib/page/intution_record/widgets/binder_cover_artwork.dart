import 'dart:math' as math;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lockerroom/model/ticket_book_theme_config.dart';

class BinderCoverArtworkOverlay extends StatelessWidget {
  final BinderCoverTexture texture;
  final BinderCoverDeco deco;
  final bool isLightCover;

  const BinderCoverArtworkOverlay({
    super.key,
    required this.texture,
    required this.deco,
    required this.isLightCover,
  });

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(
            painter: _BinderCoverPainter(
              texture: texture,
              deco: deco,
              isLightCover: isLightCover,
            ),
          ),
          if (deco == BinderCoverDeco.stamp)
            Positioned(
              right: 12,
              bottom: 34,
              child: Transform.rotate(
                angle: -0.24,
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isLightCover
                          ? const Color(0xFF131D36).withValues(alpha: 0.48)
                          : const Color(0xFFD4AF37).withValues(alpha: 0.85),
                      width: 1.4,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '2026\nSEASON',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 7,
                      fontWeight: FontWeight.w900,
                      height: 1.15,
                      color: isLightCover
                          ? const Color(0xFF131D36).withValues(alpha: 0.72)
                          : const Color(0xFFFDE68A),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _BinderCoverPainter extends CustomPainter {
  final BinderCoverTexture texture;
  final BinderCoverDeco deco;
  final bool isLightCover;

  const _BinderCoverPainter({
    required this.texture,
    required this.deco,
    required this.isLightCover,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Texture layer
    switch (texture) {
      case BinderCoverTexture.classic:
        break;
      case BinderCoverTexture.pinstripe:
        final pinPaint = Paint()
          ..color = (isLightCover ? const Color(0xFF131D36) : Colors.white)
              .withValues(alpha: isLightCover ? 0.12 : 0.10)
          ..strokeWidth = 1.6;
        for (double x = 18; x < w; x += 16) {
          canvas.drawLine(Offset(x, 0), Offset(x, h), pinPaint);
        }
        break;
      case BinderCoverTexture.quilted:
        final qPaint = Paint()
          ..color = (isLightCover ? const Color(0xFF131D36) : Colors.white)
              .withValues(alpha: isLightCover ? 0.07 : 0.08)
          ..strokeWidth = 0.9;
        const step = 22.0;
        for (double d = -h; d < w + h; d += step) {
          canvas.drawLine(Offset(d, 0), Offset(d + h, h), qPaint);
          canvas.drawLine(Offset(d, h), Offset(d + h, 0), qPaint);
        }
        break;
      case BinderCoverTexture.metallic:
        final sheen = Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0x47FFFFFF),
              Color(0x0AFFFFFF),
              Color(0x38FFFFFF),
              Color(0x00FFFFFF),
            ],
            stops: [0.0, 0.42, 0.60, 1.0],
          ).createShader(Offset.zero & size);
        canvas.drawRect(Offset.zero & size, sheen);
        break;
    }

    // 2. Deco frame layer
    final insetRect = RRect.fromLTRBAndCorners(
      10,
      10,
      w - 10,
      h - 10,
      topLeft: const Radius.circular(4),
      bottomLeft: const Radius.circular(4),
      topRight: const Radius.circular(13),
      bottomRight: const Radius.circular(13),
    );

    switch (deco) {
      case BinderCoverDeco.none:
      case BinderCoverDeco.stamp:
        break;
      case BinderCoverDeco.goldBracket:
        final goldPaint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = const Color(0xFFD4AF37).withValues(alpha: 0.85);
        canvas.drawRRect(insetRect, goldPaint);

        // Corner accent brackets
        final cornerPaint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xFFFDE68A);
        const len = 14.0;
        // Top-right & bottom-right & top-left & bottom-left accents
        canvas.drawLine(const Offset(10, 10), const Offset(10 + len, 10), cornerPaint);
        canvas.drawLine(const Offset(10, 10), const Offset(10, 10 + len), cornerPaint);
        canvas.drawLine(Offset(w - 10, 10), Offset(w - 10 - len, 10), cornerPaint);
        canvas.drawLine(Offset(w - 10, 10), Offset(w - 10, 10 + len), cornerPaint);
        canvas.drawLine(Offset(10, h - 10), Offset(10 + len, h - 10), cornerPaint);
        canvas.drawLine(Offset(10, h - 10), Offset(10, h - 10 - len), cornerPaint);
        canvas.drawLine(Offset(w - 10, h - 10), Offset(w - 10 - len, h - 10), cornerPaint);
        canvas.drawLine(Offset(w - 10, h - 10), Offset(w - 10, h - 10 - len), cornerPaint);
        break;
      case BinderCoverDeco.stitch:
        final stitchPaint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..strokeCap = StrokeCap.round
          ..color = isLightCover
              ? const Color(0xFFB91C1C).withValues(alpha: 0.55)
              : Colors.white.withValues(alpha: 0.45);
        final path = Path()..addRRect(insetRect);
        for (final metric in path.computeMetrics()) {
          double dist = 0;
          const dash = 6.0;
          const gap = 5.0;
          while (dist < metric.length) {
            final end = (dist + dash).clamp(0.0, metric.length);
            canvas.drawPath(metric.extractPath(dist, end), stitchPaint);
            dist += dash + gap;
          }
        }
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _BinderCoverPainter oldDelegate) {
    return oldDelegate.texture != texture ||
        oldDelegate.deco != deco ||
        oldDelegate.isLightCover != isLightCover;
  }
}

/// 투명 PP/PVC 클리어 화일 포켓 질감 오버레이
class ClearFilePocketOverlay extends StatelessWidget {
  final Widget child;
  final double borderRadius;
  final double notchWidth;
  final double notchHeight;
  final bool isEmpty;
  final bool isDark;

  const ClearFilePocketOverlay({
    super.key,
    required this.child,
    this.borderRadius = 8,
    this.notchWidth = 20,
    this.notchHeight = 6,
    this.isEmpty = false,
    this.isDark = false,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        child,
        IgnorePointer(
          child: CustomPaint(
            painter: _ClearPocketPainter(
              borderRadius: borderRadius,
              notchWidth: notchWidth,
              notchHeight: notchHeight,
              isEmpty: isEmpty,
              isDark: isDark,
            ),
          ),
        ),
      ],
    );
  }
}

class _ClearPocketPainter extends CustomPainter {
  final double borderRadius;
  final double notchWidth;
  final double notchHeight;
  final bool isEmpty;
  final bool isDark;

  const _ClearPocketPainter({
    required this.borderRadius,
    required this.notchWidth,
    required this.notchHeight,
    required this.isEmpty,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(borderRadius));

    canvas.save();
    canvas.clipRRect(rrect);
    final glossPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withValues(alpha: isEmpty ? 0.22 : 0.24),
          Colors.white.withValues(alpha: 0.04),
          Colors.transparent,
          Colors.white.withValues(alpha: isEmpty ? 0.14 : 0.18),
          Colors.transparent,
        ],
        stops: const [0.0, 0.22, 0.38, 0.50, 0.72],
      ).createShader(rect);
    canvas.drawRect(rect, glossPaint);

    const lipY = 3.5;
    if (!isEmpty) {
      final lipShadowPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withValues(alpha: 0.14),
            Colors.transparent,
          ],
        ).createShader(Rect.fromLTWH(0, lipY, size.width, 5));
      canvas.drawRect(
        Rect.fromLTWH(0, lipY, size.width, 5),
        lipShadowPaint,
      );
    }

    final seamAlpha = isDark ? 0.26 : 0.65;
    final seamPaint = Paint()
      ..color = Colors.white.withValues(alpha: seamAlpha)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    const inset = 2.5;
    const dashLen = 3.0;
    const gapLen = 2.2;

    void drawDashedLine(Offset start, Offset end) {
      final total = (end - start).distance;
      if (total <= 0) return;
      final dir = (end - start) / total;
      double d = 0;
      while (d < total) {
        final next = math.min(d + dashLen, total);
        canvas.drawLine(start + dir * d, start + dir * next, seamPaint);
        d += dashLen + gapLen;
      }
    }

    drawDashedLine(
      const Offset(inset, lipY + 2),
      Offset(inset, size.height - inset),
    );
    drawDashedLine(
      Offset(size.width - inset, lipY + 2),
      Offset(size.width - inset, size.height - inset),
    );
    drawDashedLine(
      Offset(inset, size.height - inset),
      Offset(size.width - inset, size.height - inset),
    );

    final centerX = size.width / 2;
    final halfNotch = notchWidth / 2;
    final notchRect = Rect.fromLTWH(
      centerX - halfNotch,
      -notchHeight,
      notchWidth,
      notchHeight * 2,
    );

    final notchFill = Paint()
      ..color = (isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9))
          .withValues(alpha: isEmpty ? 0.55 : 0.72);
    canvas.drawArc(notchRect, 0, math.pi, true, notchFill);

    final lipPaint = Paint()
      ..color = Colors.white.withValues(alpha: isDark ? 0.38 : 0.85)
      ..strokeWidth = 1.1
      ..style = PaintingStyle.stroke;

    canvas.drawLine(
      const Offset(inset, lipY),
      Offset(centerX - halfNotch, lipY),
      lipPaint,
    );
    canvas.drawArc(notchRect, 0, math.pi, false, lipPaint);
    canvas.drawLine(
      Offset(centerX + halfNotch, lipY),
      Offset(size.width - inset, lipY),
      lipPaint,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ClearPocketPainter oldDelegate) {
    return oldDelegate.borderRadius != borderRadius ||
        oldDelegate.notchWidth != notchWidth ||
        oldDelegate.notchHeight != notchHeight ||
        oldDelegate.isEmpty != isEmpty ||
        oldDelegate.isDark != isDark;
  }
}

class ClosedBinderCover extends StatelessWidget {
  final Color teamColor;
  final String? logoPath;
  final String teamName;
  final int ticketCount;
  final bool isPhotoMode;
  final TicketBookThemeConfig themeConfig;
  final String yearLabel;
  final String? heroImageUrl;

  const ClosedBinderCover({
    super.key,
    required this.teamColor,
    required this.logoPath,
    required this.teamName,
    required this.ticketCount,
    this.isPhotoMode = false,
    this.themeConfig = const TicketBookThemeConfig(),
    this.yearLabel = '2026',
    this.heroImageUrl,
  });

  @override
  Widget build(BuildContext context) {
    if (themeConfig.coverStyle == BinderCoverStyle.linenBand) {
      return _buildLinenBandCover();
    }
    if (themeConfig.coverStyle == BinderCoverStyle.frontPocket) {
      return _buildFrontPocketCover();
    }
    if (themeConfig.coverStyle == BinderCoverStyle.momentPatch) {
      return _buildMomentPatchCover();
    }
    if (themeConfig.coverStyle == BinderCoverStyle.christmas) {
      return _buildChristmasCover();
    }
    if (themeConfig.coverStyle == BinderCoverStyle.spring) {
      return _buildSpringCover();
    }
    if (themeConfig.coverStyle == BinderCoverStyle.summer) {
      return _buildSummerCover();
    }
    if (themeConfig.coverStyle == BinderCoverStyle.autumn) {
      return _buildAutumnCover();
    }
    if (themeConfig.coverStyle == BinderCoverStyle.winter) {
      return _buildWinterCover();
    }
    return _buildDefaultAlbumCover();
  }

  Widget _buildDefaultAlbumCover() {
    final isLightCover = themeConfig.isLightCover(teamColor);
    final darkShade = isLightCover
        ? const Color(0xFFE2E8F0)
        : (Color.lerp(teamColor, Colors.black, 0.45) ?? teamColor);
    final fg = isLightCover ? const Color(0xFF0F172A) : Colors.white;
    final subFg = isLightCover
        ? const Color(0xFF475569)
        : Colors.white.withValues(alpha: 0.78);
    final customTitle = themeConfig.coverTitle?.trim() ?? '';
    final displayTitle = customTitle.isNotEmpty
        ? customTitle
        : (isPhotoMode ? '직관 포토북' : '직관 티켓북');
    return ClipRRect(
      borderRadius: const BorderRadius.horizontal(
        left: Radius.circular(6),
        right: Radius.circular(18),
      ),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [teamColor, darkShade],
          ),
          boxShadow: [
            BoxShadow(
              color: darkShade.withValues(alpha: 0.45),
              blurRadius: 22,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Stack(
          children: [
            BinderCoverArtworkOverlay(
              texture: themeConfig.coverTexture,
              deco: themeConfig.coverDeco,
              isLightCover: isLightCover,
            ),
            if (themeConfig.coverDeco == BinderCoverDeco.none)
              Positioned.fill(
                child: Container(
                  margin: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.horizontal(
                      left: Radius.circular(3),
                      right: Radius.circular(12),
                    ),
                    border: Border.all(
                      color: isLightCover
                          ? const Color(0xFF131D36).withValues(alpha: 0.14)
                          : Colors.white.withValues(alpha: 0.28),
                      width: 1.2,
                    ),
                  ),
                ),
              ),
            Positioned(
              top: 0,
              bottom: 0,
              left: 0,
              width: 14,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.horizontal(
                    left: Radius.circular(6),
                  ),
                  gradient: LinearGradient(
                    colors: [
                      Colors.white.withValues(
                        alpha: isLightCover ? 0.35 : 0.22,
                      ),
                      Colors.black.withValues(
                        alpha: isLightCover ? 0.12 : 0.32,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 20, 14, 20),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: isLightCover
                                  ? const Color(0xFF131D36).withValues(
                                      alpha: 0.08,
                                    )
                                  : Colors.white.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: isLightCover
                                    ? const Color(0xFF131D36).withValues(
                                        alpha: 0.2,
                                      )
                                    : Colors.white.withValues(alpha: 0.28),
                              ),
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                isPhotoMode ? 'PHOTO BINDER' : 'TICKET BINDER',
                                maxLines: 1,
                                style: TextStyle(
                                  color: fg,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.3,
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (logoPath != null && logoPath!.isNotEmpty) ...[
                          const SizedBox(width: 6),
                          Container(
                            width: 28,
                            height: 28,
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.92),
                              shape: BoxShape.circle,
                            ),
                            child: Image.asset(logoPath!, fit: BoxFit.contain),
                          ),
                        ],
                      ],
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Stack(
                            alignment: Alignment.center,
                            children: [
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    isPhotoMode ? 'PHOTO' : 'TICKET',
                                    style: GoogleFonts.archivoBlack(
                                      color: fg,
                                      fontSize: 42,
                                      height: 0.88,
                                      letterSpacing: -1.4,
                                    ),
                                  ),
                                  Text(
                                    'ALBUM',
                                    style: GoogleFonts.archivoBlack(
                                      color: fg,
                                      fontSize: 42,
                                      height: 0.92,
                                      letterSpacing: -1.4,
                                    ),
                                  ),
                                ],
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 15,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: teamColor,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(color: fg, width: 1.8),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.28,
                                      ),
                                      blurRadius: 8,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: Text(
                                  yearLabel,
                                  style: GoogleFonts.archivoBlack(
                                    color: fg,
                                    fontSize: 13,
                                    height: 1.05,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (themeConfig.coverTitle != null &&
                              themeConfig.coverTitle!.trim().isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(
                              displayTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: fg,
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                          const SizedBox(height: 8),
                          Text(
                            '$teamName · $ticketCount ${isPhotoMode ? 'PHOTOS' : 'TICKETS'}',
                            style: TextStyle(
                              color: subFg,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.1,
                            ),
                          ),
                        ],
                      ),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.touch_app_rounded,
                            size: 14,
                            color: isLightCover
                                ? const Color(0xFF92400E)
                                : const Color(0xFFFDE68A),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            '탭하여 책 펼치기',
                            style: TextStyle(
                              color: isLightCover
                                  ? const Color(0xFF92400E)
                                  : const Color(0xFFFDE68A),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool get _hasCustomNonLegacyTitle {
    final t = themeConfig.coverTitle?.trim() ?? '';
    if (t.isEmpty) return false;
    return t != '2026 시즌북' &&
        t != '2025 시즌북' &&
        t != '직관 티켓북' &&
        t != '직관 포토북';
  }

  Widget _buildLinenBandCover() {
    final isLightCover = themeConfig.isLightCover(teamColor);
    final baseBg = isLightCover
        ? const Color(0xFF2B2A33)
        : (Color.lerp(teamColor, const Color(0xFF141418), 0.35) ?? teamColor);
    const goldColor = Color(0xFFF3DEC0);
    final mainTitle = _hasCustomNonLegacyTitle
        ? themeConfig.coverTitle!.trim()
        : (isPhotoMode ? 'Photo Book' : 'Ticket Book');

    return ClipRRect(
      borderRadius: const BorderRadius.horizontal(
        left: Radius.circular(8),
        right: Radius.circular(14),
      ),
      child: Container(
        decoration: BoxDecoration(
          color: baseBg,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.30),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(painter: _LinenWeavePainter()),
            // 좌측 스파인 접힘선 (시안과 동일한 1.5px 크리즈)
            Positioned(
              left: 14,
              top: 0,
              bottom: 0,
              width: 2,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.25),
                      offset: const Offset(-1, 0),
                    ),
                  ],
                ),
              ),
            ),
            // 우측 엘라스틱 고무밴드 스트랩
            Positioned(
              right: 22,
              top: 0,
              bottom: 0,
              width: 11,
              child: Container(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF0B0F19),
                      Color(0xFF1E293B),
                      Color(0xFF090D16),
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.35),
                      blurRadius: 5,
                      offset: const Offset(-2, 0),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(26, 20, 38, 16),
              child: Stack(
                children: [
                  Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ShaderMask(
                            shaderCallback: (bounds) => const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Color(0xFFFFF3D6),
                                Color(0xFFDFC08D),
                                Color(0xFFB9935A),
                              ],
                              stops: [0.0, 0.55, 1.0],
                            ).createShader(bounds),
                            child: Text(
                              mainTitle,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              style: GoogleFonts.playfairDisplay(
                                color: Colors.white,
                                fontSize: 33,
                                fontWeight: FontWeight.w700,
                                fontStyle: FontStyle.italic,
                                letterSpacing: -0.3,
                                height: 1.05,
                                shadows: [
                                  Shadow(
                                    color: Colors.black.withValues(alpha: 0.35),
                                    offset: const Offset(0, 1),
                                    blurRadius: 2,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '$yearLabel · $teamName · KBO SEASON',
                            style: TextStyle(
                              color: goldColor.withValues(alpha: 0.85),
                              fontSize: 8.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.9,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Text(
                      'KEEPING TICKETS IS ONE WAY TO KEEP MEMORIES.\nEVERY INNING WITH MY TEAM.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: goldColor.withValues(alpha: 0.62),
                        fontSize: 7.0,
                        height: 1.45,
                        letterSpacing: 0.6,
                      ),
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

  Widget _buildFrontPocketCover() {
    final softBg = Color.lerp(teamColor, Colors.white, 0.84) ??
        const Color(0xFFDCE9F9);
    final softBg2 = Color.lerp(teamColor, Colors.white, 0.96) ??
        const Color(0xFFF8FAFC);
    final titleColor = Color.lerp(teamColor, const Color(0xFF0F172A), 0.15) ??
        teamColor;
    final subHeadline = _hasCustomNonLegacyTitle
        ? themeConfig.coverTitle!.trim()
        : (isPhotoMode ? 'your photo days' : 'your baseball days');
    final hasHero = heroImageUrl != null && heroImageUrl!.isNotEmpty;

    return ClipRRect(
      borderRadius: const BorderRadius.horizontal(
        left: Radius.circular(8),
        right: Radius.circular(14),
      ),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [softBg, softBg2],
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.20),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned(
              left: 14,
              top: 0,
              bottom: 0,
              width: 1.5,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.55),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      offset: const Offset(-1, 0),
                    ),
                  ],
                ),
              ),
            ),
            // 우측 슬림 고무밴드
            Positioned(
              right: 18,
              top: 0,
              bottom: 0,
              width: 6,
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF1E3A8A), Color(0xFF172554)],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(26, 18, 34, 18),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 2.5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0F172A).withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '$teamName · $yearLabel',
                          style: const TextStyle(
                            fontSize: 8.5,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subHeadline,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: titleColor,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ],
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: AspectRatio(
                          aspectRatio: 0.78,
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.45),
                              borderRadius: BorderRadius.circular(7),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.9),
                                width: 1.0,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF0F172A)
                                      .withValues(alpha: 0.12),
                                  blurRadius: 10,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: ClearFilePocketOverlay(
                              borderRadius: 7,
                              notchWidth: 20,
                              notchHeight: 5,
                              isEmpty: !hasHero,
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(3, 5, 3, 3),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(5),
                                  child: hasHero
                                      ? CachedNetworkImage(
                                          imageUrl: heroImageUrl!,
                                          fit: BoxFit.cover,
                                          errorWidget: (_, _, _) => Container(
                                            color: teamColor,
                                            alignment: Alignment.center,
                                            child: Text(
                                              teamName,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w900,
                                              ),
                                            ),
                                          ),
                                        )
                                      : Container(
                                          color: teamColor.withValues(
                                            alpha: 0.88,
                                          ),
                                          alignment: Alignment.center,
                                          padding: const EdgeInsets.all(6),
                                          child: Text(
                                            '$teamName\n$yearLabel',
                                            textAlign: TextAlign.center,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                        ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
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

  Widget _buildMomentPatchCover() {
    final isLightCover = themeConfig.isLightCover(teamColor);
    final bg = isLightCover
        ? const Color(0xFFD5E1D8)
        : (Color.lerp(teamColor, const Color(0xFF18181B), 0.62) ??
            const Color(0xFF27272A));
    const cream = Color(0xFFF5EFE2);
    const ink = Color(0xFF27272A);
    final patchMain = _hasCustomNonLegacyTitle
        ? themeConfig.coverTitle!.trim().toUpperCase()
        : (isPhotoMode ? 'PHOTO BOOK' : 'TICKET BOOK');

    return ClipRRect(
      borderRadius: const BorderRadius.horizontal(
        left: Radius.circular(8),
        right: Radius.circular(14),
      ),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              bg,
              Color.lerp(bg, const Color(0xFF18181B), 0.25) ?? bg,
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.28),
              blurRadius: 18,
              offset: const Offset(0, 9),
            ),
          ],
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned(
              left: 14,
              top: 0,
              bottom: 0,
              width: 1.5,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.22),
                      offset: const Offset(-1, 0),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 20, 18),
              child: Stack(
                children: [
                  Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: ClipPath(
                        clipper: const _TicketPatchNotchClipper(),
                        child: Container(
                          constraints: const BoxConstraints(minWidth: 162),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 22,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: cream,
                            border: Border.all(
                              color: const Color(0xFFD6CBB5),
                              width: 1.0,
                            ),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'ILU · $teamName',
                                style: const TextStyle(
                                  fontSize: 8.0,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.6,
                                  color: Color(0xFF78716C),
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                patchMain,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.6,
                                  color: ink,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '[ $yearLabel memories ]',
                                style: GoogleFonts.playfairDisplay(
                                  fontSize: 9.5,
                                  fontStyle: FontStyle.italic,
                                  color: const Color(0xFF57534E),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '[ PIECES OF INNING ]',
                          style: TextStyle(
                            fontSize: 7.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.4,
                            color: (isLightCover ? ink : cream)
                                .withValues(alpha: 0.62),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'STADIUM · CHEER · VICTORY',
                          style: TextStyle(
                            fontSize: 7.0,
                            letterSpacing: 1.1,
                            color: (isLightCover ? ink : cream)
                                .withValues(alpha: 0.50),
                          ),
                        ),
                      ],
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

class _TicketPatchNotchClipper extends CustomClipper<Path> {
  const _TicketPatchNotchClipper();

  @override
  Path getClip(Size size) {
    const r = 6.0;
    const notchR = 5.0;
    final midY = size.height / 2;

    final rectPath = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          const Radius.circular(r),
        ),
      );
    final leftNotch = Path()
      ..addOval(Rect.fromCircle(center: Offset(0, midY), radius: notchR));
    final rightNotch = Path()
      ..addOval(
        Rect.fromCircle(center: Offset(size.width, midY), radius: notchR),
      );

    final afterLeft = Path.combine(PathOperation.difference, rectPath, leftNotch);
    return Path.combine(PathOperation.difference, afterLeft, rightNotch);
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

extension _SeasonalClosedCovers on ClosedBinderCover {
  Widget _buildSeasonalFrame({
    required List<Color> gradientColors,
    required Color textColor,
    required String topTag,
    required String mainTitle,
    required String subLine,
    required String footerLine,
    Widget? backgroundDeco,
    Widget? centerOverride,
    double rightContentInset = 18,
  }) {
    return ClipRRect(
      borderRadius: const BorderRadius.horizontal(
        left: Radius.circular(8),
        right: Radius.circular(15),
      ),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: gradientColors,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.22),
              blurRadius: 18,
              offset: const Offset(0, 9),
            ),
          ],
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (backgroundDeco != null) backgroundDeco,
            Positioned(
              left: 13,
              top: 0,
              bottom: 0,
              width: 1.5,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.22),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.18),
                      offset: const Offset(-1, 0),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(24, 16, rightContentInset, 14),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return FittedBox(
                    fit: BoxFit.scaleDown,
                    child: SizedBox(
                      width: constraints.maxWidth,
                      height: math.max(constraints.maxHeight, 155),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: textColor.withValues(alpha: 0.65),
                                  width: 0.9,
                                ),
                              ),
                              child: Text(
                                topTag,
                                maxLines: 1,
                                style: TextStyle(
                                  fontSize: 8,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.1,
                                  color: textColor.withValues(alpha: 0.9),
                                ),
                              ),
                            ),
                          ),
                          centerOverride ??
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      mainTitle,
                                      textAlign: TextAlign.center,
                                      style: GoogleFonts.playfairDisplay(
                                        fontSize: 27,
                                        fontWeight: FontWeight.w700,
                                        fontStyle: FontStyle.italic,
                                        height: 1.05,
                                        color: textColor,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      subLine,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 8,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 1.5,
                                        color: textColor.withValues(
                                          alpha: 0.85,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          Text(
                            footerLine,
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 7,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.1,
                              color: textColor.withValues(alpha: 0.68),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChristmasCover() {
    const gold = Color(0xFFF6DFAF);
    return _buildSeasonalFrame(
      gradientColors: const [Color(0xFF164431), Color(0xFF0D291D)],
      textColor: gold,
      topTag: 'HOLIDAY · $yearLabel',
      mainTitle: 'Merry\nBaseball',
      subLine: 'CHRISTMAS · $teamName',
      footerLine: 'WINTER WISHES & MEMORIES',
      rightContentInset: 38,
      backgroundDeco: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: Container(
              margin: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.horizontal(
                  left: Radius.circular(4),
                  right: Radius.circular(10),
                ),
                border: Border.all(
                  color: gold.withValues(alpha: 0.42),
                  width: 1,
                ),
              ),
            ),
          ),
          Positioned(
            right: 22,
            top: 0,
            bottom: 0,
            width: 13,
            child: Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFF7A1626),
                    Color(0xFFA62136),
                    Color(0xFF7A1626),
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.35),
                    blurRadius: 6,
                    offset: const Offset(-2, 0),
                  ),
                ],
              ),
            ),
          ),
          CustomPaint(painter: _SeasonalMotifPainter(season: 'christmas')),
        ],
      ),
    );
  }

  Widget _buildSpringCover() {
    return _buildSeasonalFrame(
      gradientColors: const [Color(0xFFFFEFF3), Color(0xFFFBD6E0)],
      textColor: const Color(0xFF882E49),
      topTag: 'SPRING · $yearLabel',
      mainTitle: 'Spring\nOpening',
      subLine: 'BLOSSOM DAY · $teamName',
      footerLine: 'FIRST PITCH OF THE SEASON',
      backgroundDeco: CustomPaint(
        painter: _SeasonalMotifPainter(season: 'spring'),
      ),
    );
  }

  Widget _buildSummerCover() {
    return _buildSeasonalFrame(
      gradientColors: const [
        Color(0xFF38BDF8),
        Color(0xFF0284C7),
        Color(0xFF1E40AF),
      ],
      textColor: Colors.white,
      topTag: 'SUMMER · $yearLabel',
      mainTitle: 'Summer\nNight',
      subLine: 'STADIUM BREEZE · $teamName',
      footerLine: 'LIGHTS · CHEER · COOL NIGHT',
      backgroundDeco: CustomPaint(
        painter: _SeasonalMotifPainter(season: 'summer'),
      ),
    );
  }

  Widget _buildAutumnCover() {
    const cream = Color(0xFFF7EFE2);
    const brown = Color(0xFF5E2E17);
    return _buildSeasonalFrame(
      gradientColors: const [Color(0xFF9C522B), Color(0xFF5E2E17)],
      textColor: cream,
      topTag: 'AUTUMN · $yearLabel',
      mainTitle: 'Autumn Classic',
      subLine: '[ POSTSEASON ]',
      footerLine: 'FALL LEAVES & BIG INNINGS',
      backgroundDeco: CustomPaint(
        painter: _SeasonalMotifPainter(season: 'autumn'),
      ),
      centerOverride: FittedBox(
        fit: BoxFit.scaleDown,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: cream,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: const Color(0xFFDEC9AE)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.22),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'ILU · $teamName',
                style: TextStyle(
                  fontSize: 7.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.4,
                  color: brown.withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Autumn Classic',
                maxLines: 1,
                style: GoogleFonts.playfairDisplay(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w700,
                  fontStyle: FontStyle.italic,
                  color: brown,
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                '[ POSTSEASON ]',
                style: TextStyle(
                  fontSize: 7.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                  color: brown,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWinterCover() {
    return _buildSeasonalFrame(
      gradientColors: const [Color(0xFFEAF3FA), Color(0xFFC6DCF0)],
      textColor: const Color(0xFF1E3A5F),
      topTag: 'WINTER · $yearLabel',
      mainTitle: 'Winter\nStove',
      subLine: 'SNOW ARCHIVE · $teamName',
      footerLine: 'WAITING FOR NEXT SPRING',
      centerOverride: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 36,
              height: 36,
              child: CustomPaint(painter: SnowflakeCrystalPainter()),
            ),
            const SizedBox(height: 5),
            Text(
              'Winter\nStove',
              textAlign: TextAlign.center,
              style: GoogleFonts.playfairDisplay(
                fontSize: 25,
                fontWeight: FontWeight.w700,
                fontStyle: FontStyle.italic,
                height: 1.05,
                color: const Color(0xFF1E3A5F),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'SNOW ARCHIVE · $teamName',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 8,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.5,
                color: const Color(0xFF1E3A5F).withValues(alpha: 0.85),
              ),
            ),
          ],
        ),
      ),
      backgroundDeco: CustomPaint(
        painter: _SeasonalMotifPainter(season: 'winter'),
      ),
    );
  }
}

class SnowflakeCrystalPainter extends CustomPainter {
  final List<Color> colors;
  const SnowflakeCrystalPainter({
    this.colors = const [Color(0xFF38BDF8), Color(0xFF2563EB)],
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = math.min(cx, cy) * 0.92;
    final rect = Rect.fromCircle(center: Offset(cx, cy), radius: r);
    final shader = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: colors,
    ).createShader(rect);

    final mainPaint = Paint()
      ..shader = shader
      ..strokeWidth = (r * 0.11).clamp(1.2, 3.0)
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final branchPaint = Paint()
      ..shader = shader
      ..strokeWidth = (r * 0.085).clamp(1.0, 2.2)
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final fillPaint = Paint()
      ..shader = shader
      ..style = PaintingStyle.fill;

    // 6-branch crystalline arms + V-needles + diamond tips
    for (int i = 0; i < 6; i++) {
      final a = (i * 60 - 90) * math.pi / 180;
      canvas.save();
      canvas.translate(cx, cy);
      canvas.rotate(a);

      // Main spine
      canvas.drawLine(Offset.zero, Offset(r * 0.86, 0), mainPaint);

      // Inner & outer V branches
      for (final pos in [0.42, 0.66]) {
        final bx = r * pos;
        final len = r * (pos == 0.42 ? 0.25 : 0.20);
        canvas.drawLine(
          Offset(bx, 0),
          Offset(bx + len * 0.65, -len * 0.72),
          branchPaint,
        );
        canvas.drawLine(
          Offset(bx, 0),
          Offset(bx + len * 0.65, len * 0.72),
          branchPaint,
        );
      }

      // Diamond crystal tip
      final tip = Path()
        ..moveTo(r * 0.82, 0)
        ..lineTo(r * 0.91, -r * 0.07)
        ..lineTo(r, 0)
        ..lineTo(r * 0.91, r * 0.07)
        ..close();
      canvas.drawPath(tip, fillPaint);

      canvas.restore();
    }

    // Center hexagonal crystal ring
    final hex = Path();
    for (int i = 0; i < 6; i++) {
      final a = (i * 60 - 90) * math.pi / 180;
      final pt = Offset(cx + math.cos(a) * r * 0.24, cy + math.sin(a) * r * 0.24);
      if (i == 0) {
        hex.moveTo(pt.dx, pt.dy);
      } else {
        hex.lineTo(pt.dx, pt.dy);
      }
    }
    hex.close();
    canvas.drawPath(hex, branchPaint);
    canvas.drawCircle(Offset(cx, cy), r * 0.08, fillPaint);
  }

  @override
  bool shouldRepaint(covariant SnowflakeCrystalPainter oldDelegate) =>
      oldDelegate.colors != colors;
}

class _SeasonalMotifPainter extends CustomPainter {
  final String season;
  const _SeasonalMotifPainter({required this.season});

  @override
  void paint(Canvas canvas, Size size) {
    if (season == 'christmas' || season == 'winter') {
      final dotPaint = Paint()
        ..color = Colors.white.withValues(
          alpha: season == 'winter' ? 0.85 : 0.55,
        );
      final spots = [
        Offset(size.width * 0.22, size.height * 0.14),
        Offset(size.width * 0.76, size.height * 0.28),
        Offset(size.width * 0.18, size.height * 0.74),
        Offset(size.width * 0.70, size.height * 0.78),
        Offset(size.width * 0.52, size.height * 0.12),
      ];
      final radii = [3.0, 2.2, 2.6, 3.2, 1.8];
      for (int i = 0; i < spots.length; i++) {
        canvas.drawCircle(spots[i], radii[i], dotPaint);
      }
    } else if (season == 'spring') {
      final petalPaint = Paint()
        ..color = const Color(0xFFF47298).withValues(alpha: 0.36);
      void drawPetal(Offset center, double angle) {
        canvas.save();
        canvas.translate(center.dx, center.dy);
        canvas.rotate(angle);
        canvas.drawOval(
          Rect.fromCenter(center: Offset.zero, width: 12, height: 7),
          petalPaint,
        );
        canvas.restore();
      }
      drawPetal(Offset(size.width * 0.82, size.height * 0.16), 0.45);
      drawPetal(Offset(size.width * 0.20, size.height * 0.32), -0.60);
      drawPetal(Offset(size.width * 0.76, size.height * 0.76), 0.95);
    } else if (season == 'summer') {
      final glowRect = Rect.fromCircle(
        center: Offset(size.width * 0.92, size.height * 0.08),
        radius: size.width * 0.35,
      );
      final glowPaint = Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFEF08A).withValues(alpha: 0.55),
            Colors.transparent,
          ],
        ).createShader(glowRect);
      canvas.drawCircle(
        Offset(size.width * 0.92, size.height * 0.08),
        size.width * 0.35,
        glowPaint,
      );
    } else if (season == 'autumn') {
      final leafPaint = Paint()
        ..color = const Color(0xFFF59E0B).withValues(alpha: 0.22);
      canvas.drawCircle(
        Offset(size.width * 0.84, size.height * 0.18),
        10,
        leafPaint,
      );
      canvas.drawCircle(
        Offset(size.width * 0.18, size.height * 0.80),
        8,
        leafPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SeasonalMotifPainter oldDelegate) =>
      oldDelegate.season != season;
}

class _LinenWeavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p1 = Paint()
      ..color = Colors.white.withValues(alpha: 0.035)
      ..strokeWidth = 0.8;
    final p2 = Paint()
      ..color = Colors.black.withValues(alpha: 0.06)
      ..strokeWidth = 0.8;

    const step = 4.0;
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), p1);
    }
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), p2);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
