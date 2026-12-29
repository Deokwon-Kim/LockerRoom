import 'dart:async';
import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:flutter/services.dart';
import 'package:lockerroom/bottom_tab_bar/intution_tab_bar.dart';
import 'package:lockerroom/bottom_tab_bar/quiz_tab_bar.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/const/firestore_constants.dart';
import 'package:lockerroom/model/schedule_model.dart';
import 'package:lockerroom/model/team_model.dart';
import 'package:lockerroom/page/home/daily_vote_talk_page.dart';
import 'package:lockerroom/page/intution_record/baseball_four_cut_studio_page.dart';
import 'package:lockerroom/page/intution_record/four_cut_archive_page.dart';
import 'package:lockerroom/page/intution_record/baseball_memo_book_list_page.dart';
import 'package:lockerroom/page/intution_record/ticket_book_page.dart';
import 'package:lockerroom/page/intution_record/ticker_camera_scan_page.dart';
import 'package:lockerroom/page/meetup/meetup_page.dart';
import 'package:lockerroom/page/quiz/quiz_ranking_page.dart';
import 'package:lockerroom/page/quiz/quiz_record_page.dart';
import 'package:lockerroom/page/quiz/team_mock_exam_page.dart';
import 'package:lockerroom/page/schedule/schedule.dart';
import 'package:lockerroom/page/splash/ilu_splash_screen.dart';
import 'package:lockerroom/provider/feed_provider.dart';
import 'package:lockerroom/provider/four_cut_archive_provider.dart';
import 'package:lockerroom/services/dev_analytics_service.dart';
import 'package:lockerroom/provider/notification_provider.dart';
import 'package:lockerroom/provider/quiz_ranking_provider.dart';
import 'package:lockerroom/provider/schdule_Provider.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:lockerroom/provider/ticket_scan_provider.dart';
import 'package:lockerroom/services/daily_routine_service.dart';
import 'package:lockerroom/services/feature_announcement_service.dart';
import 'package:lockerroom/services/rewarded_ad_service.dart';
import 'package:lockerroom/utils/quiz_season_utils.dart';
import 'package:lockerroom/utils/quiz_tier_utils.dart';
import 'package:lockerroom/widgets/daily_poll_card_widget.dart';
import 'package:lockerroom/widgets/feature_announcement_dialog.dart';
import 'package:lockerroom/widgets/ilu_apple_migration_redeem_dialog.dart';
import 'package:lockerroom/widgets/team_news_section.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// UI 고도화 버전 홈 화면 (기존 HomePage 코드 미수정 · 독립 페이지)
/// - 기존 홈 멀티-스톱 앱바 + 화이트 티켓 스텁 매치 카드
/// - 프로그레스 바 포함 1분 루틴 + 파스텔 벡터 아이콘 4열 스튜디오 허브
/// - 퀴즈 티어 게이지 & 승요율 도넛 게이지 2열 벤토
/// - 미니 포디움 Top 3 + 인라인 떡밥 투표 & 썸네일 라운지 + 직관 메이트 카드
class HomeAtAGlancePage extends StatefulWidget {
  final TeamModel teamModel;
  final void Function(int) onTabTab;
  final TeamModel selectedTeam;

  const HomeAtAGlancePage({
    super.key,
    required this.teamModel,
    required this.onTabTab,
    required this.selectedTeam,
  });

  static void resetFeatureDialogCheck() {
    _HomeAtAGlancePageState._hasCheckedFeatureDialog = false;
    IluAppleMigrationRedeemDialog.resetSessionGuard();
  }

  @override
  State<HomeAtAGlancePage> createState() => _HomeAtAGlancePageState();
}

class _HomeAtAGlancePageState extends State<HomeAtAGlancePage> {
  final _routineService = DailyRoutineService.instance;
  final PageController _quizSlideController = PageController();
  int _quizSlidePage = 0;
  Timer? _quizSlideTimer;
  String? _dismissedGameDayScanKey;

  // inning film 카드 자동 슬라이드 (야구 오브젝트 · 밈 · 시즌 · 기본 7종 혼합 / 빈 슬롯 전용)
  static const List<
    ({
      String badge,
      Color badgeColor,
      Color? bgColor,
      double angle,
      String? asset,
      FourCutFrameDesign design,
    })
  >
  _filmSlides = [
    (
      badge: 'BASEBALL',
      badgeColor: Color(0xFF2F7D57),
      bgColor: Color(0xFF173A2B),
      angle: -0.09,
      asset: null,
      design: FourCutFrameDesign.lineScore,
    ),
    (
      badge: 'MEME',
      badgeColor: Color(0xFFD97706),
      bgColor: Color(0xFF1F2433),
      angle: -0.12,
      asset: null,
      design: FourCutFrameDesign.seungyo,
    ),
    (
      badge: 'GROUND',
      badgeColor: Color(0xFF3F6B52),
      bgColor: Color(0xFF2B3F33),
      angle: -0.08,
      asset: null,
      design: FourCutFrameDesign.infieldDiamond,
    ),
    (
      badge: 'MEME',
      badgeColor: Color(0xFFBE185D),
      bgColor: Color(0xFF3A2431),
      angle: -0.11,
      asset: null,
      design: FourCutFrameDesign.yaalmot,
    ),
    (
      badge: 'SEASON',
      badgeColor: Color(0xFFC9473B),
      bgColor: Color(0xFF163029),
      angle: -0.12,
      asset: 'assets/notice_frames/01_christmas_tree.png',
      design: FourCutFrameDesign.christmas,
    ),
    (
      badge: 'WINTER',
      badgeColor: Color(0xFF475569),
      bgColor: Color(0xFF2E4052),
      angle: -0.09,
      asset: 'assets/notice_frames/09_winter_forest.png',
      design: FourCutFrameDesign.winterForestPhoto,
    ),
    (
      badge: 'CLASSIC',
      badgeColor: Color(0xFF334155),
      bgColor: null,
      angle: -0.11,
      asset: 'assets/notice_frames/16_basic_staggered_empty.png',
      design: FourCutFrameDesign.classic,
    ),
  ];
  int _filmSlideIndex = 0;
  Timer? _filmSlideTimer;
  bool _filmSlidesPrecached = false;

  // 홈 인라인 떡밥 투표 상태 (Firestore daily_polls 연동, 매일 자동 변경)
  late DailyPollTopic _pollTopic = DailyPollTopic.today();
  late String _pollQuestion = _pollTopic.question;
  late String _pollOptA = _pollTopic.optA;
  late String _pollOptB = _pollTopic.optB;
  int _pollCountA = 0;
  int _pollCountB = 0;
  int? _pollVotedIdx;
  bool _pollSubmitting = false;
  static bool _hasCheckedFeatureDialog = false;

  String get _pollPrefKey => 'ilu_daily_poll_vote_${_pollTopic.pollId}';

  DocumentReference<Map<String, dynamic>> get _pollDoc => FirebaseFirestore
      .instance
      .collection('daily_polls')
      .doc(_pollTopic.pollId);

  @override
  void initState() {
    super.initState();
    _routineService.ensureLoaded();
    _loadInlinePoll();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final scheduleProvider = context.read<ScheduleProvider>();
      if (!scheduleProvider.loaded) {
        scheduleProvider.load();
      }
      final feedProvider = context.read<FeedProvider>();
      if (feedProvider.posts.isEmpty) {
        feedProvider.listenRecentPosts();
      }
      final rankingProvider = context.read<QuizRankingProvider>();
      final currentSeasonId = QuizSeasonUtils.getCurrentSeasonId();
      FirestoreConstants.loadTestCollectionMode().then((_) async {
        if (!mounted) return;
        await rankingProvider.loadMyOverallFromLocal(currentSeasonId);
        if (!mounted) return;
        if (!rankingProvider.isLoading) {
          await rankingProvider.fetchRankings(true);
        }
      });
      _checkFeatureAnnouncement();
      _syncUserAppMetadata();
    });
    _quizSlideTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (_quizSlideController.hasClients) {
        final next = (_quizSlidePage + 1) % 3;
        _quizSlideController.animateToPage(
          next,
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeInOut,
        );
      }
    });
    _filmSlideTimer = Timer.periodic(const Duration(milliseconds: 3800), (_) {
      if (!mounted) return;
      setState(() {
        _filmSlideIndex = (_filmSlideIndex + 1) % _filmSlides.length;
      });
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_filmSlidesPrecached) {
      _filmSlidesPrecached = true;
      for (final slide in _filmSlides) {
        final asset = slide.asset;
        if (asset != null) {
          precacheImage(AssetImage(asset), context);
        }
      }
    }
  }

  @override
  void dispose() {
    _quizSlideTimer?.cancel();
    _filmSlideTimer?.cancel();
    _quizSlideController.dispose();
    super.dispose();
  }

  Future<void> _checkFeatureAnnouncement() async {
    if (_hasCheckedFeatureDialog) return;
    _hasCheckedFeatureDialog = true;

    final announcementFuture = FeatureAnnouncementService()
        .fetchActiveAnnouncement();

    // 스플래시가 완전히 끝난 뒤 홈 화면 진입 시점에 ATT 요청 및 공지 노출
    await IluSplashGate.waitUntilDone();
    if (!mounted) return;
    await Future.delayed(const Duration(milliseconds: 250));
    if (!mounted) return;

    // iOS ATT 권한 요청 (공지 유무와 관계없이 foreground 확정 시점에 호출)
    await RewardedAdService.instance.requestTrackingPermissionIfNeeded();
    if (!mounted) return;

    final announcement = await announcementFuture;
    if (!mounted) return;

    if (announcement != null) {
      await FeatureAnnouncementDialog.show(
        context,
        announcement: announcement,
        onNavigate: _handleFeatureCtaNavigation,
      );
      if (!mounted) return;
    }

    await IluAppleMigrationRedeemDialog.maybeShow(context);
  }

  void _openTicketScanner(String entryKey, String entryLabel) {
    DevAnalyticsService.instance.logUsage(
      category: 'ticket_scan_entry',
      key: entryKey,
      label: entryLabel,
    );
    _handleFeatureCtaNavigation('ticket_scan');
  }

  void _handleFeatureCtaNavigation(String target) {
    if (!mounted) return;
    final selectedTeam =
        context.read<TeamProvider>().selectedTeam ?? widget.teamModel;

    switch (target) {
      case 'ticket_scan':
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ChangeNotifierProvider(
              create: (ctx) => TicketScanProvider(
                scheduleProvider: ctx.read<ScheduleProvider>(),
              ),
              child: const TickerCameraScanPage(),
            ),
          ),
        );
        break;
      case 'four_cut':
      case 'inning_film':
        FourCutArchivePage.openEntry(context);
        break;
      case 'mock_exam':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const TeamMockExamPage()),
        );
        break;
      case 'mock_exam_korea':
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const TeamMockExamPage(initialTeamName: '대한민국'),
          ),
        );
        break;
      case 'mock_exam_ranking':
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const QuizRankingPage(initialTabIndex: 2),
          ),
        );
        break;
      case 'mock_exam_history':
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const QuizRecordPage(initialTabIndex: 1),
          ),
        );
        break;
      case 'quiz_ranking':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const QuizRankingPage()),
        );
        break;
      case 'quiz_record':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const QuizRecordPage()),
        );
        break;
      case 'four_cut_studio':
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const BaseballFourCutStudioPage(),
          ),
        );
        break;
      case 'ticket_book':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const TicketBookPage()),
        );
        break;
      case 'daily_vote':
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => DailyVoteTalkPage(
              pollId: _pollTopic.pollId,
              question: _pollQuestion,
              optA: _pollOptA,
              optB: _pollOptB,
              initialCountA: _pollCountA,
              initialCountB: _pollCountB,
              initialVotedIdx: _pollVotedIdx,
            ),
          ),
        );
        break;
      case 'lounge':
        widget.onTabTab(1);
        break;
      case 'feed_upload':
        widget.onTabTab(2);
        break;
      case 'mypage':
        widget.onTabTab(4);
        break;
      case 'diary':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const BaseballMemoBookListPage()),
        );
        break;
      case 'photobook':
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const TicketBookPage(initialIsPhotoBook: true),
          ),
        );
        break;
      case 'quiz':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const QuizTabBar()),
        );
        break;
      case 'intuition_record':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const IntutionTabBar()),
        );
        break;
      case 'meetup':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => MeetupPage()),
        );
        break;
      case 'schedule':
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => SchedulePage(teamModel: selectedTeam),
          ),
        );
        break;
      default:
        break;
    }
  }

  Future<void> _loadInlinePoll() async {
    final todayTopic = DailyPollTopic.today();
    if (todayTopic.pollId != _pollTopic.pollId) {
      _pollTopic = todayTopic;
      _pollQuestion = todayTopic.question;
      _pollOptA = todayTopic.optA;
      _pollOptB = todayTopic.optB;
      _pollCountA = 0;
      _pollCountB = 0;
      _pollVotedIdx = null;
    }
    final prefs = await SharedPreferences.getInstance();
    final savedVote = prefs.getInt(_pollPrefKey);
    try {
      final snap = await _pollDoc.get();
      if (snap.exists && snap.data() != null && mounted) {
        final d = snap.data()!;
        setState(() {
          _pollQuestion = d['question']?.toString() ?? _pollQuestion;
          _pollOptA = d['optA']?.toString() ?? _pollOptA;
          _pollOptB = d['optB']?.toString() ?? _pollOptB;
          _pollCountA = (d['countA'] as num?)?.toInt() ?? 0;
          _pollCountB = (d['countB'] as num?)?.toInt() ?? 0;
          _pollVotedIdx = savedVote;
        });
        return;
      }
    } catch (_) {}
    if (mounted) {
      setState(() => _pollVotedIdx = savedVote);
    }
  }

  Future<void> _voteInlinePoll(int idx) async {
    if (_pollSubmitting || _pollVotedIdx != null) return;
    setState(() {
      _pollSubmitting = true;
      _pollVotedIdx = idx;
      if (idx == 0) {
        _pollCountA++;
      } else {
        _pollCountB++;
      }
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_pollPrefKey, idx);
      await _pollDoc.set({
        'question': _pollQuestion,
        'optA': _pollOptA,
        'optB': _pollOptB,
        'countA': FieldValue.increment(idx == 0 ? 1 : 0),
        'countB': FieldValue.increment(idx == 1 ? 1 : 0),
      }, SetOptions(merge: true));
      await _routineService.markLoungeDone();
    } catch (_) {
    } finally {
      if (mounted) setState(() => _pollSubmitting = false);
    }
  }

  ScheduleModel? _findUpcomingGame(List<ScheduleModel> all, String teamSymple) {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final teamGames =
        all
            .where(
              (g) =>
                  g.homeTeam.contains(teamSymple) ||
                  g.awayTeam.contains(teamSymple),
            )
            .toList()
          ..sort((a, b) => a.dateTimeKst.compareTo(b.dateTimeKst));

    for (final g in teamGames) {
      if (!g.dateTimeKst.isBefore(todayStart)) {
        return g;
      }
    }
    return null;
  }

  ScheduleModel? _findLastPlayedGame(
    List<ScheduleModel> all,
    String teamSymple,
  ) {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final pastGames =
        all
            .where(
              (g) =>
                  (g.homeTeam.contains(teamSymple) ||
                      g.awayTeam.contains(teamSymple)) &&
                  g.dateTimeKst.isBefore(todayStart),
            )
            .toList()
          ..sort((a, b) => b.dateTimeKst.compareTo(a.dateTimeKst));
    return pastGames.isNotEmpty ? pastGames.first : null;
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<TeamProvider>(
      builder: (context, teamProvider, _) {
        final selectedTeam = teamProvider.selectedTeam ?? widget.selectedTeam;
        final teamColor = selectedTeam.color;
        final uid = FirebaseAuth.instance.currentUser?.uid ?? '';

        final statusBarHeight = MediaQuery.of(context).padding.top;
        const headerContentHeight = 64.0;
        final totalHeaderHeight = statusBarHeight + headerContentHeight;

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: const SystemUiOverlayStyle(
            statusBarBrightness: Brightness.dark,
            statusBarIconBrightness: Brightness.light,
            statusBarColor: Colors.transparent,
          ),
          child: Scaffold(
            backgroundColor: context.isDarkMode
                ? const Color(0xFF0D1526)
                : const Color(0xFFF4F6FA),
            body: Stack(
              children: [
                // 1. 응원팀 컬러 그라데이션 앱바 (home_page.dart 원본 스타일 그대로 복원)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: totalHeaderHeight,
                  child: ClipRect(
                    child: Builder(
                      builder: (context) {
                        final hsl = HSLColor.fromColor(selectedTeam.color);
                        final topHighlight = hsl
                            .withLightness(
                              (hsl.lightness + 0.14).clamp(0.18, 0.48),
                            )
                            .withSaturation(
                              (hsl.saturation + 0.08).clamp(0.15, 0.9),
                            )
                            .toColor();
                        final midTone =
                            Color.lerp(selectedTeam.color, BUTTON, 0.25) ??
                            selectedTeam.color;
                        final deepShadow =
                            Color.lerp(
                              selectedTeam.color,
                              const Color(0xFF0A0F1C),
                              0.68,
                            ) ??
                            const Color(0xFF0A0F1C);

                        return Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              stops: const [0.0, 0.48, 1.0],
                              colors: [topHighlight, midTone, deepShadow],
                            ),
                          ),
                          child: Stack(
                            children: [
                              // 우상단 메인 앰비언트 글로우
                              Positioned(
                                top: -55,
                                right: -30,
                                child: Container(
                                  width: 200,
                                  height: 200,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: RadialGradient(
                                      colors: [
                                        WHITE.withValues(alpha: 0.20),
                                        topHighlight.withValues(alpha: 0.08),
                                        WHITE.withValues(alpha: 0.0),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              // 좌하단 서브 컬러 글로우
                              Positioned(
                                bottom: -60,
                                left: -24,
                                child: Container(
                                  width: 170,
                                  height: 170,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: RadialGradient(
                                      colors: [
                                        topHighlight.withValues(alpha: 0.22),
                                        WHITE.withValues(alpha: 0.0),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              // 대각선 새틴 하이라이트 레이어
                              Positioned.fill(
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: const Alignment(-0.8, -1.0),
                                      end: const Alignment(0.9, 1.0),
                                      stops: const [0.0, 0.35, 0.52, 1.0],
                                      colors: [
                                        WHITE.withValues(alpha: 0.0),
                                        WHITE.withValues(alpha: 0.08),
                                        WHITE.withValues(alpha: 0.0),
                                        Colors.black.withValues(alpha: 0.14),
                                      ],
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
                ),

                // 2. 쿨 갤러리(#F4F6FA) 플랫 바디
                Positioned(
                  top: totalHeaderHeight,
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: ColoredBox(
                    color: context.isDarkMode
                        ? const Color(0xFF0D1526)
                        : const Color(0xFFF4F6FA),
                    child: RefreshIndicator(
                      onRefresh: () async {
                        final rankingProvider = context
                            .read<QuizRankingProvider>();
                        await _routineService.ensureLoaded();
                        await _loadInlinePoll();
                        await rankingProvider.fetchRankings();
                      },
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(0, 0, 0, 108),
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // ① C안 D-DAY 스플릿 일정 보드
                                _buildSlimScheduleStrip(
                                  selectedTeam,
                                  teamColor,
                                ),
                                // ①-1 경기 당일 티켓 스캔 컨텍스트 배너 (3안)
                                _buildGameDayTicketScanBanner(
                                  selectedTeam,
                                  teamColor,
                                ),
                                const SizedBox(height: 13),

                                // ② 하이브리드 벤토 (좌: inning film 톨 카드 / 우: QUIZ · RECORD 스택)
                                _buildHybridBento(uid, teamColor),
                                const SizedBox(height: 16),

                                // ③ 오픈 헤어라인 오늘의 투표
                                _buildOpenVoteSection(teamColor),
                                const SizedBox(height: 16),

                                // ④ 오픈 헤어라인 2열 포토 ilu LOUNGE
                                _buildPhotoLoungeSection(teamColor),
                                const SizedBox(height: 16),

                                // ⑤ 응원팀별 주요뉴스
                                Container(
                                  padding: const EdgeInsets.only(top: 14),
                                  decoration: BoxDecoration(
                                    border: Border(
                                      top: BorderSide(
                                        color: context.isDarkMode
                                            ? const Color(0xFF24324F)
                                            : const Color(0xFFE2E8F0),
                                      ),
                                    ),
                                  ),
                                  child: TeamNewsSection(
                                    selectedTeam: selectedTeam,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // 3. 상단 앱바 (기존 팀 아이콘 + 팀명 + MY TEAM 배지 + 구장명 · 달력 아이콘 제거 · 알림 벨 유지)
                Positioned(
                  top: statusBarHeight,
                  left: 16,
                  right: 12,
                  height: headerContentHeight,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: WHITE,
                          shape: BoxShape.circle,
                        ),
                        child: Image.asset(
                          selectedTeam.logoPath,
                          fit: BoxFit.contain,
                        ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    selectedTeam.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: WHITE,
                                      fontSize: 16.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.35,
                                      height: 1.15,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 7),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: WHITE.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: WHITE.withValues(alpha: 0.35),
                                      width: 0.8,
                                    ),
                                  ),
                                  child: const Text(
                                    'MY TEAM',
                                    style: TextStyle(
                                      color: WHITE,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.5,
                                      height: 1.1,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Row(
                              children: [
                                Icon(
                                  Icons.location_on_rounded,
                                  size: 11,
                                  color: WHITE.withValues(alpha: 0.78),
                                ),
                                const SizedBox(width: 2.5),
                                Expanded(
                                  child: Text(
                                    '${selectedTeam.stadium} · 오늘도 승리의 함성을!',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: WHITE.withValues(alpha: 0.78),
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: -0.1,
                                      height: 1.1,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      Consumer<NotificationProvider>(
                        builder: (context, ntp, _) {
                          return Stack(
                            clipBehavior: Clip.none,
                            children: [
                              IconButton(
                                tooltip: '알림',
                                onPressed: () =>
                                    Navigator.pushNamed(context, '알림센터'),
                                icon: const Icon(
                                  CupertinoIcons.bell,
                                  color: WHITE,
                                  size: 21,
                                ),
                              ),
                              if (ntp.unreadCount > 0)
                                const Positioned(
                                  top: 11,
                                  right: 11,
                                  child: SizedBox(
                                    width: 6,
                                    height: 6,
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        color: Color(0xFFC9473B),
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// ① 화이트 티켓 스텁 매치 카드

  String _stripEmoji(String raw) {
    final cleaned = raw.replaceAll(
      RegExp(
        r'[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}\u{FE0F}\u{200D}]',
        unicode: true,
      ),
      '',
    );
    return cleaned.replaceAll(RegExp(r'\s{2,}'), ' ').trim();
  }

  Widget _buildGameDayTicketScanBanner(
    TeamModel selectedTeam,
    Color teamColor,
  ) {
    final scheduleProvider = context.watch<ScheduleProvider>();
    final now = DateTime.now();
    final todayKey = '${now.year}-${now.month}-${now.day}_${selectedTeam.symplename}';
    if (_dismissedGameDayScanKey == todayKey) {
      return const SizedBox.shrink();
    }

    final todayStart = DateTime(now.year, now.month, now.day);
    final hasTodayGame = scheduleProvider.allSchedules.any((g) {
      final matchesTeam =
          g.homeTeam.contains(selectedTeam.symplename) ||
          g.awayTeam.contains(selectedTeam.symplename);
      if (!matchesTeam) return false;
      final st = g.status.trim().toUpperCase();
      if (st == 'PPD' || st == '취소') return false;
      final dt = g.dateTimeKst;
      return DateTime(dt.year, dt.month, dt.day) == todayStart;
    });

    if (!hasTodayGame) return const SizedBox.shrink();

    final isDarkBg = teamColor.computeLuminance() < 0.45;
    final fgColor = isDarkBg ? Colors.white : const Color(0xFF0F172A);
    final subColor = isDarkBg
        ? Colors.white.withValues(alpha: 0.85)
        : const Color(0xFF334155);
    final btnBg = isDarkBg ? Colors.white : const Color(0xFF0F172A);
    final btnFg = isDarkBg ? teamColor : Colors.white;

    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Material(
        color: teamColor,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _openTicketScanner('home_gameday_banner', '홈 경기일 배너'),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: fgColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: fgColor.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Icon(
                    Icons.document_scanner_rounded,
                    size: 18,
                    color: fgColor,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '오늘 직관 다녀오셨나요?',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: fgColor,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        '티켓 한 번 찍고 3초 만에 승요 기록하기',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: subColor,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: btnBg,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '스캔하기',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: btnFg,
                    ),
                  ),
                ),
                const SizedBox(width: 2),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => _dismissedGameDayScanKey = todayKey),
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: Icon(
                      Icons.close_rounded,
                      size: 15,
                      color: subColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSlimScheduleStrip(TeamModel selectedTeam, Color teamColor) {
    final isDark = context.isDarkMode;
    final cardBg = isDark ? const Color(0xFF162138) : Colors.white;
    final ruleColor = isDark
        ? const Color(0xFF24324F)
        : const Color(0xFFE2E8F0);
    final fg = isDark ? Colors.white : const Color(0xFF0D1526);
    final muted = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final coral = isDark ? const Color(0xFFE05A4E) : const Color(0xFFC9473B);

    final teamProvider = context.read<TeamProvider>();
    final scheduleProvider = context.watch<ScheduleProvider>();
    final upcoming = _findUpcomingGame(
      scheduleProvider.allSchedules,
      selectedTeam.symplename,
    );
    final displayGame =
        upcoming ??
        _findLastPlayedGame(
          scheduleProvider.allSchedules,
          selectedTeam.symplename,
        );

    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final rawStatus = displayGame?.status.trim().toUpperCase() ?? '';
    final isLive = rawStatus == 'LIVE' || rawStatus == '진행중';
    final isFinal = rawStatus == 'FINAL' || rawStatus == '종료';
    final isCanceled = rawStatus == 'PPD' || rawStatus == '취소';

    String kicker;
    String bigText;
    String metaText;
    bool hasScore = false;

    if (displayGame == null) {
      kicker = '${now.year}';
      bigText = '비시즌';
      metaText = '${now.year} 스토브리그 진행 중';
    } else {
      final dt = displayGame.dateTimeKst;
      final hh = dt.hour.toString().padLeft(2, '0');
      final mm = dt.minute.toString().padLeft(2, '0');
      final dateStr = '${dt.month}.${dt.day}';
      final wk =
          (displayGame.weekday != null && displayGame.weekday!.isNotEmpty)
          ? '(${displayGame.weekday})'
          : '';
      final stadium = displayGame.stadium.trim();

      if (isLive) {
        final inn =
            (displayGame.inning != null &&
                displayGame.inning!.trim().isNotEmpty)
            ? displayGame.inning!.trim()
            : '진행중';
        kicker = inn;
        bigText = 'LIVE';
        metaText = stadium.isNotEmpty ? '$stadium · 진행중' : '실시간 경기 진행중';
        hasScore = true;
      } else if (isFinal) {
        kicker = 'FINAL';
        final isHome = displayGame.homeTeam.contains(selectedTeam.symplename);
        final myScore = isHome ? displayGame.homeScore : displayGame.awayScore;
        final oppScore = isHome ? displayGame.awayScore : displayGame.homeScore;
        bigText = myScore > oppScore
            ? '승리'
            : (myScore < oppScore ? '패배' : '무승부');
        metaText = stadium.isNotEmpty
            ? '$dateStr$wk · $stadium'
            : '$dateStr$wk';
        hasScore = true;
      } else if (isCanceled) {
        kicker = '취소';
        bigText = 'PPD';
        metaText = stadium.isNotEmpty
            ? '$dateStr$wk · $stadium'
            : '$dateStr$wk';
      } else {
        final gameStart = DateTime(dt.year, dt.month, dt.day);
        final dDay = gameStart.difference(todayStart).inDays;
        kicker = dt.year > now.year ? '${dt.year} 예정' : '다음 경기';
        bigText = dDay == 0 ? 'TODAY' : 'D-$dDay';
        metaText = stadium.isNotEmpty
            ? '$dateStr$wk $hh:$mm · $stadium'
            : '$dateStr$wk $hh:$mm';
      }
    }

    Widget teamLogo(String teamName, String? fallbackPath) {
      final matched = teamProvider.findTeamByName(teamName);
      final assetPath = matched?.logoPath ?? fallbackPath;
      return Container(
        width: 24,
        height: 24,
        padding: const EdgeInsets.all(2.5),
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: ruleColor),
        ),
        child: assetPath != null && assetPath.isNotEmpty
            ? Image.asset(
                assetPath,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => Icon(
                  Icons.sports_baseball_outlined,
                  size: 13,
                  color: muted,
                ),
              )
            : Icon(Icons.sports_baseball_outlined, size: 13, color: muted),
      );
    }

    final badgeLabel = displayGame == null
        ? 'OFF-SEASON'
        : isLive
        ? 'LIVE · $kicker'
        : isFinal
        ? '경기 종료 · $bigText'
        : isCanceled
        ? '경기 취소'
        : '$kicker · $bigText';
    final badgeBg = displayGame == null
        ? (isDark
              ? const Color(0xFFE05A4E).withValues(alpha: 0.16)
              : const Color(0xFFFDF2F1))
        : isLive
        ? coral
        : isFinal || isCanceled
        ? (isDark
              ? const Color(0xFF94A3B8).withValues(alpha: 0.16)
              : const Color(0xFF64748B).withValues(alpha: 0.12))
        : teamColor;
    final badgeFg = displayGame == null
        ? coral
        : isFinal || isCanceled
        ? muted
        : Colors.white;

    return InkWell(
      borderRadius: BorderRadius.circular(15),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => SchedulePage(teamModel: selectedTeam),
        ),
      ),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: ruleColor),
        ),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 좌측 3px 솔리드 응원팀 컬러 레일 (A안 · 주요뉴스 대표 카드와 통일)
              Container(width: 3, color: isLive ? coral : teamColor),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 12,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 상단: 상태 배지 + 일시/구장 메타
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2.5,
                            ),
                            decoration: BoxDecoration(
                              color: badgeBg,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (isLive) ...[
                                  Container(
                                    width: 4,
                                    height: 4,
                                    decoration: const BoxDecoration(
                                      color: Colors.white,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                ],
                                Text(
                                  badgeLabel,
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.2,
                                    color: badgeFg,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              metaText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: muted,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      // 하단: 로고 VS 로고 + 전체 일정 →
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          if (displayGame == null)
                            Expanded(
                              child: Text(
                                '다가오는 경기 일정이 없어요',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -0.25,
                                  color: fg,
                                ),
                              ),
                            )
                          else
                            Flexible(
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  teamLogo(
                                    displayGame.awayTeam,
                                    displayGame.awayLogoPath,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    displayGame.awayTeam,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: -0.3,
                                      color: fg,
                                    ),
                                  ),
                                  const SizedBox(width: 7),
                                  Text(
                                    hasScore
                                        ? '${displayGame.awayScore} : ${displayGame.homeScore}'
                                        : 'VS',
                                    style: TextStyle(
                                      fontSize: hasScore ? 15 : 11,
                                      fontWeight: hasScore
                                          ? FontWeight.w900
                                          : FontWeight.w800,
                                      color: hasScore ? fg : muted,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 7),
                                  Text(
                                    displayGame.homeTeam,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: -0.3,
                                      color: fg,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  teamLogo(
                                    displayGame.homeTeam,
                                    displayGame.homeLogoPath,
                                  ),
                                ],
                              ),
                            ),
                          const SizedBox(width: 8),
                          Text(
                            '전체 일정 →',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: muted,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHybridBento(String uid, Color teamColor) {
    final isDark = context.isDarkMode;
    final cardBg = isDark ? const Color(0xFF162138) : Colors.white;
    final ruleColor = isDark
        ? const Color(0xFF24324F)
        : const Color(0xFFE2E8F0);
    final fg = isDark ? Colors.white : const Color(0xFF0D1526);
    final muted = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final fourCutCount = context.watch<FourCutArchiveProvider>().count;
    final currentFilmSlide = _filmSlides[_filmSlideIndex];

    return Column(
      children: [
        SizedBox(
          height: 204,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 좌: inning film 톨 카드 (응원팀 솔리드 컬러 · 1:1 대칭)
              Expanded(
                flex: 1,
                child: GestureDetector(
                  onTap: () => FourCutArchivePage.openEntry(
                    context,
                    initialDesign: currentFilmSlide.design,
                  ),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 580),
                    curve: Curves.easeOutCubic,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: currentFilmSlide.bgColor ?? teamColor,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Stack(
                      children: [
                        Positioned(
                          right: -10,
                          bottom: -14,
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 580),
                            switchInCurve: Curves.easeOutCubic,
                            switchOutCurve: Curves.easeInCubic,
                            transitionBuilder: (child, anim) {
                              final slideAnim = Tween<Offset>(
                                begin: const Offset(0.08, 0.10),
                                end: Offset.zero,
                              ).animate(anim);
                              return FadeTransition(
                                opacity: anim,
                                child: SlideTransition(
                                  position: slideAnim,
                                  child: child,
                                ),
                              );
                            },
                            child: Transform.rotate(
                              key: ValueKey<String>(
                                currentFilmSlide.asset ??
                                    'embedded_${currentFilmSlide.design.name}',
                              ),
                              angle: currentFilmSlide.angle,
                              child: currentFilmSlide.asset != null
                                  ? Image.asset(
                                      currentFilmSlide.asset!,
                                      height: 150,
                                    )
                                  : SizedBox(
                                      width: 102,
                                      height: 150,
                                      child: BaseballFourCutStudioPage(
                                        key: ValueKey<String>(
                                          'home_film_${currentFilmSlide.design.name}',
                                        ),
                                        initialTeam: widget.selectedTeam,
                                        initialLayout: FourCutLayout.grid,
                                        initialDesign: currentFilmSlide.design,
                                        initialTheme: FourCutTheme.white,
                                        isEmbeddedPreview: true,
                                      ),
                                    ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(14, 15, 14, 14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 350),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: currentFilmSlide.badgeColor,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: AnimatedSwitcher(
                                      duration: const Duration(
                                        milliseconds: 300,
                                      ),
                                      child: Text(
                                        currentFilmSlide.badge,
                                        key: ValueKey<String>(
                                          currentFilmSlide.badge,
                                        ),
                                        style: const TextStyle(
                                          fontSize: 8.5,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 0.7,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  const Text(
                                    'inning film',
                                    style: TextStyle(
                                      fontSize: 21,
                                      fontWeight: FontWeight.w900,
                                      fontStyle: FontStyle.italic,
                                      letterSpacing: -0.7,
                                      height: 1.02,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    '오늘의 야구 네컷',
                                    style: TextStyle(
                                      fontSize: 11,
                                      height: 1.35,
                                      color: Colors.white.withValues(
                                        alpha: 0.76,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () =>
                                        FourCutArchivePage.openEntry(context),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 2,
                                      ),
                                      child: Text(
                                        fourCutCount > 0
                                            ? '보관함 $fourCutCount장 ›'
                                            : '보관함 ›',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          color: Colors.white.withValues(
                                            alpha: 0.94,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const Text(
                                '스튜디오 열기 →',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // 우: QUIZ 톨 카드 (라이트 아이보리 + 실제 MVP 트로피 오른쪽 기울임 · 1:1 대칭)
              Expanded(
                flex: 1,
                child: Consumer<QuizRankingProvider>(
                  builder: (context, rankingProvider, _) {
                    final me = rankingProvider.overallRankings
                        .where((u) => u.userId == uid)
                        .firstOrNull;
                    final top3 = rankingProvider.overallRankings
                        .take(3)
                        .toList();
                    final score =
                        me?.score ?? rankingProvider.getOverallScore(uid);
                    final progress = QuizTierUtils.getTierProgress(score);
                    final tierLabel = progress.currentTier.toUpperCase();
                    final ratio = progress.progress.clamp(0.0, 1.0);
                    final rankLabel = me != null ? '${me.rank}위' : '도전 중';
                    final nextHint = progress.nextTier.isNotEmpty
                        ? '${progress.nextTier}까지 ${progress.remainingScore}P'
                        : '최고 티어 달성';
                    final quizBg = isDark
                        ? const Color(0xFF1B2336)
                        : const Color(0xFFFFFDF8);
                    final quizBorder = isDark
                        ? const Color(0xFFE9C46A).withValues(alpha: 0.35)
                        : const Color(0xFFEAD59E);
                    final goldColor = isDark
                        ? const Color(0xFFE9C46A)
                        : const Color(0xFFD9A441);
                    final goldSoft = isDark
                        ? const Color(0xFFE9C46A).withValues(alpha: 0.18)
                        : const Color(0xFFFBF1D6);
                    final goldText = isDark
                        ? const Color(0xFFF4D58D)
                        : const Color(0xFF9A6B13);
                    final coral = isDark
                        ? const Color(0xFFE05A4E)
                        : const Color(0xFFC9473B);
                    final coralSoft = isDark
                        ? const Color(0xFFE05A4E).withValues(alpha: 0.16)
                        : const Color(0xFFFDF2F1);
                    final rankBg = isDark
                        ? Colors.white.withValues(alpha: 0.08)
                        : const Color(0xFFECEEF4);
                    final trackColor = isDark
                        ? const Color(0xFF24324F)
                        : const Color(0xFFE5E9F2);

                    return GestureDetector(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => _quizSlidePage == 2
                              ? const TeamMockExamPage()
                              : const QuizTabBar(),
                        ),
                      ),
                      child: Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: quizBg,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: quizBorder),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Stack(
                          children: [
                            if (_quizSlidePage == 0) ...[
                              Positioned(
                                top: 46,
                                right: 16,
                                child: Text(
                                  '✦',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: goldColor,
                                  ),
                                ),
                              ),
                              Positioned(
                                bottom: 118,
                                right: 48,
                                child: Text(
                                  '✦',
                                  style: TextStyle(
                                    fontSize: 9,
                                    color: goldColor,
                                  ),
                                ),
                              ),
                              Positioned(
                                right: -10,
                                bottom: 18,
                                child: IgnorePointer(
                                  child: Transform.rotate(
                                    angle: 10 * 3.14159265 / 180,
                                    child: Image.asset(
                                      'assets/images/quiz/quiz_trophy_mvp.png',
                                      width: 102,
                                      fit: BoxFit.contain,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                            Column(
                              children: [
                                Expanded(
                                  child: PageView(
                                    controller: _quizSlideController,
                                    onPageChanged: (idx) {
                                      if (mounted) {
                                        setState(() => _quizSlidePage = idx);
                                      }
                                    },
                                    children: [
                                      // 슬라이드 1: 내 점수 · 티어 · 실제 MVP 트로피
                                      Padding(
                                        padding: const EdgeInsets.fromLTRB(
                                          14,
                                          14,
                                          14,
                                          4,
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
                                              children: [
                                                Text(
                                                  'QUIZ',
                                                  style: TextStyle(
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w800,
                                                    letterSpacing: 1.0,
                                                    color: muted,
                                                  ),
                                                ),
                                                Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Container(
                                                      padding:
                                                          const EdgeInsets.symmetric(
                                                            horizontal: 6,
                                                            vertical: 2,
                                                          ),
                                                      decoration: BoxDecoration(
                                                        color: rankBg,
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              5,
                                                            ),
                                                      ),
                                                      child: Text(
                                                        rankLabel,
                                                        style: TextStyle(
                                                          fontSize: 9,
                                                          fontWeight:
                                                              FontWeight.w800,
                                                          color: fg,
                                                        ),
                                                      ),
                                                    ),
                                                    const SizedBox(width: 4),
                                                    Container(
                                                      padding:
                                                          const EdgeInsets.symmetric(
                                                            horizontal: 6,
                                                            vertical: 2,
                                                          ),
                                                      decoration: BoxDecoration(
                                                        color: goldSoft,
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              5,
                                                            ),
                                                        border: Border.all(
                                                          color: quizBorder,
                                                          width: 0.8,
                                                        ),
                                                      ),
                                                      child: Text(
                                                        tierLabel,
                                                        style: TextStyle(
                                                          fontSize: 9,
                                                          fontWeight:
                                                              FontWeight.w800,
                                                          letterSpacing: 0.3,
                                                          color: goldText,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                            Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text.rich(
                                                  TextSpan(
                                                    children: [
                                                      TextSpan(
                                                        text: _formatComma(
                                                          score,
                                                        ),
                                                        style: TextStyle(
                                                          fontSize: 25,
                                                          fontWeight:
                                                              FontWeight.w900,
                                                          letterSpacing: -0.8,
                                                          height: 1.05,
                                                          color: fg,
                                                          fontFeatures: const [
                                                            FontFeature.tabularFigures(),
                                                          ],
                                                        ),
                                                      ),
                                                      TextSpan(
                                                        text: ' P',
                                                        style: TextStyle(
                                                          fontSize: 12,
                                                          fontWeight:
                                                              FontWeight.w800,
                                                          color: muted,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                const SizedBox(height: 9),
                                                ClipRRect(
                                                  borderRadius:
                                                      BorderRadius.circular(99),
                                                  child: Container(
                                                    height: 5,
                                                    width: 90,
                                                    color: trackColor,
                                                    alignment:
                                                        Alignment.centerLeft,
                                                    child: TweenAnimationBuilder<double>(
                                                      tween: Tween<double>(
                                                        begin: 0.0,
                                                        end: ratio == 0
                                                            ? 0.06
                                                            : ratio,
                                                      ),
                                                      duration: const Duration(
                                                        milliseconds: 750,
                                                      ),
                                                      curve:
                                                          Curves.easeOutCubic,
                                                      builder: (_, v, _) {
                                                        return FractionallySizedBox(
                                                          widthFactor: v,
                                                          child: Container(
                                                            decoration:
                                                                BoxDecoration(
                                                                  color:
                                                                      goldColor,
                                                                  borderRadius:
                                                                      BorderRadius.circular(
                                                                        99,
                                                                      ),
                                                                ),
                                                          ),
                                                        );
                                                      },
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(height: 7),
                                                Text(
                                                  nextHint,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 10.5,
                                                    fontWeight: FontWeight.w700,
                                                    color: muted,
                                                  ),
                                                ),
                                                Text(
                                                  '이번 시즌도 빛나요',
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w600,
                                                    color: muted.withValues(
                                                      alpha: 0.85,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            Text(
                                              '퀴즈 도전 →',
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w800,
                                                color: fg,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      // 슬라이드 2: 실시간 TOP 3 랭킹
                                      Padding(
                                        padding: const EdgeInsets.fromLTRB(
                                          12,
                                          9,
                                          12,
                                          2,
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
                                              children: [
                                                Text(
                                                  'RANKING',
                                                  style: TextStyle(
                                                    fontSize: 9,
                                                    fontWeight: FontWeight.w800,
                                                    letterSpacing: 1.1,
                                                    color: muted,
                                                  ),
                                                ),
                                                Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 5,
                                                        vertical: 1.5,
                                                      ),
                                                  decoration: BoxDecoration(
                                                    color: coralSoft,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          4,
                                                        ),
                                                  ),
                                                  child: Text(
                                                    'TOP 3',
                                                    style: TextStyle(
                                                      fontSize: 8.5,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      color: coral,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 3),
                                            if (top3.isEmpty)
                                              Expanded(
                                                child: Center(
                                                  child: Text(
                                                    '랭킹 불러오는 중...',
                                                    style: TextStyle(
                                                      fontSize: 9.5,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: muted,
                                                    ),
                                                  ),
                                                ),
                                              )
                                            else
                                              Expanded(
                                                child: Column(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment
                                                          .spaceEvenly,
                                                  children: List.generate(top3.length, (
                                                    i,
                                                  ) {
                                                    final u = top3[i];
                                                    final badgeBg = i == 0
                                                        ? fg
                                                        : rankBg;
                                                    final badgeFg = i == 0
                                                        ? cardBg
                                                        : muted;
                                                    return Row(
                                                      children: [
                                                        Container(
                                                          width: 14,
                                                          height: 14,
                                                          alignment:
                                                              Alignment.center,
                                                          decoration: BoxDecoration(
                                                            color: badgeBg,
                                                            borderRadius:
                                                                BorderRadius.circular(
                                                                  3,
                                                                ),
                                                          ),
                                                          child: Text(
                                                            '${i + 1}',
                                                            style: TextStyle(
                                                              fontSize: 8.5,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w900,
                                                              color: badgeFg,
                                                              height: 1.0,
                                                            ),
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                          width: 5,
                                                        ),
                                                        Expanded(
                                                          child: Text(
                                                            u.name,
                                                            maxLines: 1,
                                                            overflow:
                                                                TextOverflow
                                                                    .ellipsis,
                                                            style: TextStyle(
                                                              fontSize: 10,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w800,
                                                              color: fg,
                                                            ),
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                          width: 4,
                                                        ),
                                                        Text(
                                                          '${_formatComma(u.score)}P',
                                                          style: TextStyle(
                                                            fontSize: 9.5,
                                                            fontWeight:
                                                                FontWeight.w900,
                                                            color: i == 0
                                                                ? goldText
                                                                : muted,
                                                            fontFeatures: const [
                                                              FontFeature.tabularFigures(),
                                                            ],
                                                          ),
                                                        ),
                                                      ],
                                                    );
                                                  }),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                      // 슬라이드 3: 이닝필름 감성 미니 모의고사 시험지 카드
                                      _buildMockExamMiniSlide(
                                        isDark: isDark,
                                        teamName: widget.teamModel.name,
                                        teamColor: widget.teamModel.color,
                                        muted: muted,
                                        fg: fg,
                                      ),
                                    ],
                                  ),
                                ),
                                // 하단 슬라이드 도트 (탭/스와이프 전환)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 5),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: List.generate(3, (i) {
                                      final isOn = _quizSlidePage == i;
                                      return GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTap: () {
                                          _quizSlideController.animateToPage(
                                            i,
                                            duration: const Duration(
                                              milliseconds: 260,
                                            ),
                                            curve: Curves.easeOutCubic,
                                          );
                                        },
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 2.5,
                                            vertical: 2,
                                          ),
                                          child: AnimatedContainer(
                                            duration: const Duration(
                                              milliseconds: 200,
                                            ),
                                            width: isOn ? 14 : 5,
                                            height: 2.5,
                                            decoration: BoxDecoration(
                                              color: isOn ? fg : trackColor,
                                              borderRadius:
                                                  BorderRadius.circular(2),
                                            ),
                                          ),
                                        ),
                                      );
                                    }),
                                  ),
                                ),
                              ],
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
        const SizedBox(height: 10),
        // 하단 풀와이드: 직관기록 카드 (플랫 도넛 + 최근 5경기 W/L 배지)
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: uid.isEmpty
              ? const Stream.empty()
              : FirebaseFirestore.instance
                    .collection('users')
                    .doc(uid)
                    .collection('attendances')
                    .orderBy('createdAt', descending: false)
                    .snapshots(),
          builder: (context, snap) {
            final docs = snap.data?.docs ?? [];
            int wins = 0;
            int losses = 0;
            int draws = 0;
            final results = <String>[];
            for (final doc in docs) {
              final d = doc.data();
              final my = int.tryParse(d['myScore']?.toString() ?? '');
              final opp = int.tryParse(d['opponentScore']?.toString() ?? '');
              if (my == null || opp == null) continue;
              if (my > opp) {
                wins++;
                results.add('W');
              } else if (my < opp) {
                losses++;
                results.add('L');
              } else {
                draws++;
                results.add('D');
              }
            }
            final totalGames = wins + losses + draws;
            final decided = wins + losses;
            final rate = decided > 0 ? wins / decided : 0.0;
            final winRate = rate * 100.0;
            final hasAny = totalGames > 0;

            int currentWinStreak = 0;
            for (int i = results.length - 1; i >= 0; i--) {
              if (results[i] == 'W') {
                currentWinStreak++;
              } else {
                break;
              }
            }
            final badgeTitle = !hasAny
                ? '${DateTime.now().year}'
                : currentWinStreak >= 3
                ? '$currentWinStreak연승 승요'
                : (totalGames >= 3 && winRate >= 70)
                ? '확신의 승리요정'
                : (totalGames >= 1 && winRate == 100)
                ? '백전백승 승요'
                : (totalGames >= 5 && winRate >= 55)
                ? '승리 수호신'
                : (totalGames >= 10 && winRate >= 50)
                ? '출근도장 승요'
                : winRate >= 50
                ? '기운 좋은 직관러'
                : '반등 직관러';
            final recent5 = results.length > 5
                ? results.sublist(results.length - 5)
                : results;

            final coral = isDark
                ? const Color(0xFFE05A4E)
                : const Color(0xFFC9473B);
            final coralSoft = isDark
                ? const Color(0xFFE05A4E).withValues(alpha: 0.16)
                : const Color(0xFFFDF2F1);
            final trackColor = isDark
                ? const Color(0xFF24324F)
                : const Color(0xFFE5E9F2);
            final teamColor = context.watch<TeamProvider>().selectedTeam?.color;

            return GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const IntutionTabBar()),
              ),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 15,
                ),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: ruleColor),
                ),
                child: !hasAny
                    ? Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      '직관기록',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 1.0,
                                        color: muted,
                                      ),
                                    ),
                                    const SizedBox(width: 7),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: trackColor,
                                        borderRadius: BorderRadius.circular(5),
                                      ),
                                      child: Text(
                                        badgeTitle,
                                        style: TextStyle(
                                          fontSize: 9,
                                          fontWeight: FontWeight.w800,
                                          color: fg,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  '아직 직관 기록이 없어요',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -0.4,
                                    color: fg,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '티켓 찍고 3초 만에 첫 기록 남기기',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          GestureDetector(
                            onTap: () =>
                                _openTicketScanner('home_card_empty', '홈 카드 (빈 상태)'),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: teamColor ?? coral,
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.document_scanner_rounded,
                                    size: 13.5,
                                    color: Colors.white,
                                  ),
                                  SizedBox(width: 5),
                                  Text(
                                    '티켓 스캔',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      )
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      '직관기록',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 1.0,
                                        color: muted,
                                      ),
                                    ),
                                    const SizedBox(width: 7),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: coralSoft,
                                        borderRadius: BorderRadius.circular(5),
                                      ),
                                      child: Text(
                                        badgeTitle,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 9,
                                          fontWeight: FontWeight.w800,
                                          color: coral,
                                        ),
                                      ),
                                    ),
                                    const Spacer(),
                                    GestureDetector(
                                      onTap: () => _openTicketScanner(
                                        'home_card',
                                        '홈 직관기록 카드',
                                      ),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3.5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: coralSoft,
                                          borderRadius: BorderRadius.circular(999),
                                          border: Border.all(
                                            color: coral.withValues(alpha: 0.25),
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.document_scanner_rounded,
                                              size: 11,
                                              color: coral,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              '티켓 스캔',
                                              style: TextStyle(
                                                fontSize: 9.5,
                                                fontWeight: FontWeight.w800,
                                                color: coral,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 7),
                                Wrap(
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  spacing: 9,
                                  runSpacing: 4,
                                  children: [
                                    Text(
                                      draws > 0
                                          ? '$wins승 $draws무 $losses패'
                                          : '$wins승 $losses패',
                                      style: TextStyle(
                                        fontSize: 21,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: -0.6,
                                        height: 1.1,
                                        color: fg,
                                      ),
                                    ),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        for (
                                          int i = 0;
                                          i < recent5.length;
                                          i++
                                        ) ...[
                                          if (i > 0) const SizedBox(width: 3),
                                          Container(
                                            width: 19,
                                            height: 19,
                                            alignment: Alignment.center,
                                            decoration: BoxDecoration(
                                              color: recent5[i] == 'W'
                                                  ? fg
                                                  : trackColor,
                                              borderRadius:
                                                  BorderRadius.circular(5),
                                            ),
                                            child: Text(
                                              recent5[i],
                                              style: TextStyle(
                                                fontSize: 9.5,
                                                fontWeight: FontWeight.w900,
                                                color: recent5[i] == 'W'
                                                    ? cardBg
                                                    : muted,
                                                height: 1.0,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  '올 시즌 총 $totalGames번 직관했어요',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          RepaintBoundary(
                            child: TweenAnimationBuilder<double>(
                              tween: Tween<double>(
                                begin: 0.0,
                                end: rate.clamp(0.0, 1.0),
                              ),
                              duration: const Duration(milliseconds: 850),
                              curve: Curves.easeOutCubic,
                              builder: (context, animRatio, _) {
                                final animPct = (animRatio * 100).round();
                                return SizedBox(
                                  width: 60,
                                  height: 60,
                                  child: CustomPaint(
                                    painter: _WinRateDonutPainter(
                                      ratio: animRatio,
                                      color: teamColor ?? fg,
                                      trackColor: trackColor,
                                    ),
                                    child: Center(
                                      child: Text(
                                        '$animPct%',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w900,
                                          color: fg,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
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
          },
        ),
      ],
    );
  }

  Widget _buildOpenVoteSection(Color teamColor) {
    final isDark = context.isDarkMode;
    final cardBg = isDark ? const Color(0xFF162138) : Colors.white;
    final ruleColor = isDark
        ? const Color(0xFF24324F)
        : const Color(0xFFE2E8F0);
    final fg = isDark ? Colors.white : const Color(0xFF0D1526);
    final muted = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final total = _pollCountA + _pollCountB;
    final pctA = total > 0 ? ((_pollCountA / total) * 100).round() : 50;
    final pctB = total > 0 ? 100 - pctA : 50;
    final voted = _pollVotedIdx != null;

    Widget optBar(int idx, String label, int pct) {
      final selected = _pollVotedIdx == idx;
      final radius = BorderRadius.circular(15);
      return GestureDetector(
        onTap: () => _voteInlinePoll(idx),
        child: Container(
          height: 40,
          margin: EdgeInsets.only(top: idx == 0 ? 0 : 6),
          decoration: BoxDecoration(color: cardBg, borderRadius: radius),
          foregroundDecoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(
              color: selected ? fg : ruleColor,
              width: selected ? 1.3 : 1,
            ),
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (voted)
                  FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: (pct / 100.0).clamp(0.0, 1.0),
                    child: Container(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.08)
                          : const Color(0xFFE8EDF5),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: fg,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        voted ? '$pct%' : '선택',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: selected ? fg : muted,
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

    return Container(
      padding: const EdgeInsets.only(top: 13),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: ruleColor)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'DAILY VOTE',
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.4,
                  color: muted,
                ),
              ),
              GestureDetector(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => DailyVoteTalkPage(
                        pollId: _pollTopic.pollId,
                        question: _pollQuestion,
                        optA: _stripEmoji(_pollOptA),
                        optB: _stripEmoji(_pollOptB),
                        initialCountA: _pollCountA,
                        initialCountB: _pollCountB,
                        initialVotedIdx: _pollVotedIdx,
                      ),
                    ),
                  );
                },
                behavior: HitTestBehavior.opaque,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      voted ? '대화 보기 · $total명' : '대화 보기',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: muted,
                      ),
                    ),
                    const SizedBox(width: 2),
                    Icon(Icons.chevron_right_rounded, size: 14, color: muted),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _pollQuestion,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.25,
              color: fg,
            ),
          ),
          const SizedBox(height: 9),
          optBar(0, _stripEmoji(_pollOptA), pctA),
          optBar(1, _stripEmoji(_pollOptB), pctB),
        ],
      ),
    );
  }

  Widget _buildPhotoLoungeSection(Color teamColor) {
    final isDark = context.isDarkMode;
    final cardBg = isDark ? const Color(0xFF162138) : Colors.white;
    final ruleColor = isDark
        ? const Color(0xFF24324F)
        : const Color(0xFFE2E8F0);
    final fg = isDark ? Colors.white : const Color(0xFF0D1526);
    final muted = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final feedProvider = context.watch<FeedProvider>();
    final fallbackPosts = feedProvider.posts.take(2).toList();

    return Container(
      padding: const EdgeInsets.only(top: 13),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: ruleColor)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text.rich(
                TextSpan(
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.4,
                    color: muted,
                  ),
                  children: const [
                    TextSpan(
                      text: 'ilu',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                    TextSpan(text: ' LOUNGE'),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () => widget.onTabTab(1),
                child: Text(
                  '전체보기 →',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: muted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          if (fallbackPosts.isEmpty)
            GestureDetector(
              onTap: () => widget.onTabTab(1),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: ruleColor),
                ),
                child: Text(
                  '라운지에서 오늘의 직관 이야기를 나눠보세요 →',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: fg,
                  ),
                ),
              ),
            )
          else
            Row(
              children: List.generate(fallbackPosts.length, (i) {
                final post = fallbackPosts[i];
                final hasImg = post.mediaUrls.isNotEmpty;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => widget.onTabTab(1),
                    child: Container(
                      margin: EdgeInsets.only(
                        right: i == 0 && fallbackPosts.length > 1 ? 9 : 0,
                      ),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(color: ruleColor),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            height: 88,
                            width: double.infinity,
                            child: hasImg
                                ? Image.network(
                                    post.mediaUrls.first,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) =>
                                        ColoredBox(color: ruleColor),
                                  )
                                : ColoredBox(
                                    color: teamColor.withValues(alpha: 0.08),
                                    child: Center(
                                      child: Text(
                                        'ilu',
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w900,
                                          fontStyle: FontStyle.italic,
                                          color: muted,
                                        ),
                                      ),
                                    ),
                                  ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(9, 8, 9, 9),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  hasImg ? 'PHOTO' : 'LOUNGE',
                                  style: const TextStyle(
                                    fontSize: 8.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.0,
                                    color: Color(0xFFC9473B),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  post.text.trim().isEmpty
                                      ? '${post.userNickName}님의 직관 기록'
                                      : post.text.replaceAll('\n', ' ').trim(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: fg,
                                    letterSpacing: -0.2,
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
              }),
            ),
        ],
      ),
    );
  }

  static bool _appMetaSynced = false;

  Future<void> _syncUserAppMetadata() async {
    if (_appMetaSynced) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid.isEmpty) return;
    _appMetaSynced = true;
    try {
      final info = await PackageInfo.fromPlatform();
      final platform = defaultTargetPlatform == TargetPlatform.iOS
          ? 'ios'
          : (defaultTargetPlatform == TargetPlatform.android
                ? 'android'
                : 'other');
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'platform': platform,
        'appVersion': info.version,
        'lastActiveAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {
      _appMetaSynced = false;
    }
  }

  String _mockTeamDisplay(String raw) {
    final key = raw.replaceAll(' ', '');
    switch (key) {
      case '두산베어스':
        return '두산 베어스';
      case 'LG트윈스':
        return 'LG 트윈스';
      case '삼성라이온즈':
        return '삼성 라이온즈';
      case 'KIA타이거즈':
        return 'KIA 타이거즈';
      case '한화이글스':
        return '한화 이글스';
      case '롯데자이언츠':
        return '롯데 자이언츠';
      case 'SSG랜더스':
        return 'SSG 랜더스';
      case 'KT위즈':
        return 'KT 위즈';
      case 'NC다이노스':
        return 'NC 다이노스';
      case '키움히어로즈':
        return '키움 히어로즈';
      case '대한민국':
        return '대한민국 대표팀';
      default:
        return raw.isEmpty ? '두산 베어스' : raw;
    }
  }

  Widget _buildMockExamMiniSlide({
    required bool isDark,
    required String teamName,
    required Color teamColor,
    required Color muted,
    required Color fg,
  }) {
    final displayTeam = _mockTeamDisplay(teamName);
    final paperBg = isDark ? const Color(0xFF1A2233) : const Color(0xFFFCFCFA);
    final backBg = isDark ? const Color(0xFF141C2B) : const Color(0xFFF3EFE4);
    final backBorder = isDark
        ? const Color(0xFF2B3852)
        : const Color(0xFFDFD5BC);
    final rule = isDark ? const Color(0xFF94A3B8) : const Color(0xFF1E2229);
    final lineMuted = isDark
        ? const Color(0xFF334155)
        : const Color(0xFFCBD5E1);
    final accent = (isDark && teamColor.computeLuminance() < 0.2)
        ? Colors.white
        : teamColor;

    Widget qBlock(int filledIdx) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 2.6,
            width: double.infinity,
            decoration: BoxDecoration(
              color: rule,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 2.5),
          FractionallySizedBox(
            widthFactor: 0.68,
            child: Container(
              height: 2.2,
              decoration: BoxDecoration(
                color: muted,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 3.5),
          for (int i = 0; i < 3; i++) ...[
            if (i > 0) const SizedBox(height: 2.5),
            Row(
              children: [
                Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i == filledIdx ? accent : Colors.transparent,
                    border: Border.all(
                      color: i == filledIdx ? accent : muted,
                      width: 0.7,
                    ),
                  ),
                ),
                const SizedBox(width: 2.5),
                Expanded(
                  child: Container(
                    height: 2,
                    decoration: BoxDecoration(
                      color: lineMuted,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 9, 12, 4),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '$displayTeam 영역 모의고사',
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.05,
                  color: muted,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 5.5,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: isDark ? 0.18 : 0.09),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  '19문항',
                  style: TextStyle(
                    fontSize: 8.5,
                    fontWeight: FontWeight.w900,
                    color: accent,
                  ),
                ),
              ),
            ],
          ),
          Expanded(
            child: Center(
              child: SizedBox(
                width: 136,
                height: 136,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // 뒤쪽 종이 프레임
                    Transform.translate(
                      offset: const Offset(3, 2),
                      child: Transform.rotate(
                        angle: 0.078,
                        child: Container(
                          width: 126,
                          height: 128,
                          decoration: BoxDecoration(
                            color: backBg,
                            borderRadius: BorderRadius.circular(9),
                            border: Border.all(color: backBorder),
                          ),
                        ),
                      ),
                    ),
                    // 앞쪽 미니 시험지 카드
                    Transform.rotate(
                      angle: -0.052,
                      child: Container(
                        width: 128,
                        height: 130,
                        padding: const EdgeInsets.fromLTRB(8, 7, 8, 6),
                        decoration: BoxDecoration(
                          color: paperBg,
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(color: rule, width: 1.25),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(
                                alpha: isDark ? 0.32 : 0.08,
                              ),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Stack(
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text.rich(
                                  TextSpan(
                                    style: TextStyle(
                                      fontSize: 5.5,
                                      fontWeight: FontWeight.w700,
                                      color: muted,
                                    ),
                                    children: const [
                                      TextSpan(text: '2026학년도 '),
                                      TextSpan(
                                        text: 'ilu',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w900,
                                          fontStyle: FontStyle.italic,
                                        ),
                                      ),
                                      TextSpan(text: ' 야구능력시험'),
                                    ],
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 1),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.only(
                                    right: 22,
                                    bottom: 3.5,
                                  ),
                                  decoration: BoxDecoration(
                                    border: Border(
                                      bottom: BorderSide(
                                        color: rule,
                                        width: 1.2,
                                      ),
                                    ),
                                  ),
                                  child: Text(
                                    '$displayTeam 영역',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: -0.3,
                                      color: fg,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.only(top: 5),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Container(
                                            padding: const EdgeInsets.only(
                                              right: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              border: Border(
                                                right: BorderSide(
                                                  color: lineMuted,
                                                  width: 0.7,
                                                ),
                                              ),
                                            ),
                                            child: Column(
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
                                              children: [qBlock(1), qBlock(-1)],
                                            ),
                                          ),
                                        ),
                                        Expanded(
                                          child: Padding(
                                            padding: const EdgeInsets.only(
                                              left: 4,
                                            ),
                                            child: Column(
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
                                              children: [qBlock(2), qBlock(-1)],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Container(
                                  padding: const EdgeInsets.only(top: 3),
                                  decoration: BoxDecoration(
                                    border: Border(
                                      top: BorderSide(
                                        color: lineMuted,
                                        width: 0.7,
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        '2026 + 응원가',
                                        style: TextStyle(
                                          fontSize: 6.2,
                                          fontWeight: FontWeight.w800,
                                          color: accent,
                                        ),
                                      ),
                                      Text(
                                        '풀러가기 →',
                                        style: TextStyle(
                                          fontSize: 6.2,
                                          fontWeight: FontWeight.w900,
                                          color: accent,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            Positioned(
                              right: 0,
                              top: 0,
                              child: Transform.rotate(
                                angle: 0.21,
                                child: Container(
                                  width: 22,
                                  height: 22,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFF1F2),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: const Color(0xFFE11D48),
                                      width: 1.1,
                                    ),
                                  ),
                                  child: const Text(
                                    '응시\n가능',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 5.5,
                                      height: 1.05,
                                      fontWeight: FontWeight.w900,
                                      color: Color(0xFFE11D48),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatComma(int n) {
    final s = n.toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
      buf.write(s[i]);
    }
    return buf.toString();
  }
}

class _WinRateDonutPainter extends CustomPainter {
  final double ratio;
  final Color color;
  final Color trackColor;

  const _WinRateDonutPainter({
    required this.ratio,
    required this.color,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - 6) / 2;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.5
      ..strokeCap = StrokeCap.round;

    final arcPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.5
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);
    if (ratio > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * ratio.clamp(0.0, 1.0),
        false,
        arcPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WinRateDonutPainter oldDelegate) =>
      oldDelegate.ratio != ratio || oldDelegate.color != color;
}

/// 홈 섹션 스태거드 진입 애니메이션 (저사양/접근성 설정 존중)
class _StaggerReveal extends StatefulWidget {
  final int delayMs;
  final Widget child;

  const _StaggerReveal({required this.delayMs, required this.child});

  @override
  State<_StaggerReveal> createState() => _StaggerRevealState();
}

class _StaggerRevealState extends State<_StaggerReveal> {
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(Duration(milliseconds: widget.delayMs), () {
      if (mounted) setState(() => _visible = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    return AnimatedSlide(
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
      offset: _visible ? Offset.zero : const Offset(0, 0.05),
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
        opacity: _visible ? 1.0 : 0.0,
        child: widget.child,
      ),
    );
  }
}
