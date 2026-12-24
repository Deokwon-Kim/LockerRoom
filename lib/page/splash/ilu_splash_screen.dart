import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// A안 · 크림 시그니처 스플래시 컬러 토큰 (그라데이션 없음 · 솔리드 마감)
class _IluSplashColors {
  static const cream = Color(0xFFF5F1E8);
  static const ink = Color(0xFF16231C);
  static const coral = Color(0xFFC9473B);
  static const sub = Color(0xFF5C6B63);
}

/// 앱 진입부에서 `child`를 백그라운드에 미리 마운트한 채로
/// A안 크림 시그니처 애니메이션 스플래시를 재생한 뒤 페이드 아웃한다.
class IluSplashGate extends StatefulWidget {
  final Widget child;
  final Duration minDuration;

  /// 스플래시 페이드 아웃까지 완전히 끝난 시점에 `true`로 전환된다.
  static final ValueNotifier<bool> splashDone = ValueNotifier<bool>(false);

  /// 스플래시가 완전히 종료될 때까지 대기한다. (이미 종료됐으면 즉시 반환)
  static Future<void> waitUntilDone() {
    if (splashDone.value) return Future.value();
    final completer = Completer<void>();
    void listener() {
      if (splashDone.value) {
        splashDone.removeListener(listener);
        if (!completer.isCompleted) completer.complete();
      }
    }

    splashDone.addListener(listener);
    return completer.future;
  }

  const IluSplashGate({
    super.key,
    required this.child,
    this.minDuration = const Duration(milliseconds: 1450),
  });

  @override
  State<IluSplashGate> createState() => _IluSplashGateState();
}

class _IluSplashGateState extends State<IluSplashGate> {
  bool _fadingOut = false;
  bool _removed = false;
  Timer? _timer;
  Timer? _removeTimer;

  @override
  void initState() {
    super.initState();
    IluSplashGate.splashDone.value = false;
    _timer = Timer(widget.minDuration, () {
      if (!mounted) return;
      setState(() => _fadingOut = true);
      _removeTimer = Timer(const Duration(milliseconds: 340), () {
        if (!mounted) return;
        setState(() => _removed = true);
        IluSplashGate.splashDone.value = true;
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _removeTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (!_removed)
          Positioned.fill(
            child: IgnorePointer(
              ignoring: _fadingOut,
              child: AnimatedOpacity(
                opacity: _fadingOut ? 0.0 : 1.0,
                duration: const Duration(milliseconds: 320),
                curve: Curves.easeOut,
                child: const IluSplashView(),
              ),
            ),
          ),
      ],
    );
  }
}

/// A안 크림 시그니처 스플래시 뷰 (단독/로딩 공용)
class IluSplashView extends StatefulWidget {
  final bool animated;

  const IluSplashView({super.key, this.animated = true});

  @override
  State<IluSplashView> createState() => _IluSplashViewState();
}

class _IluSplashViewState extends State<IluSplashView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1350),
    );
    if (widget.animated) {
      _controller.forward();
    } else {
      _controller.value = 1.0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    if (disableAnim && _controller.value < 1.0) {
      _controller.value = 1.0;
    }

    final seamOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.42, curve: Curves.easeOut),
    );
    final seamScale = Tween<double>(begin: 0.96, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.42, curve: Curves.easeOutCubic),
      ),
    );
    final logoOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.08, 0.46, curve: Curves.easeOut),
    );
    final logoScale = Tween<double>(begin: 0.88, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.08, 0.46, curve: Curves.easeOutCubic),
      ),
    );
    final tagOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.24, 0.62, curve: Curves.easeOut),
    );
    final tagSlide = Tween<Offset>(
      begin: const Offset(0, 0.35),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.24, 0.62, curve: Curves.easeOutCubic),
      ),
    );
    final metaOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.36, 0.72, curve: Curves.easeOut),
    );
    final barProgress = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.14, 1.0, curve: Curves.easeInOutCubic),
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarBrightness: Brightness.light,
        statusBarIconBrightness: Brightness.dark,
        statusBarColor: Colors.transparent,
      ),
      child: Material(
        color: _IluSplashColors.cream,
        child: Stack(
          children: [
            // 우상단 코너 미니멀 야구 실밥
            Positioned(
              top: -18,
              right: -18,
              child: FadeTransition(
                opacity: seamOpacity,
                child: ScaleTransition(
                  scale: seamScale,
                  child: const SizedBox(
                    width: 170,
                    height: 170,
                    child: CustomPaint(
                      painter: _CornerSeamPainter(isTopRight: true),
                    ),
                  ),
                ),
              ),
            ),
            // 좌하단 코너 미니멀 야구 실밥
            Positioned(
              bottom: -18,
              left: -18,
              child: FadeTransition(
                opacity: seamOpacity,
                child: ScaleTransition(
                  scale: seamScale,
                  child: const SizedBox(
                    width: 170,
                    height: 170,
                    child: CustomPaint(
                      painter: _CornerSeamPainter(isTopRight: false),
                    ),
                  ),
                ),
              ),
            ),
            // 중앙 워드마크 & 태그라인
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FadeTransition(
                      opacity: logoOpacity,
                      child: ScaleTransition(
                        scale: logoScale,
                        child: const Text(
                          'ilu',
                          style: TextStyle(
                            color: _IluSplashColors.ink,
                            fontSize: 76,
                            fontWeight: FontWeight.w900,
                            fontStyle: FontStyle.italic,
                            letterSpacing: -4.5,
                            height: 0.95,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    FadeTransition(
                      opacity: tagOpacity,
                      child: SlideTransition(
                        position: tagSlide,
                        child: const Text(
                          '1루부터 시작하는 야구 일상',
                          style: TextStyle(
                            color: _IluSplashColors.sub,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // 하단 미니멀 로딩 바 & 브랜드 아이브로우
            Positioned(
              left: 0,
              right: 0,
              bottom: math.max(MediaQuery.of(context).padding.bottom, 20) + 28,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: Container(
                      width: 84,
                      height: 2.5,
                      color: _IluSplashColors.ink.withValues(alpha: 0.12),
                      alignment: Alignment.centerLeft,
                      child: AnimatedBuilder(
                        animation: barProgress,
                        builder: (_, _) {
                          return FractionallySizedBox(
                            widthFactor: barProgress.value.clamp(0.0, 1.0),
                            child: Container(
                              decoration: BoxDecoration(
                                color: _IluSplashColors.coral,
                                borderRadius: BorderRadius.circular(99),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  FadeTransition(
                    opacity: metaOpacity,
                    child: Text(
                      'BASEBALL ARCHIVE',
                      style: TextStyle(
                        color: _IluSplashColors.ink.withValues(alpha: 0.42),
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.8,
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
}

class _CornerSeamPainter extends CustomPainter {
  final bool isTopRight;

  const _CornerSeamPainter({required this.isTopRight});

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 180.0;
    final sy = size.height / 180.0;
    canvas.save();
    canvas.scale(sx, sy);

    final seamPath = Path();
    if (isTopRight) {
      seamPath.moveTo(35, -10);
      seamPath.quadraticBezierTo(55, 110, 190, 145);
    } else {
      seamPath.moveTo(-10, 35);
      seamPath.quadraticBezierTo(110, 55, 145, 190);
    }

    // 1) Recessed leather seam groove
    final groovePaint = Paint()
      ..color = _IluSplashColors.ink.withValues(alpha: 0.065)
      ..strokeWidth = 6.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(seamPath, groovePaint);

    // 2) Dashed seam guide
    final dashPaint = Paint()
      ..color = const Color(0xFFB83B30).withValues(alpha: 0.24)
      ..strokeWidth = 1.25
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final shadowPaint = Paint()
      ..color = _IluSplashColors.ink.withValues(alpha: 0.12)
      ..strokeWidth = 4.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final holePaint = Paint()
      ..color = const Color(0xFF8C2A21).withValues(alpha: 0.55)
      ..style = PaintingStyle.fill;
    final threadPaint = Paint()
      ..color = _IluSplashColors.coral
      ..strokeWidth = 3.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final highlightPaint = Paint()
      ..color = const Color(0xFFE56E61).withValues(alpha: 0.65)
      ..strokeWidth = 0.9
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const spacing = 14.5;
    const armLen = 11.4;
    const stitchAngle = 38 * math.pi / 180;
    final sinA = math.sin(stitchAngle);
    final cosA = math.cos(stitchAngle);

    for (final metric in seamPath.computeMetrics()) {
      final totalLen = metric.length;

      for (double d = 0; d < totalLen; d += 5.2) {
        final end = math.min(d + 2.6, totalLen);
        canvas.drawPath(metric.extractPath(d, end), dashPaint);
      }

      final shadows = <(Offset, Offset)>[];
      final holes = <Offset>[];
      final threads = <(Offset, Offset)>[];
      final highlights = <(Offset, Offset)>[];

      for (double s = 8.0; s < totalLen - 8.0; s += spacing) {
        final tangent = metric.getTangentForOffset(s);
        if (tangent == null) continue;
        final pos = tangent.position;
        final tan = tangent.vector;
        final norm = Offset(-tan.dy, tan.dx);
        final apex = Offset(pos.dx + tan.dx * 1.8, pos.dy + tan.dy * 1.8);

        for (final side in const [-1.0, 1.0]) {
          final vx = -tan.dx * sinA + side * norm.dx * cosA;
          final vy = -tan.dy * sinA + side * norm.dy * cosA;
          final start = Offset(apex.dx + vx * 1.2, apex.dy + vy * 1.2);
          final end = Offset(apex.dx + vx * armLen, apex.dy + vy * armLen);

          shadows.add((
            Offset(start.dx + 0.5, start.dy + 0.9),
            Offset(end.dx + 0.5, end.dy + 0.9),
          ));
          holes.add(end);
          threads.add((start, end));
          highlights.add((
            Offset(start.dx + vx * 1.5, start.dy + vy * 1.5),
            Offset(end.dx - vx * 1.8, end.dy - vy * 1.8),
          ));
        }
      }

      for (final seg in shadows) {
        canvas.drawLine(seg.$1, seg.$2, shadowPaint);
      }
      for (final pt in holes) {
        canvas.drawCircle(pt, 1.65, holePaint);
      }
      for (final seg in threads) {
        canvas.drawLine(seg.$1, seg.$2, threadPaint);
      }
      for (final seg in highlights) {
        canvas.drawLine(seg.$1, seg.$2, highlightPaint);
      }
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CornerSeamPainter oldDelegate) =>
      oldDelegate.isTopRight != isTopRight;
}
