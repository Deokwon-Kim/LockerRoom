import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:lockerroom/page/intution_record/widgets/jersey_back_stage_layer.dart';

class PhotoismStitchPainter extends CustomPainter {
  final bool isStrip;
  const PhotoismStitchPainter({required this.isStrip});

  @override
  void paint(Canvas canvas, Size size) {
    // 우상단 실밥 아크
    _drawRealisticArc(
      canvas,
      Offset(size.width * (isStrip ? 0.54 : 0.62), -6),
      Offset(size.width * 0.80, 18),
      Offset(size.width + 6, 36),
    );
    // 우측 중단 실밥 아크
    _drawRealisticArc(
      canvas,
      Offset(size.width + 4, size.height * 0.28),
      Offset(size.width - 10, size.height * 0.40),
      Offset(size.width + 2, size.height * 0.52),
    );
    // 좌하단 실밥 아크
    _drawRealisticArc(
      canvas,
      Offset(-4, size.height * 0.72),
      Offset(12, size.height * 0.82),
      Offset(4, size.height * 0.92),
    );
  }

  void _drawRealisticArc(
    Canvas canvas,
    Offset p0,
    Offset p1,
    Offset p2,
  ) {
    final seamPath = Path()
      ..moveTo(p0.dx, p0.dy)
      ..quadraticBezierTo(p1.dx, p1.dy, p2.dx, p2.dy);

    // 1) Recessed leather seam groove
    final groovePaint = Paint()
      ..color = const Color(0xFF16231C).withValues(alpha: 0.065)
      ..strokeWidth = 6.2
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawPath(seamPath, groovePaint);

    // 2) Subtle dashed seam guide along the arc
    final dashPaint = Paint()
      ..color = const Color(0xFFB83B30).withValues(alpha: 0.24)
      ..strokeWidth = 1.25
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final shadowPaint = Paint()
      ..color = const Color(0xFF16231C).withValues(alpha: 0.12)
      ..strokeWidth = 3.9
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final holePaint = Paint()
      ..color = const Color(0xFF8C2A21).withValues(alpha: 0.55)
      ..style = PaintingStyle.fill;
    final threadPaint = Paint()
      ..color = const Color(0xFFC9473B)
      ..strokeWidth = 2.9
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final highlightPaint = Paint()
      ..color = const Color(0xFFE56E61).withValues(alpha: 0.65)
      ..strokeWidth = 0.85
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    const spacing = 14.2;
    const armLen = 11.2;
    const stitchAngle = 38 * math.pi / 180;
    final sinA = math.sin(stitchAngle);
    final cosA = math.cos(stitchAngle);

    for (final metric in seamPath.computeMetrics()) {
      final totalLen = metric.length;

      // Dashed guide line
      for (double d = 0; d < totalLen; d += 5.2) {
        final end = math.min(d + 2.6, totalLen);
        canvas.drawPath(metric.extractPath(d, end), dashPaint);
      }

      // Uniform arc-length chevron (V) stitch pairs
      final shadows = <(Offset, Offset)>[];
      final holes = <Offset>[];
      final threads = <(Offset, Offset)>[];
      final highlights = <(Offset, Offset)>[];

      for (double s = 7.5; s < totalLen - 7.5; s += spacing) {
        final tangent = metric.getTangentForOffset(s);
        if (tangent == null) continue;
        final pos = tangent.position;
        final tan = tangent.vector;
        final norm = Offset(-tan.dy, tan.dx);

        // Chevron apex slightly forward along tangent
        final apex = Offset(pos.dx + tan.dx * 1.8, pos.dy + tan.dy * 1.8);

        for (final side in const [-1.0, 1.0]) {
          final vx = -tan.dx * sinA + side * norm.dx * cosA;
          final vy = -tan.dy * sinA + side * norm.dy * cosA;

          final start = Offset(apex.dx + vx * 1.15, apex.dy + vy * 1.15);
          final end = Offset(apex.dx + vx * armLen, apex.dy + vy * armLen);

          shadows.add((
            Offset(start.dx + 0.5, start.dy + 0.9),
            Offset(end.dx + 0.5, end.dy + 0.9),
          ));
          holes.add(end);
          threads.add((start, end));
          highlights.add((
            Offset(start.dx + vx * 1.45, start.dy + vy * 1.45),
            Offset(end.dx - vx * 1.8, end.dy - vy * 1.8),
          ));
        }
      }

      // Layer order: shadows -> stitch holes -> main threads -> highlights
      for (final seg in shadows) {
        canvas.drawLine(seg.$1, seg.$2, shadowPaint);
      }
      for (final pt in holes) {
        canvas.drawCircle(pt, 1.6, holePaint);
      }
      for (final seg in threads) {
        canvas.drawLine(seg.$1, seg.$2, threadPaint);
      }
      for (final seg in highlights) {
        canvas.drawLine(seg.$1, seg.$2, highlightPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant PhotoismStitchPainter oldDelegate) =>
      oldDelegate.isStrip != isStrip;
}

class GridPaperPainter extends CustomPainter {
  final Color tapeColor;
  const GridPaperPainter({required this.tapeColor});

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = const Color(0xFF94A3B8).withValues(alpha: 0.16)
      ..strokeWidth = 0.8;
    for (double x = 0; x < size.width; x += 16) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += 16) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final tapePaint = Paint()..color = tapeColor.withValues(alpha: 0.72);
    canvas.save();
    canvas.translate(16, 44);
    canvas.rotate(-0.4);
    canvas.drawRect(const Rect.fromLTWH(-20, -5, 40, 10), tapePaint);
    canvas.restore();

    canvas.save();
    canvas.translate(size.width - 16, 44);
    canvas.rotate(0.4);
    canvas.drawRect(const Rect.fromLTWH(-20, -5, 40, 10), tapePaint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant GridPaperPainter oldDelegate) =>
      oldDelegate.tapeColor != tapeColor;
}

class ReceiptBarcodePainter extends CustomPainter {
  final Color barColor;
  const ReceiptBarcodePainter({this.barColor = const Color(0xD6111827)});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = barColor;
    const widths = [2.0, 1.0, 3.0, 1.5, 2.5, 1.0, 2.0, 3.5, 1.0, 2.0];
    double x = 0;
    int i = 0;
    while (x < size.width) {
      final w = widths[i % widths.length];
      canvas.drawRect(Rect.fromLTWH(x, 0, w, size.height), paint);
      x += w + (i.isEven ? 2.0 : 3.2);
      i++;
    }
  }

  @override
  bool shouldRepaint(covariant ReceiptBarcodePainter oldDelegate) =>
      oldDelegate.barColor != barColor;
}

class CandyCaneStripPainter extends CustomPainter {
  const CandyCaneStripPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final redPaint = Paint()..color = const Color(0xFFDC2626);
    final creamPaint = Paint()..color = const Color(0xFFFFF7ED);
    canvas.drawRect(Offset.zero & size, creamPaint);
    const stripeW = 8.0;
    for (
      double x = -size.height;
      x < size.width + size.height;
      x += stripeW * 2
    ) {
      final path = Path()
        ..moveTo(x, size.height)
        ..lineTo(x + stripeW, size.height)
        ..lineTo(x + stripeW + size.height, 0)
        ..lineTo(x + size.height, 0)
        ..close();
      canvas.drawPath(path, redPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class RibbonBookmarkClipper extends CustomClipper<Path> {
  const RibbonBookmarkClipper();

  @override
  Path getClip(Size size) {
    return Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(size.width * 0.5, size.height * 0.76)
      ..lineTo(0, size.height)
      ..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class DashedRRectBorderPainter extends CustomPainter {
  final Color color;
  final double radius;
  final double strokeWidth;
  final double dashLen;
  final double gapLen;

  const DashedRRectBorderPainter({
    required this.color,
    this.radius = 8,
    this.strokeWidth = 1.2,
    this.dashLen = 5.0,
    this.gapLen = 3.5,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);
    for (final metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final next = (distance + dashLen).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dashLen + gapLen;
      }
    }
  }

  @override
  bool shouldRepaint(covariant DashedRRectBorderPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.radius != radius ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.dashLen != dashLen ||
      oldDelegate.gapLen != gapLen;
}

class DashedHLinePainter extends CustomPainter {
  final Color color;
  const DashedHLinePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.3;
    const dash = 5.0;
    const gap = 4.0;
    double x = 0;
    while (x < size.width) {
      final end = (x + dash).clamp(0.0, size.width);
      canvas.drawLine(
        Offset(x, size.height * 0.5),
        Offset(end, size.height * 0.5),
        paint,
      );
      x += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant DashedHLinePainter oldDelegate) =>
      oldDelegate.color != color;
}

class GinghamPatternPainter extends CustomPainter {
  const GinghamPatternPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0x24F43F5E);
    const step = 18.0;
    const bar = 9.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawRect(Rect.fromLTWH(x, 0, bar, size.height), paint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, bar), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class FireworksGlowPainter extends CustomPainter {
  const FireworksGlowPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final goldGlow = Paint()
      ..shader = ui.Gradient.radial(
        Offset(size.width * 0.22, size.height * 0.18),
        size.width * 0.42,
        [const Color(0x47FBBF24), const Color(0x00FBBF24)],
      );
    final pinkGlow = Paint()
      ..shader = ui.Gradient.radial(
        Offset(size.width * 0.82, size.height * 0.72),
        size.width * 0.44,
        [const Color(0x3DF472B6), const Color(0x00F472B6)],
      );
    canvas.drawRect(Offset.zero & size, goldGlow);
    canvas.drawRect(Offset.zero & size, pinkGlow);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class FilmSprocketPainter extends CustomPainter {
  const FilmSprocketPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xB8F4F4F5);
    const holeH = 7.0;
    const gap = 6.0;
    for (double y = 0; y < size.height; y += holeH + gap) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0, y, size.width, holeH),
          const Radius.circular(1.5),
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class ScallopedLacePainter extends CustomPainter {
  const ScallopedLacePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFFFFFFFF);
    const r = 6.0;
    for (double x = r; x < size.width + r; x += r * 2) {
      canvas.drawCircle(Offset(x, 0), r, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class SignaturePinstripePainter extends CustomPainter {
  final Color stripeColor;
  const SignaturePinstripePainter({required this.stripeColor});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = stripeColor
      ..strokeWidth = 6;
    for (double x = 8; x < size.width; x += 14) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(covariant SignaturePinstripePainter oldDelegate) =>
      oldDelegate.stripeColor != stripeColor;
}

class JerseyTopperPainter extends CustomPainter {
  final JerseyTeamSpec spec;
  final bool isAway;
  final String jerseyName;
  final String jerseyNumber;

  const JerseyTopperPainter({
    required this.spec,
    required this.isAway,
    required this.jerseyName,
    required this.jerseyNumber,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final base = isAway ? spec.awayBase : spec.homeBase;
    final trim = isAway ? spec.awayTrim : spec.homeTrim;
    final nameCol = isAway ? spec.aNameCol : spec.hNameCol;
    final numFill = isAway ? spec.aNumFill : spec.hNumFill;
    final numStroke = isAway ? spec.aNumStroke : spec.hNumStroke;

    final path = Path()
      ..moveTo(w * 0.28, h * 0.10)
      ..lineTo(w * 0.10, h * 0.23)
      ..lineTo(w * 0.03, h * 0.48)
      ..lineTo(w * 0.19, h * 0.53)
      ..lineTo(w * 0.22, h * 0.36)
      ..lineTo(w * 0.22, h * 0.95)
      ..lineTo(w * 0.78, h * 0.95)
      ..lineTo(w * 0.78, h * 0.36)
      ..lineTo(w * 0.81, h * 0.53)
      ..lineTo(w * 0.97, h * 0.48)
      ..lineTo(w * 0.90, h * 0.23)
      ..lineTo(w * 0.72, h * 0.10)
      ..quadraticBezierTo(w * 0.50, h * 0.21, w * 0.28, h * 0.10)
      ..close();

    // Die-cut white sticker border
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6.0
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(path, Paint()..color = base);
    canvas.drawPath(
      path,
      Paint()
        ..color = trim
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeJoin = StrokeJoin.round,
    );

    // Collar & sleeve trims
    final collarPath = Path()
      ..moveTo(w * 0.28, h * 0.10)
      ..quadraticBezierTo(w * 0.50, h * 0.21, w * 0.72, h * 0.10);
    canvas.drawPath(
      collarPath,
      Paint()
        ..color = trim
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.8
        ..strokeCap = StrokeCap.round,
    );

    // Player Name
    final nameTp = TextPainter(
      text: TextSpan(
        text: jerseyName,
        style: TextStyle(
          color: nameCol,
          fontSize: w * 0.095,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.4,
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    )..layout(maxWidth: w * 0.52);
    nameTp.paint(canvas, Offset((w - nameTp.width) / 2, h * 0.28));

    // Jersey Number (stroke + fill)
    final numStyle = TextStyle(
      fontSize: w * 0.30,
      fontWeight: FontWeight.w900,
      height: 1.0,
    );
    if (spec.numStrokeW > 0) {
      final strokeTp = TextPainter(
        text: TextSpan(
          text: jerseyNumber,
          style: numStyle.copyWith(
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.6
              ..color = numStroke,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      strokeTp.paint(canvas, Offset((w - strokeTp.width) / 2, h * 0.47));
    }
    final fillTp = TextPainter(
      text: TextSpan(
        text: jerseyNumber,
        style: numStyle.copyWith(color: numFill),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    fillTp.paint(canvas, Offset((w - fillTp.width) / 2, h * 0.47));
  }

  @override
  bool shouldRepaint(covariant JerseyTopperPainter oldDelegate) =>
      oldDelegate.spec.name != spec.name ||
      oldDelegate.isAway != isAway ||
      oldDelegate.jerseyName != jerseyName ||
      oldDelegate.jerseyNumber != jerseyNumber;
}

class OceanWaveFramePainter extends CustomPainter {
  const OceanWaveFramePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final wave1 = Path()
      ..moveTo(0, h * 0.45)
      ..quadraticBezierTo(w * 0.25, h * 0.1, w * 0.5, h * 0.45)
      ..quadraticBezierTo(w * 0.75, h * 0.8, w, h * 0.45)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      wave1,
      Paint()..color = const Color(0xFF38BDF8).withValues(alpha: 0.26),
    );
    final wave2 = Path()
      ..moveTo(0, h * 0.65)
      ..quadraticBezierTo(w * 0.25, h * 0.35, w * 0.5, h * 0.65)
      ..quadraticBezierTo(w * 0.75, h * 0.95, w, h * 0.65)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      wave2,
      Paint()..color = const Color(0xFF0284C7).withValues(alpha: 0.22),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class LaurelWreathPainter extends CustomPainter {
  final Color color;
  const LaurelWreathPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path()
      ..moveTo(w * 0.65, h * 0.90)
      ..cubicTo(w * 0.30, h * 0.78, w * 0.22, h * 0.45, w * 0.38, h * 0.14)
      ..moveTo(w * 0.44, h * 0.72)
      ..lineTo(w * 0.20, h * 0.66)
      ..moveTo(w * 0.36, h * 0.52)
      ..lineTo(w * 0.14, h * 0.44)
      ..moveTo(w * 0.34, h * 0.32)
      ..lineTo(w * 0.18, h * 0.22);
    canvas.drawPath(path, stroke);
  }

  @override
  bool shouldRepaint(covariant LaurelWreathPainter oldDelegate) =>
      oldDelegate.color != color;
}

class CherryBranchPainter extends CustomPainter {
  final Color strokeColor;
  const CherryBranchPainter({required this.strokeColor});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final branch = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..strokeCap = StrokeCap.round;

    final path = Path()
      ..moveTo(w, h * 0.10)
      ..cubicTo(w * 0.74, h * 0.22, w * 0.58, h * 0.40, w * 0.28, h * 0.58);
    canvas.drawPath(path, branch);

    final petalFill = Paint()..color = const Color(0xFFF4CBD3);
    canvas.drawCircle(Offset(w * 0.66, h * 0.30), 4.5, branch);
    canvas.drawCircle(Offset(w * 0.44, h * 0.48), 3.6, petalFill);
    canvas.drawCircle(Offset(w * 0.44, h * 0.48), 3.6, branch);
    canvas.drawCircle(Offset(w * 0.80, h * 0.52), 2.8, petalFill);
  }

  @override
  bool shouldRepaint(covariant CherryBranchPainter oldDelegate) =>
      oldDelegate.strokeColor != strokeColor;
}

class EditorialFilmSprocketPainter extends CustomPainter {
  final Color holeColor;
  const EditorialFilmSprocketPainter({required this.holeColor});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = holeColor;
    const holeH = 11.0;
    const gap = 14.0;
    double y = 4.0;
    while (y + holeH <= size.height) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0, y, size.width, holeH),
          const Radius.circular(2),
        ),
        paint,
      );
      y += holeH + gap;
    }
  }

  @override
  bool shouldRepaint(covariant EditorialFilmSprocketPainter oldDelegate) =>
      oldDelegate.holeColor != holeColor;
}
