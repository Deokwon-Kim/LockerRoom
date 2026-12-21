import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:lockerroom/const/color.dart';

/// Shared Threads-style ultra-transparent Liquid Glass capsule container
/// with sliding frosted glass indicator pill (used by Quiz & Intuition tab bars).
class LiquidGlassCapsuleBar extends StatelessWidget {
  final int selectedIndex;
  final List<Widget> items;
  final bool isVisible;
  final bool showPill;

  const LiquidGlassCapsuleBar({
    super.key,
    required this.selectedIndex,
    required this.items,
    this.isVisible = true,
    this.showPill = true,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final bottomInset = MediaQuery.of(context).padding.bottom;
    final floatingBottomMargin = bottomInset > 0
        ? (bottomInset * 0.42).clamp(12.0, 18.0)
        : 12.0;
    final glassBg = isDark
        ? const Color(0xFF1A1A1A).withValues(alpha: 0.10)
        : WHITE.withValues(alpha: 0.08);
    final glassBorder = WHITE.withValues(alpha: isDark ? 0.26 : 0.65);

    return IgnorePointer(
      ignoring: !isVisible,
      child: AnimatedSlide(
        offset: isVisible ? Offset.zero : const Offset(0, 1.35),
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
        child: AnimatedOpacity(
          opacity: isVisible ? 1.0 : 0.0,
          duration: const Duration(milliseconds: 220),
          child: Padding(
            padding: EdgeInsets.fromLTRB(22, 0, 22, floatingBottomMargin),
            child: RepaintBoundary(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(
                        0xFF0F172A,
                      ).withValues(alpha: isDark ? 0.42 : 0.12),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                    child: Container(
                      height: 58,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: glassBg,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: glassBorder, width: 1.0),
                      ),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final slotWidth =
                              constraints.maxWidth / items.length;
                          return Stack(
                            children: [
                              if (showPill)
                                AnimatedPositioned(
                                  duration: const Duration(milliseconds: 320),
                                  curve: Curves.easeOutBack,
                                  left: slotWidth * selectedIndex,
                                  top: 0,
                                  bottom: 0,
                                  width: slotWidth,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(999),
                                      boxShadow: [
                                        BoxShadow(
                                          color: const Color(0xFF0F172A)
                                              .withValues(
                                                alpha: isDark ? 0.28 : 0.08,
                                              ),
                                          blurRadius: 10,
                                          offset: const Offset(0, 3),
                                        ),
                                      ],
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(999),
                                      child: BackdropFilter(
                                        filter: ImageFilter.blur(
                                          sigmaX: 8,
                                          sigmaY: 8,
                                        ),
                                        child: Container(
                                          decoration: BoxDecoration(
                                            color: isDark
                                                ? WHITE.withValues(alpha: 0.12)
                                                : WHITE.withValues(alpha: 0.18),
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
                                            border: Border.all(
                                              color: WHITE.withValues(
                                                alpha: isDark ? 0.34 : 0.90,
                                              ),
                                              width: 1.1,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              Row(children: items),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class LiquidGlassHomeIcon extends StatelessWidget {
  final bool filled;
  final Color color;
  final double size;

  const LiquidGlassHomeIcon({
    super.key,
    required this.filled,
    required this.color,
    this.size = 24,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _LiquidGlassHomePainter(filled: filled, color: color),
      ),
    );
  }
}

class _LiquidGlassHomePainter extends CustomPainter {
  final bool filled;
  final Color color;

  const _LiquidGlassHomePainter({required this.filled, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final double iconW = size.width * 0.80;
    final double iconH = iconW / 1.03;
    final double dx = filled ? iconW * 0.12 : 0.0;
    final double dy = filled ? iconH * 0.12 : 0.0;
    final double ox = (size.width - iconW - dx) / 2;
    final double oy = (size.height - iconH - dy) / 2;

    Offset p(double nx, double ny, [double tx = 0, double ty = 0]) =>
        Offset(ox + tx + nx * iconW, oy + ty + ny * iconH);

    Path buildHousePath(double tx, double ty) {
      final path = Path();
      final start = p(0.394, 0.0, tx, ty);
      path.moveTo(start.dx, start.dy);

      final topR = p(0.606, 0.0, tx, ty);
      final topMidCtrl = p(0.50, -0.025, tx, ty);
      path.quadraticBezierTo(topMidCtrl.dx, topMidCtrl.dy, topR.dx, topR.dy);

      final rightRoofCtrl1 = p(0.73, 0.08, tx, ty);
      final rightRoofCtrl2 = p(0.92, 0.25, tx, ty);
      final rightShoulder = p(0.985, 0.34, tx, ty);
      path.cubicTo(
        rightRoofCtrl1.dx,
        rightRoofCtrl1.dy,
        rightRoofCtrl2.dx,
        rightRoofCtrl2.dy,
        rightShoulder.dx,
        rightShoulder.dy,
      );

      final rightWallStart = p(1.0, 0.44, tx, ty);
      final rightShoulderCtrl = p(1.0, 0.38, tx, ty);
      path.quadraticBezierTo(
        rightShoulderCtrl.dx,
        rightShoulderCtrl.dy,
        rightWallStart.dx,
        rightWallStart.dy,
      );

      final rightWallEnd = p(1.0, 0.75, tx, ty);
      path.lineTo(rightWallEnd.dx, rightWallEnd.dy);

      final bottomR = p(0.788, 1.0, tx, ty);
      final brCtrl1 = p(1.0, 0.895, tx, ty);
      final brCtrl2 = p(0.915, 1.0, tx, ty);
      path.cubicTo(
        brCtrl1.dx,
        brCtrl1.dy,
        brCtrl2.dx,
        brCtrl2.dy,
        bottomR.dx,
        bottomR.dy,
      );

      final bottomL = p(0.212, 1.0, tx, ty);
      path.lineTo(bottomL.dx, bottomL.dy);

      final leftWallEnd = p(0.0, 0.75, tx, ty);
      final blCtrl1 = p(0.085, 1.0, tx, ty);
      final blCtrl2 = p(0.0, 0.895, tx, ty);
      path.cubicTo(
        blCtrl1.dx,
        blCtrl1.dy,
        blCtrl2.dx,
        blCtrl2.dy,
        leftWallEnd.dx,
        leftWallEnd.dy,
      );

      final leftWallStart = p(0.0, 0.44, tx, ty);
      path.lineTo(leftWallStart.dx, leftWallStart.dy);

      final leftShoulder = p(0.015, 0.34, tx, ty);
      final leftShoulderCtrl = p(0.0, 0.38, tx, ty);
      path.quadraticBezierTo(
        leftShoulderCtrl.dx,
        leftShoulderCtrl.dy,
        leftShoulder.dx,
        leftShoulder.dy,
      );

      final leftRoofCtrl1 = p(0.08, 0.25, tx, ty);
      final leftRoofCtrl2 = p(0.27, 0.08, tx, ty);
      path.cubicTo(
        leftRoofCtrl1.dx,
        leftRoofCtrl1.dy,
        leftRoofCtrl2.dx,
        leftRoofCtrl2.dy,
        start.dx,
        start.dy,
      );
      path.close();
      return path;
    }

    if (filled) {
      final strokePaint = Paint()
        ..color = const Color(0xFF0E1014)
        ..isAntiAlias = true
        ..style = PaintingStyle.stroke
        ..strokeWidth = iconW * 0.055
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      final backPath = buildHousePath(dx, dy);
      canvas.drawPath(
        backPath,
        Paint()
          ..color = const Color(0xFFC3B734)
          ..isAntiAlias = true
          ..style = PaintingStyle.fill,
      );
      canvas.drawPath(backPath, strokePaint);

      final frontPath = buildHousePath(0, 0);
      canvas.drawPath(
        frontPath,
        Paint()
          ..color = color
          ..isAntiAlias = true
          ..style = PaintingStyle.fill,
      );
      canvas.drawPath(frontPath, strokePaint);
    } else {
      final outlinePath = buildHousePath(0, 0);
      canvas.drawPath(
        outlinePath,
        Paint()
          ..color = color
          ..isAntiAlias = true
          ..style = PaintingStyle.stroke
          ..strokeWidth = iconW * 0.095
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _LiquidGlassHomePainter oldDelegate) {
    return oldDelegate.filled != filled || oldDelegate.color != color;
  }
}

class LiquidGlassPressScale extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  final double pressedScale;

  const LiquidGlassPressScale({
    super.key,
    required this.child,
    required this.onTap,
    this.pressedScale = 0.86,
  });

  @override
  State<LiquidGlassPressScale> createState() => _LiquidGlassPressScaleState();
}

class _LiquidGlassPressScaleState extends State<LiquidGlassPressScale> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? widget.pressedScale : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

class LiquidGlassTabPopBounce extends StatefulWidget {
  final bool active;
  final Widget child;

  const LiquidGlassTabPopBounce({
    super.key,
    required this.active,
    required this.child,
  });

  @override
  State<LiquidGlassTabPopBounce> createState() =>
      _LiquidGlassTabPopBounceState();
}

class _LiquidGlassTabPopBounceState extends State<LiquidGlassTabPopBounce>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
    );
    _scale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(
          begin: 0.86,
          end: 1.18,
        ).chain(CurveTween(curve: Curves.easeOut)),
        weight: 45,
      ),
      TweenSequenceItem(
        tween: Tween(
          begin: 1.18,
          end: 1.0,
        ).chain(CurveTween(curve: Curves.easeOutCubic)),
        weight: 55,
      ),
    ]).animate(_controller);
  }

  @override
  void didUpdateWidget(covariant LiquidGlassTabPopBounce oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.active && widget.active) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Transform.scale(
          scale: _controller.isAnimating ? _scale.value : 1.0,
          child: child,
        );
      },
      child: widget.child,
    );
  }
}
