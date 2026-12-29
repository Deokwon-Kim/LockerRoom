import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:lockerroom/services/analytics_screen_service.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class OnboardingPage extends StatefulWidget {
  static const String prefKey = 'has_seen_onboarding_v1';

  final VoidCallback onComplete;

  const OnboardingPage({super.key, required this.onComplete});

  static Future<bool> hasSeen() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(prefKey) ?? false;
  }

  static Future<void> markSeen() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(prefKey, true);
  }

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingSlideData {
  final String tag;
  final String title;
  final String description;
  final String imageAsset;

  const _OnboardingSlideData({
    required this.tag,
    required this.title,
    required this.description,
    required this.imageAsset,
  });
}

class _OnboardingPageState extends State<OnboardingPage> {
  static const List<_OnboardingSlideData> _slides = [
    _OnboardingSlideData(
      tag: 'WELCOME',
      title: '야구팬들의 놀이터,\nilu에 오신 걸 환영해요',
      description: '티켓 스캔부터 이닝필름, 라운지, 모의고사까지\n오늘도 가볍게 들러 함께 즐겨요',
      imageAsset: 'assets/onboarding/onboarding_0_home.jpg',
    ),
    _OnboardingSlideData(
      tag: '직관 기록',
      title: '오늘의 직관,\n예쁘게 소장하기',
      description: '승요 기록부터 시즌 리캡·좌석 시야까지\n나만의 다이어리에 한눈에 담아요',
      imageAsset: 'assets/onboarding/onboarding_1_record.jpg',
    ),
    _OnboardingSlideData(
      tag: 'inning film',
      title: '야구 감성 프레임으로\n나만의 네컷 완성',
      description: '사진 4장만 고르면 완성되는 네컷,\n보관하고 친구들에게 자랑해보세요',
      imageAsset: 'assets/onboarding/onboarding_2_fourcut.jpg',
    ),
    _OnboardingSlideData(
      tag: '라운지 · 모임',
      title: '같은 팀 팬들과\n함께 응원해요',
      description: '일상 피드와 오늘의 투표,\n같이 갈 직관 메이트까지 한곳에서',
      imageAsset: 'assets/onboarding/onboarding_3_lounge.jpg',
    ),
    _OnboardingSlideData(
      tag: '퀴즈 · 랭킹',
      title: '가볍게 풀고\n팬력 채우기',
      description: '매일 야구 퀴즈에 도전하고\n시즌 랭킹과 티어를 올려보세요',
      imageAsset: 'assets/onboarding/onboarding_4_quiz.jpg',
    ),
  ];

  final PageController _pageController = PageController();
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    AppScreenAnalytics.logScreen('온보딩', screenClass: 'OnboardingPage');
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    HapticFeedback.lightImpact();
    await OnboardingPage.markSeen();
    if (!mounted) return;
    widget.onComplete();
  }

  void _next() {
    HapticFeedback.selectionClick();
    if (_currentIndex < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeInOutCubic,
      );
    } else {
      _finish();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final team = context.watch<TeamProvider>().selectedTeam;
    final teamColor = team?.color ?? const Color(0xFF131230);
    final accent = (isDark && teamColor.computeLuminance() < 0.22)
        ? ACCENT_CORAL
        : teamColor;
    final bgColor = isDark ? const Color(0xFF0F141D) : const Color(0xFFF9FAFC);
    final cardColor = isDark ? const Color(0xFF181F2C) : WHITE;
    final borderColor = isDark
        ? WHITE.withValues(alpha: 0.09)
        : const Color(0xFF0F172A).withValues(alpha: 0.07);
    final textPrimary = isDark ? const Color(0xFFF8FAFC) : const Color(0xFF111827);
    final textSecondary = isDark
        ? const Color(0xFF94A3B8)
        : const Color(0xFF64748B);

    return PopScope(
      canPop: _currentIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _currentIndex > 0) {
          _pageController.previousPage(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
          );
        }
      },
      child: Scaffold(
        backgroundColor: bgColor,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // 상단 바 (브랜드 워드마크 + 건너뛰기)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 16, 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          'ilu',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            fontStyle: FontStyle.italic,
                            letterSpacing: -0.6,
                            color: accent,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '야구팬들의 놀이터',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.2,
                            color: textSecondary,
                          ),
                        ),
                      ],
                    ),
                    TextButton(
                      onPressed: _finish,
                      style: TextButton.styleFrom(
                        foregroundColor: textSecondary,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                      ),
                      child: const Text(
                        '건너뛰기',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // 슬라이드 영역
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: _slides.length,
                  onPageChanged: (idx) => setState(() => _currentIndex = idx),
                  itemBuilder: (context, index) {
                    final slide = _slides[index];
                    final isActive = index == _currentIndex;
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(24, 8, 24, 14),
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: accent,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              slide.tag,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: WHITE,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            slide.title,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 25,
                              height: 1.28,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.6,
                              color: textPrimary,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            slide.description,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13.5,
                              height: 1.5,
                              fontWeight: FontWeight.w500,
                              color: textSecondary,
                            ),
                          ),
                          const SizedBox(height: 18),
                          Expanded(
                            child: AnimatedSlide(
                              offset: isActive
                                  ? Offset.zero
                                  : const Offset(0, 0.04),
                              duration: const Duration(milliseconds: 320),
                              curve: Curves.easeOutCubic,
                              child: AnimatedOpacity(
                                opacity: isActive ? 1.0 : 0.72,
                                duration: const Duration(milliseconds: 260),
                                child: Center(
                                  child: _ScreenshotDeviceFrame(
                                    imageAsset: slide.imageAsset,
                                    borderColor: borderColor,
                                    isDark: isDark,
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

              // 하단 인디케이터 + 다음/시작하기 버튼
              Container(
                padding: EdgeInsets.fromLTRB(
                  24,
                  14,
                  24,
                  (MediaQuery.of(context).padding.bottom > 0
                          ? MediaQuery.of(context).padding.bottom
                          : 16) +
                      8,
                ),
                decoration: BoxDecoration(
                  color: cardColor,
                  border: Border(top: BorderSide(color: borderColor)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: List.generate(_slides.length, (i) {
                        final active = i == _currentIndex;
                        return GestureDetector(
                          onTap: () => _pageController.animateToPage(
                            i,
                            duration: const Duration(milliseconds: 420),
                            curve: Curves.easeInOutCubic,
                          ),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 240),
                            curve: Curves.easeOutCubic,
                            margin: const EdgeInsets.only(right: 6),
                            width: active ? 22 : 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: active
                                  ? accent
                                  : (isDark
                                        ? const Color(0xFF334155)
                                        : const Color(0xFFCBD5E1)),
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                        );
                      }),
                    ),
                    GestureDetector(
                      onTap: _next,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: accent,
                          borderRadius: BorderRadius.circular(999),
                          boxShadow: [
                            BoxShadow(
                              color: accent.withValues(alpha: 0.22),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Text(
                          _currentIndex == _slides.length - 1 ? '시작하기' : '다음',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: WHITE,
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
      ),
    );
  }
}

class _ScreenshotDeviceFrame extends StatelessWidget {
  final String imageAsset;
  final Color borderColor;
  final bool isDark;

  const _ScreenshotDeviceFrame({
    required this.imageAsset,
    required this.borderColor,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E2430) : WHITE,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: isDark
              ? const Color(0xFF334155)
              : const Color(0xFF0F172A).withValues(alpha: 0.10),
          width: 4,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(
              alpha: isDark ? 0.45 : 0.12,
            ),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: AspectRatio(
          aspectRatio: 9 / 19.5,
          child: Image.asset(
            imageAsset,
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
          ),
        ),
      ),
    );
  }
}
