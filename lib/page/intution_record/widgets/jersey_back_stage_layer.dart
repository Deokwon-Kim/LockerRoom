import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lockerroom/model/ticket_book_theme_config.dart';

class JerseyTeamSpec {
  final String name;
  final Color homeBase;
  final Color homeTrim;
  final Color hNameCol;
  final Color hNumFill;
  final Color hNumStroke;
  final Color awayBase;
  final Color awayTrim;
  final Color aNameCol;
  final Color aNumFill;
  final Color aNumStroke;
  final bool pinstripe;
  final bool inlineNum;
  final double numSkewDeg;
  final double archDepth;
  final double numStrokeW;
  final String defName;
  final String defNum;

  const JerseyTeamSpec({
    required this.name,
    required this.homeBase,
    required this.homeTrim,
    required this.hNameCol,
    required this.hNumFill,
    required this.hNumStroke,
    required this.awayBase,
    required this.awayTrim,
    required this.aNameCol,
    required this.aNumFill,
    required this.aNumStroke,
    this.pinstripe = false,
    this.inlineNum = false,
    this.numSkewDeg = 0,
    this.archDepth = 42,
    this.numStrokeW = 6.0,
    required this.defName,
    required this.defNum,
  });

  static const List<JerseyTeamSpec> all = [
    JerseyTeamSpec(
      name: '두산',
      homeBase: Color(0xFFF8FAFC),
      homeTrim: Color(0xFF131D36),
      hNameCol: Color(0xFF131D36),
      hNumFill: Color(0xFF131D36),
      hNumStroke: Color(0xFFB91C1C),
      awayBase: Color(0xFF131D36),
      awayTrim: Color(0xFFFFFFFF),
      aNameCol: Color(0xFFFFFFFF),
      aNumFill: Color(0xFFFFFFFF),
      aNumStroke: Color(0xFFB91C1C),
      archDepth: 56,
      numStrokeW: 6.5,
      defName: '김 택 연',
      defNum: '63',
    ),
    JerseyTeamSpec(
      name: 'LG',
      homeBase: Color(0xFFFFFFFF),
      homeTrim: Color(0xFF111111),
      hNameCol: Color(0xFF111111),
      hNumFill: Color(0xFF111111),
      hNumStroke: Color(0xFF3F3F46),
      awayBase: Color(0xFF111111),
      awayTrim: Color(0xFFFFFFFF),
      aNameCol: Color(0xFFFFFFFF),
      aNumFill: Color(0xFFFFFFFF),
      aNumStroke: Color(0xFFD4D4D8),
      pinstripe: true,
      archDepth: 42,
      numStrokeW: 6.0,
      defName: '홍 창 기',
      defNum: '51',
    ),
    JerseyTeamSpec(
      name: 'SSG',
      homeBase: Color(0xFFFFFFFF),
      homeTrim: Color(0xFFCE0E2D),
      hNameCol: Color(0xFF18181B),
      hNumFill: Color(0xFFCE0E2D),
      hNumStroke: Color(0xFF991B1B),
      awayBase: Color(0xFFCE0E2D),
      awayTrim: Color(0xFFFFFFFF),
      aNameCol: Color(0xFFFFFFFF),
      aNumFill: Color(0xFFFFFFFF),
      aNumStroke: Color(0xFFB91C1C),
      archDepth: 40,
      numStrokeW: 4.5,
      defName: '최 정',
      defNum: '14',
    ),
    JerseyTeamSpec(
      name: '롯데',
      homeBase: Color(0xFFFAF8F2),
      homeTrim: Color(0xFF041E42),
      hNameCol: Color(0xFF041E42),
      hNumFill: Color(0xFFD00F31),
      hNumStroke: Color(0xFF041E42),
      awayBase: Color(0xFF041E42),
      awayTrim: Color(0xFFD00F31),
      aNameCol: Color(0xFFFFFFFF),
      aNumFill: Color(0xFFD00F31),
      aNumStroke: Color(0xFF041E42),
      inlineNum: true,
      numSkewDeg: -8,
      archDepth: 44,
      numStrokeW: 6.0,
      defName: '전 준 우',
      defNum: '8',
    ),
    JerseyTeamSpec(
      name: '한화',
      homeBase: Color(0xFFF8FAFC),
      homeTrim: Color(0xFFFC4E00),
      hNameCol: Color(0xFF1E293B),
      hNumFill: Color(0xFFFC4E00),
      hNumStroke: Color(0xFFFC4E00),
      awayBase: Color(0xFFFC4E00),
      awayTrim: Color(0xFF1E293B),
      aNameCol: Color(0xFF1E293B),
      aNumFill: Color(0xFF1E293B),
      aNumStroke: Color(0xFF1E293B),
      archDepth: 40,
      numStrokeW: 0,
      defName: '류 현 진',
      defNum: '99',
    ),
    JerseyTeamSpec(
      name: '키움',
      homeBase: Color(0xFFFFFFFF),
      homeTrim: Color(0xFF570514),
      hNameCol: Color(0xFF570514),
      hNumFill: Color(0xFF570514),
      hNumStroke: Color(0xFFE11D48),
      awayBase: Color(0xFF570514),
      awayTrim: Color(0xFFFFFFFF),
      aNameCol: Color(0xFFFFFFFF),
      aNumFill: Color(0xFFFFFFFF),
      aNumStroke: Color(0xFFE11D48),
      archDepth: 0,
      numStrokeW: 7.5,
      defName: '안 우 진',
      defNum: '41',
    ),
    JerseyTeamSpec(
      name: '삼성',
      homeBase: Color(0xFFF8FAFC),
      homeTrim: Color(0xFF074CA1),
      hNameCol: Color(0xFF074CA1),
      hNumFill: Color(0xFF074CA1),
      hNumStroke: Color(0xFFFFFFFF),
      awayBase: Color(0xFF074CA1),
      awayTrim: Color(0xFFFFFFFF),
      aNameCol: Color(0xFFFFFFFF),
      aNumFill: Color(0xFFFFFFFF),
      aNumStroke: Color(0xFF032652),
      archDepth: 42,
      numStrokeW: 6.0,
      defName: '구 자 욱',
      defNum: '5',
    ),
    JerseyTeamSpec(
      name: '기아',
      homeBase: Color(0xFFF8FAFC),
      homeTrim: Color(0xFFEA0029),
      hNameCol: Color(0xFF18181B),
      hNumFill: Color(0xFF18181B),
      hNumStroke: Color(0xFFEA0029),
      awayBase: Color(0xFF18181B),
      awayTrim: Color(0xFFEA0029),
      aNameCol: Color(0xFFFFFFFF),
      aNumFill: Color(0xFFFFFFFF),
      aNumStroke: Color(0xFFEA0029),
      archDepth: 42,
      numStrokeW: 6.0,
      defName: '김 도 영',
      defNum: '5',
    ),
    JerseyTeamSpec(
      name: 'NC',
      homeBase: Color(0xFFF8FAFC),
      homeTrim: Color(0xFF315288),
      hNameCol: Color(0xFF315288),
      hNumFill: Color(0xFF315288),
      hNumStroke: Color(0xFFC8A96A),
      awayBase: Color(0xFF1D3557),
      awayTrim: Color(0xFFC8A96A),
      aNameCol: Color(0xFFFFFFFF),
      aNumFill: Color(0xFFFFFFFF),
      aNumStroke: Color(0xFFC8A96A),
      archDepth: 42,
      numStrokeW: 6.0,
      defName: '박 민 우',
      defNum: '2',
    ),
    JerseyTeamSpec(
      name: 'KT',
      homeBase: Color(0xFFF8FAFC),
      homeTrim: Color(0xFF111827),
      hNameCol: Color(0xFF111827),
      hNumFill: Color(0xFF111827),
      hNumStroke: Color(0xFFEF4444),
      awayBase: Color(0xFF111827),
      awayTrim: Color(0xFFEF4444),
      aNameCol: Color(0xFFFFFFFF),
      aNumFill: Color(0xFFFFFFFF),
      aNumStroke: Color(0xFFEF4444),
      archDepth: 42,
      numStrokeW: 6.0,
      defName: '강 백 호',
      defNum: '50',
    ),
  ];

  static JerseyTeamSpec resolve(String? teamName, Color fallbackColor) {
    final raw = (teamName ?? '').trim().toUpperCase();
    for (final spec in all) {
      if (raw.contains(spec.name.toUpperCase())) return spec;
    }
    if (raw.contains('KIA')) {
      return all.firstWhere((e) => e.name == '기아');
    }
    if (raw.contains('SK')) {
      return all.firstWhere((e) => e.name == 'SSG');
    }
    if (raw.contains('넥센')) {
      return all.firstWhere((e) => e.name == '키움');
    }
    return JerseyTeamSpec(
      name: raw.isEmpty ? 'ILU' : raw,
      homeBase: const Color(0xFFF8FAFC),
      homeTrim: fallbackColor,
      hNameCol: fallbackColor,
      hNumFill: fallbackColor,
      hNumStroke: Colors.white,
      awayBase: fallbackColor,
      awayTrim: Colors.white,
      aNameCol: Colors.white,
      aNumFill: Colors.white,
      aNumStroke: Colors.black87,
      defName: 'ILU',
      defNum: '1',
    );
  }
}

class JerseyBackStageLayer extends StatelessWidget {
  final TicketBookThemeConfig config;
  final String? teamName;
  final Color teamColor;

  const JerseyBackStageLayer({
    super.key,
    required this.config,
    required this.teamName,
    required this.teamColor,
  });

  @override
  Widget build(BuildContext context) {
    final spec = JerseyTeamSpec.resolve(teamName, teamColor);
    final isAway = config.bgTheme == TicketBookBgTheme.jerseyAway;

    return CustomPaint(
      painter: _JerseyBackPainter(
        spec: spec,
        isAway: isAway,
        markStyle: config.jerseyMarkStyle,
        jerseyName: (config.jerseyName ?? '').trim(),
        jerseyNumber: (config.jerseyNumber ?? '').trim(),
      ),
      child: const SizedBox.expand(),
    );
  }
}

class _JerseyBackPainter extends CustomPainter {
  final JerseyTeamSpec spec;
  final bool isAway;
  final JerseyMarkStyle markStyle;
  final String jerseyName;
  final String jerseyNumber;

  const _JerseyBackPainter({
    required this.spec,
    required this.isAway,
    required this.markStyle,
    required this.jerseyName,
    required this.jerseyNumber,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final s = w / 450.0;

    final base = isAway ? spec.awayBase : spec.homeBase;
    final trim = isAway ? spec.awayTrim : spec.homeTrim;

    Color nameCol = isAway ? spec.aNameCol : spec.hNameCol;
    Color numFill = isAway ? spec.aNumFill : spec.hNumFill;
    Color numStroke = isAway ? spec.aNumStroke : spec.hNumStroke;

    switch (markStyle) {
      case JerseyMarkStyle.auto:
        break;
      case JerseyMarkStyle.gold:
        nameCol = const Color(0xFFFACC15);
        numFill = const Color(0xFFFACC15);
        numStroke = const Color(0xFF1E293B);
        break;
      case JerseyMarkStyle.retro:
        nameCol = const Color(0xFFDC2626);
        numFill = const Color(0xFFDC2626);
        numStroke = Colors.white;
        break;
      case JerseyMarkStyle.mono:
        nameCol = const Color(0xFF18181B);
        numFill = const Color(0xFF18181B);
        numStroke = Colors.white;
        break;
    }

    // 1. Base fabric fill
    canvas.drawRect(Offset.zero & size, Paint()..color = base);

    // 2. Pinstripe (LG home)
    if (!isAway && spec.pinstripe) {
      final pinPaint = Paint()
        ..color = spec.homeTrim.withValues(alpha: 0.28)
        ..strokeWidth = 1.5 * s;
      final step = 24.0 * s;
      for (double x = 12 * s; x < w; x += step) {
        canvas.drawLine(Offset(x, 0), Offset(x, h), pinPaint);
      }
    }

    // 3. Subtle mesh dot texture
    final meshAlpha = isAway ? 0.035 : 0.018;
    final meshColor = (isAway ? Colors.white : Colors.black).withValues(
      alpha: meshAlpha,
    );
    final meshPaint = Paint()..color = meshColor;
    final meshStepX = 8.0 * s;
    final meshStepY = 10.0 * s;
    for (double y = 0; y < h; y += meshStepY) {
      for (double x = 0; x < w; x += meshStepX) {
        canvas.drawCircle(Offset(x, y), 0.65 * s, meshPaint);
      }
    }

    // 4. Even bright fabric finish (no dark top/edge gradient)
    if (isAway) {
      final sheenPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white.withValues(alpha: 0.06), Colors.transparent],
        ).createShader(Offset.zero & size);
      canvas.drawRect(Offset.zero & size, sheenPaint);
    }

    // 5. Left & right sleeves with team cuff trim & upright armhole seams
    // Soft cuff shadow right below the trim (fades out cleanly, no hard block)
    final cuffShadow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.0 * s
      ..strokeCap = StrokeCap.round
      ..color = Colors.black.withValues(alpha: isAway ? 0.22 : 0.06);
    final leftCuffShadow = Path()
      ..moveTo(-4 * s, 211 * s)
      ..quadraticBezierTo(28 * s, 217 * s, 54 * s, 211 * s);
    final rightCuffShadow = Path()
      ..moveTo(w + 4 * s, 211 * s)
      ..quadraticBezierTo(w - 28 * s, 217 * s, w - 54 * s, 211 * s);
    canvas.drawPath(leftCuffShadow, cuffShadow);
    canvas.drawPath(rightCuffShadow, cuffShadow);

    // Sleeve cuff trim bands
    final cuffPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9.0 * s
      ..strokeCap = StrokeCap.round
      ..color = trim;
    final leftCuff = Path()
      ..moveTo(-4 * s, 206 * s)
      ..quadraticBezierTo(28 * s, 212 * s, 54 * s, 206 * s);
    final rightCuff = Path()
      ..moveTo(w + 4 * s, 206 * s)
      ..quadraticBezierTo(w - 28 * s, 212 * s, w - 54 * s, 206 * s);
    canvas.drawPath(leftCuff, cuffPaint);
    canvas.drawPath(rightCuff, cuffPaint);

    // Subtle inner cuff stitch line
    final cuffStitch = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6 * s
      ..color = base.withValues(alpha: 0.45);
    final leftCuffStitch = Path()
      ..moveTo(-2 * s, 200 * s)
      ..quadraticBezierTo(28 * s, 206 * s, 53 * s, 200 * s);
    final rightCuffStitch = Path()
      ..moveTo(w + 2 * s, 200 * s)
      ..quadraticBezierTo(w - 28 * s, 206 * s, w - 53 * s, 200 * s);
    canvas.drawPath(leftCuffStitch, cuffStitch);
    canvas.drawPath(rightCuffStitch, cuffStitch);

    final backEndY = h < 460 ? h * 0.62 : (365 * s).clamp(240 * s, h);
    final seamPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6 * s
      ..strokeCap = StrokeCap.round
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.black.withValues(alpha: isAway ? 0.24 : 0.11),
          Colors.black.withValues(alpha: isAway ? 0.24 : 0.11),
          Colors.black.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.78, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, w, backEndY));
    final leftSeam = Path()
      ..moveTo(132 * s, 4 * s)
      ..quadraticBezierTo(68 * s, 56 * s, 52 * s, 168 * s)
      ..quadraticBezierTo(52 * s, 200 * s, 55 * s, 216 * s)
      ..lineTo(55 * s, backEndY);
    final rightSeam = Path()
      ..moveTo(318 * s, 4 * s)
      ..quadraticBezierTo(382 * s, 56 * s, 398 * s, 168 * s)
      ..quadraticBezierTo(398 * s, 200 * s, 395 * s, 216 * s)
      ..lineTo(395 * s, backEndY);
    canvas.drawPath(leftSeam, seamPaint);
    canvas.drawPath(rightSeam, seamPaint);

    // 6. Upright collar neckline & trim
    final collarBg = Path()
      ..moveTo(144 * s, 0)
      ..quadraticBezierTo(225 * s, 52 * s, 306 * s, 0)
      ..close();
    canvas.drawPath(
      collarBg,
      Paint()..color = Colors.black.withValues(alpha: 0.22),
    );
    final collarRib = Path()
      ..moveTo(144 * s, 0)
      ..quadraticBezierTo(225 * s, 54 * s, 306 * s, 0);
    canvas.drawPath(
      collarRib,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14 * s
        ..color = trim,
    );
    final collarInner = Path()
      ..moveTo(154 * s, 0)
      ..quadraticBezierTo(225 * s, 42 * s, 296 * s, 0);
    canvas.drawPath(
      collarInner,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2 * s
        ..color = base.withValues(alpha: 0.45),
    );

    // 7. Player name & number (responsive for full stage vs compact customize/share stage)
    final isCompactStage = h < 460;
    final markScale = isCompactStage ? (h / 460.0).clamp(0.76, 1.0) : 1.0;

    final safeName = jerseyName.toUpperCase();
    if (safeName.isNotEmpty) {
      final hasLgOutline =
          spec.name == 'LG' && !isAway && markStyle == JerseyMarkStyle.auto;
      _paintName(
        canvas: canvas,
        w: w,
        s: s,
        markScale: markScale,
        isCompactStage: isCompactStage,
        text: safeName,
        fillColor: nameCol,
        outlineColor: hasLgOutline ? const Color(0xFF3F3F46) : null,
      );
    }

    // 8. Player number
    if (jerseyNumber.isNotEmpty) {
      _paintNumber(
        canvas: canvas,
        w: w,
        s: s,
        markScale: markScale,
        isCompactStage: isCompactStage,
        text: jerseyNumber,
        base: base,
        fillColor: numFill,
        strokeColor: numStroke,
      );
    }
  }

  void _paintName({
    required Canvas canvas,
    required double w,
    required double s,
    required double markScale,
    required bool isCompactStage,
    required String text,
    required Color fillColor,
    Color? outlineColor,
  }) {
    final archDepth = spec.archDepth * markScale;
    final baseEndY = isCompactStage ? 116.0 : 144.0;
    final endY = (baseEndY - (42.0 * markScale - archDepth) * 0.5) * s;
    final topY = endY - archDepth * s;
    final fontSize = 34.0 * s * markScale;
    final hasHangul = RegExp(r'[\uAC00-\uD7A3\u3131-\u318E]').hasMatch(text);
    final nameScaleX = hasHangul ? 1.0 : 0.90;
    final nameScaleY = hasHangul ? 1.04 : 1.20;

    if (archDepth <= 0.5) {
      final style = TextStyle(
        fontSize: fontSize,
        fontWeight: FontWeight.w900,
        letterSpacing: 6.0 * s,
        color: fillColor,
      );
      final tp = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: TextDirection.ltr,
      )..layout();
      canvas.save();
      canvas.translate(w / 2, endY);
      canvas.scale(nameScaleX, nameScaleY);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height * 0.85));
      canvas.restore();
      return;
    }

    // Quadratic Bezier curve from x0 to x2
    final p0 = Offset(72 * s, endY);
    final p1 = Offset(225 * s, topY);
    final p2 = Offset(378 * s, endY);

    final chars = text.split('');
    final charCount = chars.length;
    final charStep = 0.095;
    final totalSpan = (charCount - 1) * charStep;
    final startT = (0.5 - totalSpan / 2).clamp(0.08, 0.48);

    for (int i = 0; i < charCount; i++) {
      final ch = chars[i];
      if (ch == ' ') continue;
      final t = (startT + i * charStep).clamp(0.05, 0.95);
      final mt = 1 - t;
      final pos = Offset(
        mt * mt * p0.dx + 2 * mt * t * p1.dx + t * t * p2.dx,
        mt * mt * p0.dy + 2 * mt * t * p1.dy + t * t * p2.dy,
      );
      final d = Offset(
        2 * mt * (p1.dx - p0.dx) + 2 * t * (p2.dx - p1.dx),
        2 * mt * (p1.dy - p0.dy) + 2 * t * (p2.dy - p1.dy),
      );
      final angle = math.atan2(d.dy, d.dx);

      final tpFill = TextPainter(
        text: TextSpan(
          text: ch,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w900,
            color: fillColor,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(angle);
      canvas.scale(nameScaleX, nameScaleY);
      if (outlineColor != null) {
        final tpStroke = TextPainter(
          text: TextSpan(
            text: ch,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w900,
              foreground: Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = 2.2 * s
                ..strokeJoin = StrokeJoin.round
                ..color = outlineColor,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tpStroke.paint(
          canvas,
          Offset(-tpStroke.width / 2, -tpStroke.height * 0.85),
        );
      }
      tpFill.paint(canvas, Offset(-tpFill.width / 2, -tpFill.height * 0.85));
      canvas.restore();
    }
  }

  void _paintNumber({
    required Canvas canvas,
    required double w,
    required double s,
    required double markScale,
    required bool isCompactStage,
    required String text,
    required Color base,
    required Color fillColor,
    required Color strokeColor,
  }) {
    final fontSize = (isCompactStage ? 104.0 : 102.0) * s * markScale;
    final centerY = (isCompactStage ? 158.0 : 210.0) * s;
    final center = Offset(w / 2, centerY);

    void drawTextLayer({Color? fill, Color? stroke, double? strokeW}) {
      final tp = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w900,
            letterSpacing: 4 * s * markScale,
            height: 1.0,
            color: stroke == null ? fill : null,
            foreground: stroke != null
                ? (Paint()
                    ..style = PaintingStyle.stroke
                    ..strokeWidth = (strokeW ?? 6.0) * s * markScale
                    ..strokeJoin = StrokeJoin.round
                    ..color = stroke)
                : null,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
    }

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(0.84, 1.26);
    if (spec.inlineNum && markStyle == JerseyMarkStyle.auto) {
      final skewRad = spec.numSkewDeg * math.pi / 180.0;
      canvas.skew(math.tan(skewRad), 0);
      drawTextLayer(stroke: fillColor, strokeW: 14);
      drawTextLayer(stroke: base, strokeW: 6);
      drawTextLayer(fill: fillColor);
    } else {
      if (spec.numStrokeW > 0 || markStyle != JerseyMarkStyle.auto) {
        final effectiveW = markStyle == JerseyMarkStyle.auto
            ? spec.numStrokeW
            : 6.0;
        if (effectiveW > 0) {
          drawTextLayer(stroke: strokeColor, strokeW: effectiveW);
        }
      }
      drawTextLayer(fill: fillColor);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _JerseyBackPainter oldDelegate) {
    return oldDelegate.spec.name != spec.name ||
        oldDelegate.isAway != isAway ||
        oldDelegate.markStyle != markStyle ||
        oldDelegate.jerseyName != jerseyName ||
        oldDelegate.jerseyNumber != jerseyNumber;
  }
}
