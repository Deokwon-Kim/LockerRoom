import 'dart:async';
import 'dart:math' as math;

import 'package:badges/badges.dart' as badges;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lockerroom/bottom_tab_bar/intution_tab_bar.dart';
import 'package:lockerroom/bottom_tab_bar/quiz_tab_bar.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/const/firestore_constants.dart';
import 'package:lockerroom/model/baseball_memo_book_model.dart';
import 'package:lockerroom/model/schedule_model.dart';
import 'package:lockerroom/model/team_model.dart';
import 'package:lockerroom/model/ticket_book_theme_config.dart';
import 'package:lockerroom/page/intution_record/four_cut_archive_page.dart';
import 'package:lockerroom/page/intution_record/baseball_memo_book_list_page.dart';
import 'package:lockerroom/page/intution_record/ticket_book_page.dart';
import 'package:lockerroom/page/intution_record/ticker_camera_scan_page.dart';
import 'package:lockerroom/page/schedule/schedule.dart';
import 'package:lockerroom/page/intution_record/widgets/baseball_memo_book_cover_widget.dart';
import 'package:lockerroom/page/intution_record/widgets/binder_cover_artwork.dart';
import 'package:lockerroom/page/quiz/quiz_loby_page.dart';
import 'package:lockerroom/provider/feed_provider.dart';
import 'package:lockerroom/provider/four_cut_archive_provider.dart';
import 'package:lockerroom/provider/meetup_provider.dart';
import 'package:lockerroom/provider/notification_provider.dart';
import 'package:lockerroom/provider/quiz_ranking_provider.dart';
import 'package:lockerroom/provider/schdule_Provider.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:lockerroom/provider/ticket_scan_provider.dart';
import 'package:lockerroom/services/daily_routine_service.dart';
import 'package:lockerroom/utils/quiz_season_utils.dart';
import 'package:lockerroom/utils/quiz_tier_utils.dart';
import 'package:lockerroom/widgets/daily_poll_card_widget.dart';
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

  @override
  State<HomeAtAGlancePage> createState() => _HomeAtAGlancePageState();
}

class _HomeAtAGlancePageState extends State<HomeAtAGlancePage> {
  final _routineService = DailyRoutineService.instance;
  final PageController _quizSlideController = PageController();
  int _quizSlidePage = 0;
  Timer? _quizSlideTimer;

  // 홈 인라인 떡밥 투표 상태 (Firestore daily_polls 연동, 매일 자동 변경)
  late DailyPollTopic _pollTopic = DailyPollTopic.today();
  late String _pollQuestion = _pollTopic.question;
  late String _pollOptA = _pollTopic.optA;
  late String _pollOptB = _pollTopic.optB;
  int _pollCountA = 0;
  int _pollCountB = 0;
  int? _pollVotedIdx;
  bool _pollSubmitting = false;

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
    });
    _quizSlideTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (_quizSlideController.hasClients) {
        final next = (_quizSlidePage + 1) % 2;
        _quizSlideController.animateToPage(
          next,
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _quizSlideTimer?.cancel();
    _quizSlideController.dispose();
    super.dispose();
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
        const overlapHeight = 20.0;
        final totalHeaderHeight =
            statusBarHeight + headerContentHeight + overlapHeight;

        final hsl = HSLColor.fromColor(teamColor);
        final topHighlight = hsl
            .withLightness((hsl.lightness + 0.14).clamp(0.18, 0.48))
            .withSaturation((hsl.saturation + 0.08).clamp(0.15, 0.9))
            .toColor();
        final midTone = Color.lerp(teamColor, BUTTON, 0.25) ?? teamColor;
        final deepShadow =
            Color.lerp(teamColor, const Color(0xFF0A0F1C), 0.68) ??
            const Color(0xFF0A0F1C);

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: const SystemUiOverlayStyle(
            statusBarBrightness: Brightness.dark,
            statusBarIconBrightness: Brightness.light,
            statusBarColor: Colors.transparent,
          ),
          child: Scaffold(
            backgroundColor: const Color(0xFFF6F8FB),
            body: Stack(
              children: [
                // 1. 기존 홈 화면과 동일한 팀 컬러 멀티-스톱 그라데이션 헤더
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: totalHeaderHeight,
                  child: ClipRect(
                    child: Container(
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
                    ),
                  ),
                ),

                // 2. 상단 라운드 오버랩 바디
                Positioned(
                  top: statusBarHeight + headerContentHeight,
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Container(
                    decoration: BoxDecoration(
                      color: context.isDarkMode
                          ? context.bgColor
                          : const Color(0xFFF6F8FB),
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(26),
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(26),
                      ),
                      child: RefreshIndicator(
                        onRefresh: () async {
                          final rankingProvider = context
                              .read<QuizRankingProvider>();
                          await _routineService.ensureLoaded();
                          await _loadInlinePoll();
                          await rankingProvider.fetchRankings();
                        },
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(15, 16, 15, 108),
                          children: [
                            // ① 화이트 티켓 스텁 매치 카드 (헤더와 세련된 대비)
                            _StaggerReveal(
                              delayMs: 0,
                              child: _buildTicketMatchCard(
                                teamProvider,
                                selectedTeam,
                                teamColor,
                              ),
                            ),
                            const SizedBox(height: 13),

                            // ③ 포토제닉 4열 크리에이티브 허브
                            _StaggerReveal(
                              delayMs: 110,
                              child: _buildCreativeHub(),
                            ),
                            const SizedBox(height: 13),

                            // ④ 입체 2열 벤토 (퀴즈 2단 슬라이드 × 직관 승요율 도넛)
                            _StaggerReveal(
                              delayMs: 165,
                              child: _buildBentoRow(uid, teamColor),
                            ),
                            const SizedBox(height: 13),

                            // ⑤ 인라인 떡밥 투표 + 썸네일 라운지 카드
                            _StaggerReveal(
                              delayMs: 220,
                              child: _buildEditorialLoungeCard(teamColor),
                            ),
                            const SizedBox(height: 13),

                            // ⑦ 직관 메이트 모집 카드
                            _StaggerReveal(
                              delayMs: 275,
                              child: _buildMeetupCard(teamColor),
                            ),
                            const SizedBox(height: 16),

                            // ⑧ 응원팀별 주요뉴스 (오피셜 · 고도화 필터)
                            _StaggerReveal(
                              delayMs: 330,
                              child: TeamNewsSection(selectedTeam: selectedTeam),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                // 3. 기존 홈 화면과 동일한 앱바 콘텐츠
                Positioned(
                  top: statusBarHeight,
                  left: 16,
                  right: 16,
                  height: headerContentHeight,
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: WHITE.withValues(alpha: 0.95),
                          borderRadius: BorderRadius.circular(13),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.16),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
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
                                    style: const TextStyle(
                                      color: WHITE,
                                      fontSize: 17.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.5,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6.5,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: WHITE.withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: WHITE.withValues(alpha: 0.28),
                                      width: 0.8,
                                    ),
                                  ),
                                  child: const Text(
                                    'MY TEAM',
                                    style: TextStyle(
                                      color: WHITE,
                                      fontSize: 8.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                Icon(
                                  Icons.location_on_rounded,
                                  size: 12,
                                  color: WHITE.withValues(alpha: 0.78),
                                ),
                                const SizedBox(width: 3),
                                Flexible(
                                  child: Text(
                                    '${selectedTeam.stadium} · 오늘도 승리의 함성을!',
                                    style: TextStyle(
                                      color: WHITE.withValues(alpha: 0.84),
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w500,
                                      letterSpacing: -0.2,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Consumer<NotificationProvider>(
                        builder: (context, ntp, _) {
                          return badges.Badge(
                            position: badges.BadgePosition.topEnd(
                              top: -3,
                              end: -3,
                            ),
                            badgeAnimation: const badges.BadgeAnimation.slide(
                              animationDuration: Duration(milliseconds: 300),
                            ),
                            showBadge: ntp.unreadCount > 0,
                            badgeStyle: const badges.BadgeStyle(
                              badgeColor: RED_DANGER_TEXT_50,
                              padding: EdgeInsets.all(5),
                            ),
                            badgeContent: Text(
                              '${ntp.unreadCount}',
                              style: const TextStyle(
                                color: WHITE,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () => Navigator.pushNamed(context, '알림센터'),
                              child: Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: WHITE.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: WHITE.withValues(alpha: 0.24),
                                  ),
                                ),
                                child: const Icon(
                                  CupertinoIcons.bell_fill,
                                  color: WHITE,
                                  size: 18,
                                ),
                              ),
                            ),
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
  Widget _buildTicketMatchCard(
    TeamProvider teamProvider,
    TeamModel team,
    Color teamColor,
  ) {
    return Consumer<ScheduleProvider>(
      builder: (context, scheduleProvider, _) {
        final upcoming = _findUpcomingGame(
          scheduleProvider.allSchedules,
          team.symplename,
        );
        final lastGame = upcoming == null
            ? _findLastPlayedGame(
                scheduleProvider.allSchedules,
                team.symplename,
              )
            : null;

        final displayGame = upcoming ?? lastGame;
        final awayTeamModel = displayGame != null
            ? teamProvider.findTeamByName(displayGame.awayTeam)
            : null;
        final homeTeamModel = displayGame != null
            ? teamProvider.findTeamByName(displayGame.homeTeam)
            : null;

        final now = DateTime.now();
        final todayStart = DateTime(now.year, now.month, now.day);
        final isToday =
            upcoming != null &&
            upcoming.dateTimeKst.year == now.year &&
            upcoming.dateTimeKst.month == now.month &&
            upcoming.dateTimeKst.day == now.day;
        final daysLeft = upcoming != null
            ? DateTime(
                upcoming.dateTimeKst.year,
                upcoming.dateTimeKst.month,
                upcoming.dateTimeKst.day,
              ).difference(todayStart).inDays
            : 0;

        final rawStatus = displayGame?.status.trim().toUpperCase() ?? '';
        final isLive = rawStatus == 'LIVE' || rawStatus == '진행중';
        final isFinal = rawStatus == 'FINAL' || rawStatus == '종료';
        final isCanceled = rawStatus == 'PPD' || rawStatus == '취소';

        final badgeLabel = displayGame == null
            ? 'RECENT ARCHIVE'
            : isLive
            ? 'LIVE${(displayGame.inning != null && displayGame.inning!.trim().isNotEmpty) ? ' · ${displayGame.inning}' : ' · 진행중'}'
            : isFinal
            ? '경기 종료'
            : isCanceled
            ? '경기 취소'
            : isToday
            ? '경기 예정'
            : upcoming != null
            ? (upcoming.dateTimeKst.year > now.year
                  ? '${upcoming.dateTimeKst.year} 예정 · D-$daysLeft'
                  : '경기 예정 · D-$daysLeft')
            : 'RECENT ARCHIVE';

        final badgeBgColor = isLive
            ? const Color(
                0xFFEF4444,
              ).withValues(alpha: context.isDarkMode ? 0.24 : 0.12)
            : isCanceled
            ? const Color(
                0xFFF59E0B,
              ).withValues(alpha: context.isDarkMode ? 0.24 : 0.14)
            : isFinal
            ? (context.isDarkMode
                  ? Colors.white.withValues(alpha: 0.12)
                  : const Color(0xFFF1F5F9))
            : teamColor.withValues(alpha: context.isDarkMode ? 0.22 : 0.1);

        final badgeTextColor = isLive
            ? const Color(0xFFEF4444)
            : isCanceled
            ? (context.isDarkMode
                  ? const Color(0xFFFBBF24)
                  : const Color(0xFFB45309))
            : isFinal
            ? context.textSecondary
            : context.readableColor(teamColor);

        final dateText = upcoming != null
            ? '${upcoming.dateTimeKst.year != now.year ? '${upcoming.dateTimeKst.year}.' : ''}${upcoming.dateTimeKst.month}.${upcoming.dateTimeKst.day} '
                  '${upcoming.dateTimeKst.hour.toString().padLeft(2, '0')}:'
                  '${upcoming.dateTimeKst.minute.toString().padLeft(2, '0')} · ${upcoming.stadium}'
            : lastGame != null
            ? '최근 ${lastGame.dateTimeKst.month}.${lastGame.dateTimeKst.day} · ${lastGame.stadium}'
            : team.stadium;

        final showScore = displayGame != null && (isLive || isFinal);
        final recentPast = _findLastPlayedGame(
          scheduleProvider.allSchedules,
          team.symplename,
        );
        final recentPastStatus = recentPast?.status.trim().toUpperCase() ?? '';
        final recentPastIsFinal = recentPast != null &&
            (recentPastStatus == 'FINAL' || recentPastStatus == '종료') &&
            now.difference(recentPast.dateTimeKst).inHours <= 24;
        final showRecordBtn = isFinal || (!isLive && recentPastIsFinal);

        return GestureDetector(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => upcoming != null
                  ? SchedulePage(
                      teamModel: team,
                      initialMonth: DateTime(
                        upcoming.dateTimeKst.year,
                        upcoming.dateTimeKst.month,
                      ),
                    )
                  : const QuizLobyPage(),
            ),
          ),
          child: Container(
            decoration: BoxDecoration(
              color: context.cardColor,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: context.borderColor),
              boxShadow: context.isDarkMode
                  ? null
                  : [
                      BoxShadow(
                        color: const Color(0xFF0F172A).withValues(alpha: 0.055),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                    ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(19),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 좌측 팀 컬러 티켓 스텁 엣지
                    Container(width: 7, color: teamColor),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(13, 12, 13, 13),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: badgeBgColor,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    badgeLabel,
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w900,
                                      color: badgeTextColor,
                                    ),
                                  ),
                                ),
                                Flexible(
                                  child: Text(
                                    dateText,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: context.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                if (displayGame != null) ...[
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            _miniLogoBox(
                                              awayTeamModel?.logoPath ??
                                                  team.logoPath,
                                            ),
                                            const SizedBox(width: 7),
                                            Flexible(
                                              child: Text(
                                                showScore
                                                    ? '${displayGame.awayTeam}  ${displayGame.awayScore} : ${displayGame.homeScore}  ${displayGame.homeTeam}'
                                                    : '${displayGame.awayTeam} vs ${displayGame.homeTeam}',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w900,
                                                  color: context.textPrimary,
                                                  letterSpacing: -0.3,
                                                ),
                                              ),
                                            ),
                                            if (homeTeamModel != null) ...[
                                              const SizedBox(width: 7),
                                              _miniLogoBox(
                                                homeTeamModel.logoPath,
                                              ),
                                            ],
                                          ],
                                        ),
                                        const SizedBox(height: 3),
                                        if (isLive)
                                          Text(
                                            (displayGame.inning != null &&
                                                    displayGame.inning!
                                                        .trim()
                                                        .isNotEmpty)
                                                ? displayGame.inning!.trim()
                                                : '이닝 정보 대기',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: Color(0xFFEF4444),
                                            ),
                                          )
                                        else if (isCanceled)
                                          Text(
                                            '경기가 취소되었습니다 · 탭해서 일정 보기',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: context.textSecondary,
                                            ),
                                          )
                                        else if (isFinal)
                                          Text(
                                            '최종 스코어 · 탭해서 경기일정 보기',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: context.textSecondary,
                                            ),
                                          )
                                        else if (upcoming == null)
                                          Text(
                                            '비시즌엔 퀴즈·다이어리로 승요 준비!',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: context.textSecondary,
                                            ),
                                          )
                                        else if (!isToday)
                                          Text(
                                            '탭해서 ${upcoming.dateTimeKst.year} 경기일정 전체 보기',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: context.textSecondary,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ] else ...[
                                  _miniLogoBox(team.logoPath),
                                  const SizedBox(width: 9),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${team.symplename} 비시즌 아카이브',
                                          style: TextStyle(
                                            fontSize: 14.5,
                                            fontWeight: FontWeight.w900,
                                            color: context.textPrimary,
                                          ),
                                        ),
                                        Text(
                                          '비시즌엔 퀴즈·다이어리로 승요 준비!',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: context.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                                if (showRecordBtn || upcoming == null)
                                  GestureDetector(
                                    onTap: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => showRecordBtn
                                            ? const IntutionTabBar()
                                            : const QuizLobyPage(),
                                      ),
                                    ),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 7,
                                      ),
                                      decoration: BoxDecoration(
                                        color: teamColor,
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: teamColor.withValues(
                                              alpha: 0.25,
                                            ),
                                            blurRadius: 8,
                                            offset: const Offset(0, 3),
                                          ),
                                        ],
                                      ),
                                      child: Text(
                                        showRecordBtn
                                            ? '직관 기록 →'
                                            : '퀴즈 풀기 →',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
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
          ),
        );
      },
    );
  }

  Widget _miniLogoBox(String assetPath) {
    return Container(
      width: 30,
      height: 30,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE8EDF4)),
      ),
      child: Image.asset(assetPath, fit: BoxFit.contain),
    );
  }


  /// ③ 포토제닉 4열 크리에이티브 허브 (실제 디자인 축소 프리뷰 타일)
  Widget _buildCreativeHub() {
    final selectedTeam = context.watch<TeamProvider>().selectedTeam;
    final fourCutCount = context.watch<FourCutArchiveProvider>().count;
    final teamColor = selectedTeam?.color ?? widget.teamModel.color;
    final teamName = selectedTeam?.symplename ?? widget.teamModel.symplename;
    final items = [
      (
        preview: _miniDiaryPreview(teamColor, teamName),
        bg: null as Color?,
        title: '다이어리',
        sub: '직관 노트',
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const BaseballMemoBookListPage()),
        ),
      ),
      (
        preview: _miniFourCutPreview(teamColor, teamName),
        bg: null as Color?,
        title: 'inning film',
        sub: fourCutCount > 0 ? '$fourCutCount장 보관' : '네컷 보관함',
        onTap: () => FourCutArchivePage.openEntry(context),
      ),
      (
        preview: _miniPhotoBookPreview(teamColor, teamName),
        bg: null as Color?,
        title: '포토북',
        sub: '사진 소장',
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const TicketBookPage(initialIsPhotoBook: true),
          ),
        ),
      ),
      (
        preview: _miniTicketPreview(),
        bg: context.isDarkMode
            ? const Color(0xFF1E3A8A).withValues(alpha: 0.35)
            : const Color(0xFFDBEAFE) as Color?,
        title: '티켓스캔',
        sub: '원탭 기록',
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ChangeNotifierProvider(
              create: (ctx) => TicketScanProvider(
                scheduleProvider: ctx.read<ScheduleProvider>(),
              ),
              child: const TickerCameraScanPage(),
            ),
          ),
        ),
      ),
    ];

    return Row(
      children: List.generate(items.length, (i) {
        final item = items[i];
        return Expanded(
          child: GestureDetector(
            onTap: item.onTap,
            child: Container(
              margin: EdgeInsets.only(right: i < items.length - 1 ? 8 : 0),
              padding: const EdgeInsets.fromLTRB(4, 11, 4, 10),
              decoration: BoxDecoration(
                color: context.cardColor,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: context.borderColor),
                boxShadow: context.isDarkMode
                    ? null
                    : [
                        BoxShadow(
                          color: const Color(
                            0xFF0F172A,
                          ).withValues(alpha: 0.035),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
              ),
              child: Column(
                children: [
                  item.bg == null
                      ? SizedBox(
                          width: 46,
                          height: 46,
                          child: Center(child: item.preview),
                        )
                      : Container(
                          width: 46,
                          height: 46,
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: item.bg,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Center(child: item.preview),
                        ),
                  const SizedBox(height: 6),
                  Text(
                    item.title,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: context.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    item.sub,
                    style: TextStyle(
                      fontSize: 9.5,
                      color: context.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _miniDiaryPreview(Color teamColor, String teamName) {
    final now = DateTime.now();
    final book = BaseballMemoBook(
      id: 'home_preview',
      title: '${now.year} 나의 직관 일기',
      coverStyle: BaseballMemoCoverStyle.classicDiamond,
      coverTheme: BaseballMemoCoverTheme.teamMatte,
      teamName: teamName,
      teamColorValue: teamColor.toARGB32(),
      createdAt: now,
      updatedAt: now,
    );
    return IgnorePointer(
      child: FittedBox(
        fit: BoxFit.contain,
        child: SizedBox(
          width: 112,
          height: 148,
          child: BaseballMemoBookCoverWidget(book: book, compact: true),
        ),
      ),
    );
  }

  Widget _miniFourCutPreview(Color teamColor, String teamName) {
    return IgnorePointer(
      child: Transform.rotate(
        angle: 0.20,
        child: FittedBox(
          fit: BoxFit.contain,
          child: SizedBox(
            width: 96,
            height: 186,
            child: Container(
              padding: const EdgeInsets.fromLTRB(8, 10, 8, 8),
              decoration: BoxDecoration(
                color: teamColor,
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: teamColor.withValues(alpha: 0.25),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                children: [
                  for (int i = 0; i < 4; i++) ...[
                    Expanded(
                      child: Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Icon(
                          Icons.sports_baseball_rounded,
                          size: 14,
                          color: teamColor.withValues(alpha: 0.28),
                        ),
                      ),
                    ),
                    if (i < 3) const SizedBox(height: 5),
                  ],
                  const SizedBox(height: 7),
                  Text(
                    '$teamName · ILU',
                    style: const TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      letterSpacing: 0.8,
                      height: 1,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _miniPhotoBookPreview(Color teamColor, String teamName) {
    final darkShade = Color.lerp(teamColor, Colors.black, 0.28) ?? teamColor;
    return IgnorePointer(
      child: FittedBox(
        fit: BoxFit.contain,
        child: SizedBox(
          width: 112,
          height: 148,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.horizontal(
                left: Radius.circular(6),
                right: Radius.circular(14),
              ),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [teamColor, darkShade],
              ),
              boxShadow: [
                BoxShadow(
                  color: darkShade.withValues(alpha: 0.35),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              children: [
                const BinderCoverArtworkOverlay(
                  texture: BinderCoverTexture.quilted,
                  deco: BinderCoverDeco.stamp,
                  isLightCover: false,
                ),
                Positioned(
                  top: 0,
                  bottom: 0,
                  left: 0,
                  width: 12,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.white.withValues(alpha: 0.24),
                          Colors.black.withValues(alpha: 0.32),
                        ],
                      ),
                    ),
                  ),
                ),
                Center(
                  child: Padding(
                    padding: const EdgeInsets.only(left: 10, right: 8),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.35),
                            ),
                          ),
                          child: const Text(
                            'PHOTO BOOK',
                            style: TextStyle(
                              fontSize: 8.5,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          teamName,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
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
    );
  }

  Widget _miniTicketPreview() {
    return Icon(
      Icons.document_scanner_rounded,
      size: 24,
      color: context.isDarkMode
          ? const Color(0xFF60A5FA)
          : const Color(0xFF2563EB),
    );
  }

  /// ④ 2열 벤토 대시보드 (퀴즈 소프트 틴트 게이지 × 직관 리포트 원형 도넛)
  Widget _buildBentoRow(String uid, Color teamColor) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 좌: 야잘알 퀴즈
          Expanded(
            child: Consumer<QuizRankingProvider>(
              builder: (context, rankingProvider, _) {
                final me = rankingProvider.overallRankings
                    .where((u) => u.userId == uid)
                    .firstOrNull;
                final top3 = rankingProvider.overallRankings.take(3).toList();
                final score = me?.score ?? rankingProvider.getOverallScore(uid);
                final progress = QuizTierUtils.getTierProgress(score);
                final rankText = me != null ? '종합 ${me.rank}위' : '랭킹 도전 중';
                final nextHint = progress.nextTier.isNotEmpty
                    ? '${progress.nextTier}까지 ${progress.remainingScore}P'
                    : '최고 티어 달성!';

                final isDark = context.isDarkMode;
                final quizAccent = isDark
                    ? const Color(0xFFE9C46A)
                    : context.readableColor(teamColor);
                final quizTitleColor = isDark
                    ? Colors.white
                    : const Color(0xFF0E1528);
                final quizSubColor = isDark
                    ? Colors.white.withValues(alpha: 0.72)
                    : const Color(0xFF64748B);
                final quizBadgeBg = isDark
                    ? const Color(0xFFE9C46A)
                    : Colors.white;
                final quizBadgeFg = isDark
                    ? const Color(0xFF090D16)
                    : const Color(0xFF4338CA);
                const goldColor = Color(0xFFE9C46A);

                return Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.12)
                          : const Color(0xFF6366F1).withValues(alpha: 0.14),
                      width: 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: isDark
                            ? Colors.black.withValues(alpha: 0.14)
                            : const Color(0xFF0E1528).withValues(alpha: 0.05),
                        blurRadius: 14,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: isDark
                                    ? [
                                        const Color(0xFF090D16),
                                        const Color(0xFF131C31),
                                        teamColor.withValues(alpha: 0.42),
                                      ]
                                    : const [
                                        Color(0xFFF5F3FF),
                                        Color(0xFFFFFFFF),
                                        Color(0xFFFFF1F2),
                                      ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          left: -22,
                          top: -22,
                          child: Container(
                            width: 78,
                            height: 78,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: quizAccent.withValues(
                                alpha: isDark ? 0.12 : 0.07,
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          top: -6,
                          right: -12,
                          child: Transform.rotate(
                            angle: 0.22,
                            child: Opacity(
                              opacity: isDark ? 0.16 : 0.10,
                              child: Image.asset(
                                'assets/images/quiz/quiz_trophy_champion2.png',
                                height: 92,
                              ),
                            ),
                          ),
                        ),
                        Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            SizedBox(
                              height: 124,
                              child: PageView(
                                controller: _quizSlideController,
                                onPageChanged: (idx) {
                                  if (mounted) {
                                    setState(() => _quizSlidePage = idx);
                                  }
                                },
                                children: [
                                  // 슬라이드 1: 내 야잘알 퀴즈 점수 & 티어
                                  GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => const QuizTabBar(),
                                      ),
                                    ),
                                    child: Padding(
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
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Container(
                                                    width: 20,
                                                    height: 20,
                                                    decoration: BoxDecoration(
                                                      color: quizAccent
                                                          .withValues(
                                                            alpha: isDark
                                                                ? 0.16
                                                                : 0.10,
                                                          ),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            6,
                                                          ),
                                                      border: Border.all(
                                                        color: quizAccent
                                                            .withValues(
                                                              alpha: isDark
                                                                  ? 0.35
                                                                  : 0.22,
                                                            ),
                                                      ),
                                                    ),
                                                    child: Icon(
                                                      Icons
                                                          .emoji_events_rounded,
                                                      color: quizAccent,
                                                      size: 12,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 5),
                                                  Text(
                                                    '야잘알 퀴즈',
                                                    style: TextStyle(
                                                      fontSize: 11.5,
                                                      fontWeight:
                                                          FontWeight.w900,
                                                      color: quizTitleColor,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 7,
                                                      vertical: 2.5,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: quizBadgeBg,
                                                  border: isDark
                                                      ? null
                                                      : Border.all(
                                                          color: const Color(
                                                            0xFF6366F1,
                                                          ).withValues(
                                                            alpha: 0.22,
                                                          ),
                                                        ),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                        999,
                                                      ),
                                                ),
                                                child: Text(
                                                  progress.currentTier,
                                                  style: TextStyle(
                                                    fontSize: 9,
                                                    fontWeight: FontWeight.w900,
                                                    color: quizBadgeFg,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            '${score}P',
                                            style: TextStyle(
                                              fontSize: 22,
                                              fontWeight: FontWeight.w900,
                                              color: quizTitleColor,
                                              letterSpacing: -0.5,
                                            ),
                                          ),
                                          Text(
                                            '$rankText · $nextHint',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 10.5,
                                              color: quizSubColor,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          ClipRRect(
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
                                            child: LinearProgressIndicator(
                                              value: progress.progress.clamp(
                                                0.05,
                                                1.0,
                                              ),
                                              minHeight: 5,
                                              backgroundColor: isDark
                                                  ? Colors.white.withValues(
                                                      alpha: 0.14,
                                                    )
                                                  : const Color(0xFFE2E8F0),
                                              valueColor:
                                                  AlwaysStoppedAnimation(
                                                    quizAccent,
                                                  ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  // 슬라이드 2: 실시간 TOP 3 순위
                                  GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            const QuizTabBar(initialIndex: 3),
                                      ),
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        13,
                                        12,
                                        13,
                                        2,
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Container(
                                                    width: 20,
                                                    height: 20,
                                                    decoration: BoxDecoration(
                                                      color: quizAccent
                                                          .withValues(
                                                            alpha: isDark
                                                                ? 0.16
                                                                : 0.10,
                                                          ),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            6,
                                                          ),
                                                      border: Border.all(
                                                        color: quizAccent
                                                            .withValues(
                                                              alpha: isDark
                                                                  ? 0.35
                                                                  : 0.22,
                                                            ),
                                                      ),
                                                    ),
                                                    child: Icon(
                                                      Icons.leaderboard_rounded,
                                                      color: quizAccent,
                                                      size: 12,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 5),
                                                  Text(
                                                    '실시간 순위',
                                                    style: TextStyle(
                                                      fontSize: 11.5,
                                                      fontWeight:
                                                          FontWeight.w900,
                                                      color: quizTitleColor,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 6,
                                                      vertical: 2,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: isDark
                                                      ? Colors.white.withValues(
                                                          alpha: 0.14,
                                                        )
                                                      : Colors.white,
                                                  border: isDark
                                                      ? null
                                                      : Border.all(
                                                          color: const Color(
                                                            0xFFE2E8F0,
                                                          ),
                                                        ),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                        999,
                                                      ),
                                                ),
                                                child: Text(
                                                  'TOP 3',
                                                  style: TextStyle(
                                                    fontSize: 8.5,
                                                    fontWeight: FontWeight.w900,
                                                    color: isDark
                                                        ? goldColor
                                                        : quizAccent,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 6),
                                          if (top3.isEmpty)
                                            Expanded(
                                              child: Center(
                                                child: Text(
                                                  '랭킹 불러오는 중...',
                                                  style: TextStyle(
                                                    fontSize: 10.5,
                                                    color: quizSubColor,
                                                    fontWeight: FontWeight.w700,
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
                                                children: List.generate(
                                                  top3.length,
                                                  (i) {
                                                    final u = top3[i];
                                                    final rankBg = switch (i) {
                                                      0 => const Color(
                                                        0xFFFEF3C7,
                                                      ),
                                                      1 => const Color(
                                                        0xFFE2E8F0,
                                                      ),
                                                      _ => const Color(
                                                        0xFFFFEDD5,
                                                      ),
                                                    };
                                                    final rankFg = switch (i) {
                                                      0 => const Color(
                                                        0xFFB45309,
                                                      ),
                                                      1 => const Color(
                                                        0xFF475569,
                                                      ),
                                                      _ => const Color(
                                                        0xFFC2410C,
                                                      ),
                                                    };
                                                    return Row(
                                                      children: [
                                                        Container(
                                                          width: 17,
                                                          height: 17,
                                                          alignment:
                                                              Alignment.center,
                                                          decoration:
                                                              BoxDecoration(
                                                                color: rankBg,
                                                                shape: BoxShape
                                                                    .circle,
                                                              ),
                                                          child: Text(
                                                            '${i + 1}',
                                                            style: TextStyle(
                                                              fontSize: 9.5,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w900,
                                                              color: rankFg,
                                                            ),
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                          width: 6,
                                                        ),
                                                        Expanded(
                                                          child: Text(
                                                            u.name,
                                                            maxLines: 1,
                                                            overflow:
                                                                TextOverflow
                                                                    .ellipsis,
                                                            style: TextStyle(
                                                              fontSize: 11,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w800,
                                                              color:
                                                                  quizTitleColor,
                                                            ),
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                          width: 4,
                                                        ),
                                                        Text(
                                                          '${u.score}P',
                                                          style: TextStyle(
                                                            fontSize: 10.5,
                                                            fontWeight:
                                                                FontWeight.w900,
                                                            color: i == 0
                                                                ? quizAccent
                                                                : quizSubColor,
                                                          ),
                                                        ),
                                                      ],
                                                    );
                                                  },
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
                            Padding(
                              padding: const EdgeInsets.only(bottom: 7),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: List.generate(2, (i) {
                                  final active = _quizSlidePage == i;
                                  return AnimatedContainer(
                                    duration: const Duration(milliseconds: 220),
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 2.5,
                                    ),
                                    width: active ? 13 : 5,
                                    height: 4,
                                    decoration: BoxDecoration(
                                      color: active
                                          ? quizAccent
                                          : (isDark
                                                ? Colors.white.withValues(
                                                    alpha: 0.28,
                                                  )
                                                : const Color(0xFFCBD5E1)),
                                      borderRadius: BorderRadius.circular(999),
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
          const SizedBox(width: 10),
          // 우: 직관 리포트 (승요율 원형 도넛 게이지)
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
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
                final results = <String>[];
                for (final doc in docs) {
                  final d = doc.data();
                  final my = int.tryParse(d['myScore']?.toString() ?? '');
                  final opp = int.tryParse(
                    d['opponentScore']?.toString() ?? '',
                  );
                  if (my == null || opp == null) continue;
                  if (my > opp) {
                    wins++;
                    results.add('W');
                  } else if (my < opp) {
                    losses++;
                    results.add('L');
                  }
                }
                final decided = wins + losses;
                final rate = decided > 0 ? (wins / decided) : 0.0;
                final ratePct = (rate * 100).round();
                final badgeTitle = decided == 0
                    ? '첫 직관 대기'
                    : ratePct >= 65
                    ? '확신의 승요'
                    : ratePct >= 50
                    ? '기운 좋은 승요'
                    : '반등 직관러';
                final recent5 = results.length > 5
                    ? results.sublist(results.length - 5)
                    : results;

                return GestureDetector(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const IntutionTabBar()),
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: _elevatedCardDecoration(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              '직관 리포트',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              badgeTitle,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: context.readableColor(teamColor),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    decided > 0 ? '$wins승 $losses패' : '0승 0패',
                                    style: TextStyle(
                                      fontSize: 19,
                                      fontWeight: FontWeight.w900,
                                      color: context.textPrimary,
                                      letterSpacing: -0.5,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  if (recent5.isEmpty)
                                    Text(
                                      '티켓 기록하기',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        color: context.textSecondary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    )
                                  else
                                    Row(
                                      children: recent5.map((r) {
                                        final isWin = r == 'W';
                                        return Container(
                                          width: 16,
                                          height: 16,
                                          margin: const EdgeInsets.only(
                                            right: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: isWin
                                                ? teamColor
                                                : context.surfaceAltColor,
                                            borderRadius: BorderRadius.circular(
                                              5,
                                            ),
                                          ),
                                          alignment: Alignment.center,
                                          child: Text(
                                            r,
                                            style: TextStyle(
                                              color: isWin
                                                  ? Colors.white
                                                  : context.textSecondary,
                                              fontSize: 9,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                        );
                                      }).toList(),
                                    ),
                                ],
                              ),
                            ),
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
                                    width: 44,
                                    height: 44,
                                    child: CustomPaint(
                                      painter: _WinRateDonutPainter(
                                        ratio: animRatio,
                                        color: context.readableColor(teamColor),
                                        trackColor: context.borderColor,
                                      ),
                                      child: Center(
                                        child: Text(
                                          '$animPct%',
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w900,
                                            color: context.readableColor(
                                              teamColor,
                                            ),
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
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// ⑤ 인라인 떡밥 투표 + 썸네일 라운지 피드 카드
  Widget _buildEditorialLoungeCard(Color teamColor) {
    final totalVotes = _pollCountA + _pollCountB;
    final safeTotal = totalVotes.clamp(1, 999999);
    final pctA = ((_pollCountA / safeTotal) * 100).round();
    final pctB = ((_pollCountB / safeTotal) * 100).round();

    return Consumer<FeedProvider>(
      builder: (context, feedProvider, _) {
        final posts = feedProvider.posts.take(2).toList();
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: _elevatedCardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: teamColor.withValues(
                            alpha: context.isDarkMode ? 0.28 : 0.10,
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          Icons.chat_bubble_outline_rounded,
                          size: 13,
                          color: context.readableColor(teamColor),
                        ),
                      ),
                      const SizedBox(width: 7),
                      const Text(
                        '실시간 팬 라운지',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                  GestureDetector(
                    onTap: () => widget.onTabTab(1),
                    child: Text(
                      '라운지 가기 →',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: context.readableColor(teamColor),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // 인라인 오늘의 떡밥 투표 (시안 1:1 — 내부 박스 제거, 세로 풀폭 게이지 바)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      _stripEmoji(_pollQuestion),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: context.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _pollVotedIdx != null ? '$totalVotes명 참여' : '탭해서 투표',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: context.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 9),
              _inlinePollBtn(
                label: _stripEmoji(_pollOptA),
                pct: '$pctA%',
                ratio: pctA / 100.0,
                idx: 0,
                teamColor: teamColor,
              ),
              const SizedBox(height: 7),
              _inlinePollBtn(
                label: _stripEmoji(_pollOptB),
                pct: '$pctB%',
                ratio: pctB / 100.0,
                idx: 1,
                teamColor: teamColor,
              ),
              if (posts.isNotEmpty) const SizedBox(height: 12),
              for (int i = 0; i < posts.length; i++) ...[
                if (i > 0) const SizedBox(height: 7),
                GestureDetector(
                  onTap: () => widget.onTabTab(1),
                  child: Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: context.surfaceAltColor,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: context.borderColor),
                    ),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(11),
                          child: Container(
                            width: 44,
                            height: 44,
                            color: teamColor.withValues(
                              alpha: context.isDarkMode ? 0.22 : 0.1,
                            ),
                            child: posts[i].mediaUrls.isNotEmpty
                                ? Image.network(
                                    posts[i].mediaUrls.first,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => Icon(
                                      Icons.auto_stories_rounded,
                                      color: context.readableColor(teamColor),
                                      size: 20,
                                    ),
                                  )
                                : Icon(
                                    Icons.auto_stories_rounded,
                                    color: context.readableColor(teamColor),
                                    size: 20,
                                  ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                posts[i].text.isEmpty
                                    ? '${posts[i].userNickName}님의 직관 사진 기록'
                                    : posts[i].text.replaceAll('\n', ' '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                  color: context.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      posts[i].userNickName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600,
                                        color: context.textSecondary,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    ' · ',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      color: context.textMuted,
                                    ),
                                  ),
                                  const Icon(
                                    Icons.favorite_rounded,
                                    size: 11,
                                    color: Color(0xFFFB7185),
                                  ),
                                  const SizedBox(width: 2.5),
                                  Text(
                                    '${posts[i].likesCount}',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      color: context.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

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

  Widget _inlinePollBtn({
    required String label,
    required String pct,
    required double ratio,
    required int idx,
    required Color teamColor,
  }) {
    final voted = _pollVotedIdx != null;
    final active = _pollVotedIdx == idx;
    final isDark = context.isDarkMode;
    final barFill = active
        ? teamColor.withValues(alpha: isDark ? 0.30 : 0.14)
        : (isDark
              ? WHITE.withValues(alpha: 0.08)
              : const Color(0xFFE5E9F0).withValues(alpha: 0.85));
    return GestureDetector(
      onTap: () => _voteInlinePoll(idx),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(13),
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: voted
                ? (isDark ? context.surfaceAltColor : const Color(0xFFF6F8FB))
                : context.surfaceAltColor,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: active
                  ? context.readableColor(teamColor)
                  : Colors.transparent,
              width: active ? 1.3 : 1.0,
            ),
          ),
          child: Stack(
            children: [
              if (voted)
                Positioned.fill(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: AnimatedFractionallySizedBox(
                      duration: const Duration(milliseconds: 420),
                      curve: Curves.easeOutCubic,
                      widthFactor: ratio.clamp(0.0, 1.0),
                      child: Container(color: barFill),
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 10,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: active
                              ? context.readableColor(teamColor)
                              : context.textPrimary,
                        ),
                      ),
                    ),
                    if (voted) ...[
                      const SizedBox(width: 8),
                      Text(
                        pct,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          color: active
                              ? context.readableColor(teamColor)
                              : context.textPrimary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// ⑦ 같이 가는 직관 메이트 카드
  Widget _buildMeetupCard(Color teamColor) {
    return Consumer<MeetupProvider>(
      builder: (context, meetupProvider, _) {
        final list = meetupProvider.meetups.take(2).toList();
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: _elevatedCardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    '🤝 같이 가는 직관 메이트',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900),
                  ),
                  GestureDetector(
                    onTap: () => widget.onTabTab(3),
                    child: Text(
                      '메이트 보기 →',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: context.readableColor(teamColor),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (list.isEmpty)
                GestureDetector(
                  onTap: () => widget.onTabTab(3),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      color: context.surfaceAltColor,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: context.borderColor),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '함께 직관할 메이트를 먼저 모집해보세요!',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: context.textPrimary,
                          ),
                        ),
                        Text(
                          '모집하기 →',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: context.readableColor(teamColor),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                for (int i = 0; i < list.length; i++) ...[
                  if (i > 0) const SizedBox(height: 7),
                  GestureDetector(
                    onTap: () => widget.onTabTab(3),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: context.surfaceAltColor,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: context.borderColor),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    if (list[i].stadium.isNotEmpty)
                                      Container(
                                        margin: const EdgeInsets.only(right: 6),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 7,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: teamColor.withValues(
                                            alpha: context.isDarkMode
                                                ? 0.22
                                                : 0.1,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            6,
                                          ),
                                        ),
                                        child: Text(
                                          list[i].stadium,
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w900,
                                            color: context.readableColor(
                                              teamColor,
                                            ),
                                          ),
                                        ),
                                      ),
                                    Expanded(
                                      child: Text(
                                        list[i].title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w800,
                                          color: context.textPrimary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${list[i].gameDate} ${list[i].gameTime}',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    color: context.textSecondary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: context.cardColor,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: context
                                    .readableColor(teamColor)
                                    .withValues(alpha: 0.38),
                              ),
                            ),
                            child: Text(
                              '${list[i].participants.length} / ${list[i].maxParticipants}명',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                                color: context.readableColor(teamColor),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
            ],
          ),
        );
      },
    );
  }

  BoxDecoration _elevatedCardDecoration() {
    return BoxDecoration(
      color: context.cardColor,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: context.borderColor),
      boxShadow: context.isDarkMode
          ? null
          : [
              BoxShadow(
                color: const Color(0xFF0F172A).withValues(alpha: 0.035),
                blurRadius: 16,
                offset: const Offset(0, 5),
              ),
            ],
    );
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
