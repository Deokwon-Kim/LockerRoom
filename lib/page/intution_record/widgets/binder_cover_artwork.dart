import 'package:flutter/material.dart';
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
