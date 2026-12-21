import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lockerroom/const/color.dart';

/// 모바일 터치 기반 스파클 버스트 좋아요 버튼 (라운지 피드 · 상세페이지 공용)
class SparkleLikeButton extends StatefulWidget {
  final bool isLiked;
  final int count;
  final VoidCallback? onTap;
  final double iconSize;
  final double fontSize;
  final bool hideZeroCount;
  final double burstRadius;
  final Color? inactiveColor;

  const SparkleLikeButton({
    super.key,
    required this.isLiked,
    required this.count,
    this.onTap,
    this.iconSize = 19,
    this.fontSize = 13,
    this.hideZeroCount = false,
    this.burstRadius = 17.5,
    this.inactiveColor,
  });

  @override
  State<SparkleLikeButton> createState() => _SparkleLikeButtonState();
}

class _SparkleLikeButtonState extends State<SparkleLikeButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scaleAnim;
  bool _pressing = false;

  static const _roseDeep = Color(0xFFF43F5E);

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    _scaleAnim = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(
          begin: 0.76,
          end: 1.36,
        ).chain(CurveTween(curve: Curves.easeOut)),
        weight: 42,
      ),
      TweenSequenceItem(
        tween: Tween(
          begin: 1.36,
          end: 0.94,
        ).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 28,
      ),
      TweenSequenceItem(
        tween: Tween(
          begin: 0.94,
          end: 1.0,
        ).chain(CurveTween(curve: Curves.easeOut)),
        weight: 30,
      ),
    ]).animate(_controller);
  }

  @override
  void didUpdateWidget(covariant SparkleLikeButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isLiked && widget.isLiked) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTap() {
    if (widget.onTap == null) return;
    HapticFeedback.lightImpact();
    if (!widget.isLiked) {
      _controller.forward(from: 0);
    }
    widget.onTap!();
  }

  @override
  Widget build(BuildContext context) {
    final activeColor = widget.isLiked
        ? _roseDeep
        : (widget.inactiveColor ?? context.textSecondary);
    final showCount = !widget.hideZeroCount || widget.count > 0;
    final boxSize = widget.iconSize + 1;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap == null
          ? null
          : (_) => setState(() => _pressing = true),
      onTapUp: widget.onTap == null
          ? null
          : (_) => setState(() => _pressing = false),
      onTapCancel: widget.onTap == null
          ? null
          : () => setState(() => _pressing = false),
      onTap: _handleTap,
      child: AnimatedScale(
        scale: _pressing ? 0.88 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: boxSize,
                height: boxSize,
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) {
                    return CustomPaint(
                      painter: _SparkleBurstPainter(
                        progress: _controller.isAnimating
                            ? _controller.value
                            : 0.0,
                        maxRadius: widget.burstRadius,
                      ),
                      child: Transform.scale(
                        scale: _controller.isAnimating ? _scaleAnim.value : 1.0,
                        child: child,
                      ),
                    );
                  },
                  child: Icon(
                    widget.isLiked
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    size: widget.iconSize,
                    color: activeColor,
                  ),
                ),
              ),
              if (showCount) ...[
                const SizedBox(width: 4),
                ClipRect(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 240),
                    transitionBuilder: (child, anim) {
                      final offset = Tween<Offset>(
                        begin: const Offset(0, 0.45),
                        end: Offset.zero,
                      ).animate(anim);
                      return SlideTransition(
                        position: offset,
                        child: FadeTransition(opacity: anim, child: child),
                      );
                    },
                    child: Text(
                      '${widget.count}',
                      key: ValueKey<int>(widget.count),
                      style: TextStyle(
                        fontSize: widget.fontSize,
                        fontWeight: FontWeight.w700,
                        color: activeColor,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SparkleBurstPainter extends CustomPainter {
  final double progress;
  final double maxRadius;

  const _SparkleBurstPainter({
    required this.progress,
    this.maxRadius = 17.5,
  });

  static const _dotColors = [
    Color(0xFFF43F5E),
    Color(0xFFFB7185),
    Color(0xFFFDBA74),
    Color(0xFFFDA4AF),
    Color(0xFFF43F5E),
    Color(0xFFFDBA74),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0.0 || progress >= 1.0) return;
    final center = Offset(size.width / 2, size.height / 2);
    final eased = Curves.easeOutCubic.transform(progress);
    final radius = maxRadius * eased;
    final opacity = progress < 0.65
        ? 1.0
        : (1.0 - (progress - 0.65) / 0.35).clamp(0.0, 1.0);
    final dotRadius = (maxRadius * 0.145) * (1.0 - progress * 0.45);

    final paint = Paint()..style = PaintingStyle.fill;
    for (int i = 0; i < 6; i++) {
      final angle = (i * math.pi / 3) - (math.pi / 2);
      final pos = Offset(
        center.dx + math.cos(angle) * radius,
        center.dy + math.sin(angle) * radius,
      );
      paint.color = _dotColors[i].withValues(alpha: opacity);
      canvas.drawCircle(pos, dotRadius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SparkleBurstPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.maxRadius != maxRadius;
}
