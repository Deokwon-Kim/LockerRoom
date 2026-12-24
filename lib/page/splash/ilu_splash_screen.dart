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

    final linePaint = Paint()
      ..color = _IluSplashColors.coral
      ..strokeWidth = 5.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final stitchPaint = Paint()
      ..color = _IluSplashColors.coral
      ..strokeWidth = 3.6
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path();
    if (isTopRight) {
      path.moveTo(35, -10);
      path.quadraticBezierTo(55, 110, 190, 145);
      canvas.drawPath(path, linePaint);
      canvas.drawLine(const Offset(48, 22), const Offset(64, 14), stitchPaint);
      canvas.drawLine(const Offset(65, 60), const Offset(81, 50), stitchPaint);
      canvas.drawLine(const Offset(94, 95), const Offset(108, 83), stitchPaint);
      canvas.drawLine(
        const Offset(133, 124),
        const Offset(144, 109),
        stitchPaint,
      );
    } else {
      path.moveTo(-10, 35);
      path.quadraticBezierTo(110, 55, 145, 190);
      canvas.drawPath(path, linePaint);
      canvas.drawLine(const Offset(22, 48), const Offset(14, 64), stitchPaint);
      canvas.drawLine(const Offset(60, 65), const Offset(50, 81), stitchPaint);
      canvas.drawLine(const Offset(95, 94), const Offset(83, 108), stitchPaint);
      canvas.drawLine(
        const Offset(124, 133),
        const Offset(109, 144),
        stitchPaint,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CornerSeamPainter oldDelegate) =>
      oldDelegate.isTopRight != isTopRight;
}
