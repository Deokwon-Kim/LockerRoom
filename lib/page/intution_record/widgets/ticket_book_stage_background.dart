import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:lockerroom/model/ticket_book_theme_config.dart';
import 'package:lockerroom/page/intution_record/widgets/jersey_back_stage_layer.dart';

class TicketBookStageBackground extends StatelessWidget {
  final TicketBookThemeConfig config;
  final Color teamColor;
  final String? teamName;
  final String? logoPath;
  final String? stadiumName;
  final Widget child;

  const TicketBookStageBackground({
    super.key,
    required this.config,
    required this.teamColor,
    this.teamName,
    required this.logoPath,
    this.stadiumName,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final stadiumAsset = TicketBookThemeConfig.resolveStadiumAsset(stadiumName);

    Color baseBg;
    switch (config.bgTheme) {
      case TicketBookBgTheme.ground:
        baseBg = isDark ? const Color(0xFF081E14) : const Color(0xFFDCEFE0);
        break;
      case TicketBookBgTheme.glow:
        baseBg = isDark ? const Color(0xFF0B1220) : const Color(0xFFF4F7FC);
        break;
      case TicketBookBgTheme.stadium:
      case TicketBookBgTheme.nightLights:
        baseBg = isDark ? const Color(0xFF0B1220) : const Color(0xFF1E293B);
        break;
      case TicketBookBgTheme.clean:
        baseBg = Theme.of(context).scaffoldBackgroundColor;
        break;
      case TicketBookBgTheme.jerseyHome:
      case TicketBookBgTheme.jerseyAway:
        baseBg = Theme.of(context).scaffoldBackgroundColor;
        break;
    }

    return Container(
      color: baseBg,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (config.isJerseyTheme)
            JerseyBackStageLayer(
              config: config,
              teamName: teamName,
              teamColor: teamColor,
            )
          else if (config.bgTheme == TicketBookBgTheme.nightLights) ...[
            Image.asset(
              'assets/images/stadium/night_lights.jpg',
              fit: BoxFit.cover,
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    const Color(0xFF0B1220).withValues(alpha: isDark ? 0.34 : 0.16),
                    teamColor.withValues(alpha: isDark ? 0.42 : 0.24),
                  ],
                ),
              ),
            ),
          ] else if (config.bgTheme == TicketBookBgTheme.stadium &&
              stadiumAsset != null) ...[
            ClipRect(
              child: ImageFiltered(
                imageFilter: ui.ImageFilter.blur(sigmaX: 1.6, sigmaY: 1.6),
                child: Image.asset(
                  stadiumAsset,
                  fit: BoxFit.cover,
                  width: double.infinity,
                  height: double.infinity,
                  alignment: Alignment.center,
                ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    teamColor.withValues(alpha: isDark ? 0.50 : 0.36),
                    const Color(0xFF0F172A).withValues(alpha: isDark ? 0.68 : 0.50),
                  ],
                ),
              ),
            ),
          ] else if (config.bgTheme == TicketBookBgTheme.ground ||
              (config.bgTheme == TicketBookBgTheme.stadium &&
                  stadiumAsset == null))
            CustomPaint(painter: _BaseballGroundPainter(isDark: isDark)),

          if (config.bgTheme == TicketBookBgTheme.glow) ...[
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(-0.7, -0.7),
                  radius: 0.95,
                  colors: [
                    teamColor.withValues(alpha: isDark ? 0.34 : 0.24),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0.7, 0.7),
                  radius: 0.95,
                  colors: [
                    teamColor.withValues(alpha: isDark ? 0.34 : 0.24),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
            CustomPaint(
              painter: _BaseballStitchPainter(
                color: teamColor.withValues(alpha: isDark ? 0.38 : 0.28),
              ),
            ),
          ],

          if (config.showWatermark &&
              logoPath != null &&
              logoPath!.isNotEmpty) ...[
            Positioned(
              top: 8,
              right: -16,
              child: IgnorePointer(
                child: Transform.rotate(
                  angle: 0.24,
                  child: Opacity(
                    opacity: isDark ? 0.18 : 0.15,
                    child: Image.asset(
                      logoPath!,
                      width: 120,
                      height: 120,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: 8,
              left: -16,
              child: IgnorePointer(
                child: Transform.rotate(
                  angle: -0.24,
                  child: Opacity(
                    opacity: isDark ? 0.18 : 0.15,
                    child: Image.asset(
                      logoPath!,
                      width: 120,
                      height: 120,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
            ),
          ],

          if (config.showStubDeco)
            _TicketStubDecoLayer(teamColor: teamColor, isDark: isDark),

          child,
        ],
      ),
    );
  }
}

class TicketBookSummaryBar extends StatelessWidget {
  final int ticketCount;
  final int stadiumCount;
  final String winRateLabel;
  final Color teamColor;
  final int? maxLimit;
  final bool isPhotoMode;
  final bool isPro;
  final bool compact;

  const TicketBookSummaryBar({
    super.key,
    required this.ticketCount,
    required this.stadiumCount,
    required this.winRateLabel,
    required this.teamColor,
    this.maxLimit,
    this.isPhotoMode = false,
    this.isPro = false,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final countValue = isPro || maxLimit == null
        ? '$ticketCount장'
        : '$ticketCount / $maxLimit장';
    if (compact) {
      final accent = isDark ? Colors.white : teamColor;
      final labelCol = isDark ? Colors.white70 : Colors.blueGrey.shade600;
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: isDark
                ? const Color(0xFF1E293B).withValues(alpha: 0.88)
                : Colors.white.withValues(alpha: 0.90),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: Colors.blueGrey.withValues(alpha: isDark ? 0.25 : 0.18),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '${isPhotoMode ? '사진' : '티켓'} ',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: labelCol),
              ),
              Text(
                countValue,
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900, color: accent),
              ),
              Text(
                '  ·  구장 ',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: labelCol),
              ),
              Text(
                '$stadiumCount곳',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900, color: accent),
              ),
              Text(
                '  ·  승률 ',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: labelCol),
              ),
              Text(
                winRateLabel,
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900, color: accent),
              ),
            ],
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
      child: Row(
        children: [
          _StatChip(
            value: countValue,
            label: isPhotoMode ? '수집 사진' : '수집 티켓',
            accentColor: teamColor,
            isDark: isDark,
          ),
          const SizedBox(width: 8),
          _StatChip(
            value: '$stadiumCount곳',
            label: '방문 구장',
            accentColor: teamColor,
            isDark: isDark,
          ),
          const SizedBox(width: 8),
          _StatChip(
            value: winRateLabel,
            label: '직관 승률',
            accentColor: teamColor,
            isDark: isDark,
          ),
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final String value;
  final String label;
  final Color accentColor;
  final bool isDark;

  const _StatChip({
    required this.value,
    required this.label,
    required this.accentColor,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 8),
        decoration: BoxDecoration(
          color: isDark
              ? const Color(0xFF1E293B).withValues(alpha: 0.86)
              : Colors.white.withValues(alpha: 0.88),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Colors.blueGrey.withValues(alpha: isDark ? 0.25 : 0.18),
          ),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w900,
                color: isDark ? Colors.white : accentColor,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: isDark ? Colors.white60 : Colors.blueGrey,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TicketStubDecoLayer extends StatelessWidget {
  final Color teamColor;
  final bool isDark;

  const _TicketStubDecoLayer({required this.teamColor, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        children: [
          Positioned(
            top: 14,
            left: 10,
            child: Transform.rotate(
              angle: -0.12,
              child: _StubSticker(
                text: 'KBO ADMIT ONE',
                teamColor: teamColor,
                isDark: isDark,
              ),
            ),
          ),
          Positioned(
            top: 18,
            right: 10,
            child: Transform.rotate(
              angle: 0.10,
              child: _StubSticker(
                text: 'TICKET ARCHIVE',
                teamColor: teamColor,
                isDark: isDark,
              ),
            ),
          ),
          Positioned(
            bottom: 18,
            left: 12,
            child: Transform.rotate(
              angle: 0.09,
              child: _StubSticker(
                text: 'BALLPARK MEMORY',
                teamColor: teamColor,
                isDark: isDark,
              ),
            ),
          ),
          Positioned(
            bottom: 16,
            right: 12,
            child: Transform.rotate(
              angle: -0.09,
              child: _StubSticker(
                text: '⚾ COLLECTOR',
                teamColor: teamColor,
                isDark: isDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StubSticker extends StatelessWidget {
  final String text;
  final Color teamColor;
  final bool isDark;

  const _StubSticker({
    required this.text,
    required this.teamColor,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF0F172A).withValues(alpha: 0.62)
            : Colors.white.withValues(alpha: 0.68),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: teamColor.withValues(alpha: isDark ? 0.38 : 0.26),
          width: 1.2,
        ),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 8.5,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.9,
          color: isDark
              ? Colors.white.withValues(alpha: 0.6)
              : teamColor.withValues(alpha: 0.62),
        ),
      ),
    );
  }
}

class _BaseballGroundPainter extends CustomPainter {
  final bool isDark;

  const _BaseballGroundPainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    // 1. 체커보드 잔디 스트라이프
    const stripeSize = 26.0;
    final darkTurf = Paint()
      ..color = isDark
          ? const Color(0xFF064E3B).withValues(alpha: 0.28)
          : const Color(0xFF15803D).withValues(alpha: 0.13);
    final crossTurf = Paint()
      ..color = isDark
          ? Colors.black.withValues(alpha: 0.14)
          : const Color(0xFF14532D).withValues(alpha: 0.05);

    for (double x = 0; x < size.width; x += stripeSize * 2) {
      canvas.drawRect(Rect.fromLTWH(x, 0, stripeSize, size.height), darkTurf);
    }
    for (double y = 0; y < size.height; y += stripeSize * 2) {
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, stripeSize), crossTurf);
    }

    final cx = size.width * 0.5;
    final homeY = size.height * 0.91;

    // 2. 외야 워닝트랙 아크 & 펜스 라인
    final warningTrackPaint = Paint()
      ..color = const Color(0xFFB9824D).withValues(alpha: isDark ? 0.25 : 0.34)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 22;
    final warningPath = Path()
      ..moveTo(-20, size.height * 0.20)
      ..quadraticBezierTo(
        cx,
        size.height * 0.02,
        size.width + 20,
        size.height * 0.20,
      );
    canvas.drawPath(warningPath, warningTrackPaint);

    final fencePaint = Paint()
      ..color = Colors.white.withValues(alpha: isDark ? 0.24 : 0.42)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    final fencePath = Path()
      ..moveTo(-20, size.height * 0.184)
      ..quadraticBezierTo(
        cx,
        size.height * 0.004,
        size.width + 20,
        size.height * 0.184,
      );
    canvas.drawPath(fencePath, fencePaint);

    // 3. 외야 동심원 컷팅 링
    final ringPaint = Paint()
      ..color = (isDark ? const Color(0xFF10B981) : const Color(0xFF15803D))
          .withValues(alpha: 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14;
    canvas.drawCircle(
      Offset(cx, size.height * 0.78),
      size.width * 0.62,
      ringPaint,
    );
    canvas.drawCircle(
      Offset(cx, size.height * 0.78),
      size.width * 0.78,
      ringPaint,
    );

    // 4. 부채꼴 내야 흙 아크 (V자 파울라인 없이 둥근 내야 스킨)
    final dirtFill = Paint()
      ..color = const Color(0xFFC68E57).withValues(alpha: isDark ? 0.26 : 0.35)
      ..style = PaintingStyle.fill;
    final infieldWidth = size.width * 0.68;
    final infieldLeft = cx - infieldWidth * 0.5;
    final infieldTop = size.height * 0.54;
    final dirtPath = Path()
      ..moveTo(infieldLeft, size.height * 0.74)
      ..arcTo(
        Rect.fromLTWH(
          infieldLeft,
          infieldTop,
          infieldWidth,
          infieldWidth * 0.92,
        ),
        math.pi,
        math.pi,
        false,
      )
      ..lineTo(cx + 46, homeY)
      ..quadraticBezierTo(cx, homeY + 22, cx - 46, homeY)
      ..close();
    canvas.drawPath(dirtPath, dirtFill);

    // 5. 내야 안쪽 잔디 다이아몬드 컷아웃
    final secondBaseY = size.height * 0.575;
    final moundY = size.height * 0.735;
    final diamondGrass = Path()
      ..moveTo(cx, secondBaseY + 12)
      ..lineTo(cx + size.width * 0.24, moundY)
      ..lineTo(cx, homeY - 14)
      ..lineTo(cx - size.width * 0.24, moundY)
      ..close();
    canvas.drawPath(
      diamondGrass,
      Paint()
        ..color = (isDark ? const Color(0xFF065F46) : const Color(0xFF22A052))
            .withValues(alpha: isDark ? 0.34 : 0.22),
    );
    canvas.drawPath(
      diamondGrass,
      Paint()
        ..color = const Color(0xFFB9824D).withValues(alpha: 0.38)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );

    // 6. 투수 마운드 & 투수판
    canvas.drawCircle(
      Offset(cx, moundY),
      21,
      Paint()
        ..color = const Color(
          0xFFC68E57,
        ).withValues(alpha: isDark ? 0.36 : 0.48),
    );
    canvas.drawCircle(
      Offset(cx, moundY),
      21,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, moundY), width: 15, height: 3.5),
        const Radius.circular(1),
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.85),
    );

    // 7. 1, 2, 3루 흙 패치 & 베이스
    final basePositions = [
      Offset(cx, secondBaseY),
      Offset(cx + size.width * 0.265, moundY),
      Offset(cx - size.width * 0.265, moundY),
    ];
    for (final pos in basePositions) {
      canvas.drawCircle(
        pos,
        12,
        Paint()
          ..color = const Color(
            0xFFC68E57,
          ).withValues(alpha: isDark ? 0.35 : 0.45),
      );
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(math.pi / 4);
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: 10, height: 10),
        Paint()..color = Colors.white.withValues(alpha: 0.88),
      );
      canvas.restore();
    }

    // 8. 홈플레이트 서클 + 배터박스 + 오각형 홈플레이트
    canvas.drawCircle(
      Offset(cx, homeY),
      25,
      Paint()
        ..color = const Color(
          0xFFC68E57,
        ).withValues(alpha: isDark ? 0.38 : 0.48),
    );
    final boxPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;
    canvas.drawRect(
      Rect.fromCenter(center: Offset(cx - 14, homeY), width: 9, height: 16),
      boxPaint,
    );
    canvas.drawRect(
      Rect.fromCenter(center: Offset(cx + 14, homeY), width: 9, height: 16),
      boxPaint,
    );
    final plate = Path()
      ..moveTo(cx, homeY + 5)
      ..lineTo(cx - 5, homeY)
      ..lineTo(cx - 5, homeY - 5)
      ..lineTo(cx + 5, homeY - 5)
      ..lineTo(cx + 5, homeY)
      ..close();
    canvas.drawPath(
      plate,
      Paint()..color = Colors.white.withValues(alpha: 0.92),
    );
  }

  @override
  bool shouldRepaint(covariant _BaseballGroundPainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}

class _BaseballStitchPainter extends CustomPainter {
  final Color color;

  const _BaseballStitchPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final leftCurve = Path()
      ..moveTo(-10, size.height * 0.08)
      ..cubicTo(
        size.width * 0.28,
        size.height * 0.25,
        size.width * 0.28,
        size.height * 0.75,
        -10,
        size.height * 0.92,
      );
    final rightCurve = Path()
      ..moveTo(size.width + 10, size.height * 0.08)
      ..cubicTo(
        size.width * 0.72,
        size.height * 0.25,
        size.width * 0.72,
        size.height * 0.75,
        size.width + 10,
        size.height * 0.92,
      );

    _drawChevronSeam(canvas, leftCurve);
    _drawChevronSeam(canvas, rightCurve);
  }

  void _drawChevronSeam(Canvas canvas, Path path) {
    final groovePaint = Paint()
      ..color = color.withValues(alpha: (color.a * 0.22).clamp(0.0, 1.0))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.6
      ..strokeCap = StrokeCap.round;
    final dashPaint = Paint()
      ..color = color.withValues(alpha: (color.a * 0.55).clamp(0.0, 1.0))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.15
      ..strokeCap = StrokeCap.round;
    final threadPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(path, groovePaint);

    const spacing = 16.0;
    const armLen = 9.5;
    const stitchAngle = 38 * math.pi / 180;
    final sinA = math.sin(stitchAngle);
    final cosA = math.cos(stitchAngle);

    for (final metric in path.computeMetrics()) {
      final totalLen = metric.length;
      for (double d = 0; d < totalLen; d += 6.0) {
        final end = math.min(d + 3.0, totalLen);
        canvas.drawPath(metric.extractPath(d, end), dashPaint);
      }

      for (double s = 8.0; s < totalLen - 8.0; s += spacing) {
        final tangent = metric.getTangentForOffset(s);
        if (tangent == null) continue;
        final pos = tangent.position;
        final tan = tangent.vector;
        final norm = Offset(-tan.dy, tan.dx);
        final apex = Offset(pos.dx + tan.dx * 1.5, pos.dy + tan.dy * 1.5);

        for (final side in const [-1.0, 1.0]) {
          final vx = -tan.dx * sinA + side * norm.dx * cosA;
          final vy = -tan.dy * sinA + side * norm.dy * cosA;
          final start = Offset(apex.dx + vx * 1.1, apex.dy + vy * 1.1);
          final end = Offset(apex.dx + vx * armLen, apex.dy + vy * armLen);
          canvas.drawLine(start, end, threadPaint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BaseballStitchPainter oldDelegate) =>
      oldDelegate.color != color;
}
