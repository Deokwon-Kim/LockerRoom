import 'dart:math' as math;

import 'package:badges/badges.dart' as badges;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lockerroom/bottom_tab_bar/intution_tab_bar.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/model/ranking_user_model.dart';
import 'package:lockerroom/model/schedule_model.dart';
import 'package:lockerroom/model/team_model.dart';
import 'package:lockerroom/page/intution_record/baseball_four_cut_studio_page.dart';
import 'package:lockerroom/page/intution_record/baseball_memo_book_list_page.dart';
import 'package:lockerroom/page/intution_record/ticket_book_page.dart';
import 'package:lockerroom/page/intution_record/ticker_camera_scan_page.dart';
import 'package:lockerroom/page/quiz/quiz_loby_page.dart';
import 'package:lockerroom/page/quiz/quiz_ranking_page.dart';
import 'package:lockerroom/provider/feed_provider.dart';
import 'package:lockerroom/provider/meetup_provider.dart';
import 'package:lockerroom/provider/notification_provider.dart';
import 'package:lockerroom/provider/quiz_ranking_provider.dart';
import 'package:lockerroom/provider/schdule_Provider.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:lockerroom/services/daily_routine_service.dart';
import 'package:lockerroom/utils/quiz_tier_utils.dart';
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

  // 홈 인라인 떡밥 투표 상태 (Firestore daily_polls 연동, 0/0 시작)
  static const _pollId = 'offseason_2026_1';
  static const _pollPrefKey = 'ilu_daily_poll_vote_$_pollId';
  String _pollQuestion = '비시즌 가장 기다려지는 건?';
  String _pollOptA = '🎟️ 개막전 직관';
  String _pollOptB = '👕 새 굿즈 장만';
  int _pollCountA = 0;
  int _pollCountB = 0;
  int? _pollVotedIdx;
  bool _pollSubmitting = false;

  DocumentReference<Map<String, dynamic>> get _pollDoc =>
      FirebaseFirestore.instance.collection('daily_polls').doc(_pollId);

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
      if (rankingProvider.overallRankings.isEmpty &&
          !rankingProvider.isLoading) {
        rankingProvider.fetchRankings();
      }
    });
  }

  Future<void> _loadInlinePoll() async {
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

  ScheduleModel? _findUpcomingGame(
    List<ScheduleModel> all,
    String teamSymple,
  ) {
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
                    decoration: const BoxDecoration(
                      color: Color(0xFFF6F8FB),
                      borderRadius: BorderRadius.vertical(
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
                          padding: const EdgeInsets.fromLTRB(15, 16, 15, 34),
                          children: [
                            // ① 화이트 티켓 스텁 매치 카드 (헤더와 세련된 대비)
                            _buildTicketMatchCard(
                              teamProvider,
                              selectedTeam,
                              teamColor,
                            ),
                            const SizedBox(height: 13),

                            // ② 프로그레스 바 포함 1분 루틴 카드
                            _buildRoutineCard(teamColor),
                            const SizedBox(height: 13),

                            // ③ 포토제닉 4열 크리에이티브 허브
                            _buildCreativeHub(),
                            const SizedBox(height: 13),

                            // ④ 입체 2열 벤토 (퀴즈 티어 게이지 × 직관 승요율 도넛)
                            _buildBentoRow(uid, teamColor),
                            const SizedBox(height: 13),

                            // ⑤ 미니 포디움 실시간 야잘알 Top 3
                            _buildMiniPodiumCard(teamProvider, teamColor),
                            const SizedBox(height: 13),

                            // ⑥ 인라인 떡밥 투표 + 썸네일 라운지 카드
                            _buildEditorialLoungeCard(teamColor),
                            const SizedBox(height: 13),

                            // ⑦ 직관 메이트 모집 카드
                            _buildMeetupCard(teamColor),
                            const SizedBox(height: 16),

                            // ⑧ 응원팀별 주요뉴스 (오피셜 · 고도화 필터)
                            TeamNewsSection(selectedTeam: selectedTeam),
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

        final badgeLabel = upcoming != null
            ? '● TODAY MATCH'
            : '⚾ RECENT ARCHIVE';
        final dateText = upcoming != null
            ? '${upcoming.dateTimeKst.month}.${upcoming.dateTimeKst.day} '
                  '${upcoming.dateTimeKst.hour.toString().padLeft(2, '0')}:'
                  '${upcoming.dateTimeKst.minute.toString().padLeft(2, '0')} · ${upcoming.stadium}'
            : lastGame != null
            ? '최근 ${lastGame.dateTimeKst.month}.${lastGame.dateTimeKst.day} · ${lastGame.stadium}'
            : team.stadium;

        return GestureDetector(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => upcoming != null
                  ? const IntutionTabBar()
                  : const QuizLobyPage(),
            ),
          ),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFE8EDF4)),
              boxShadow: [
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
                                    color: teamColor.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    badgeLabel,
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w900,
                                      color: teamColor,
                                    ),
                                  ),
                                ),
                                Flexible(
                                  child: Text(
                                    dateText,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF64748B),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                if (displayGame != null) ...[
                                  _miniLogoBox(
                                    awayTeamModel?.logoPath ?? team.logoPath,
                                  ),
                                  const SizedBox(width: 7),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${displayGame.awayTeam} vs ${displayGame.homeTeam}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w900,
                                            color: Color(0xFF111827),
                                            letterSpacing: -0.3,
                                          ),
                                        ),
                                        if (upcoming == null)
                                          const Text(
                                            '비시즌엔 퀴즈·다이어리로 승요 준비!',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: Color(0xFF64748B),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  if (homeTeamModel != null && upcoming != null)
                                    Padding(
                                      padding: const EdgeInsets.only(right: 8),
                                      child: _miniLogoBox(
                                        homeTeamModel.logoPath,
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
                                          style: const TextStyle(
                                            fontSize: 14.5,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                        const Text(
                                          '비시즌엔 퀴즈·다이어리로 승요 준비!',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: Color(0xFF64748B),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 7,
                                  ),
                                  decoration: BoxDecoration(
                                    color: teamColor,
                                    borderRadius: BorderRadius.circular(999),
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
                                    upcoming != null ? '직관 기록 →' : '퀴즈 풀기 →',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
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

  /// ② 프로그레스 바 포함 오늘의 1분 루틴 카드
  Widget _buildRoutineCard(Color teamColor) {
    return ListenableBuilder(
      listenable: _routineService,
      builder: (context, _) {
        final done = _routineService.completedCount;
        final ratio = done / 3.0;
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: _elevatedCardDecoration(),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    '✨ 오늘의 ILU 1분 루틴',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.3,
                    ),
                  ),
                  Row(
                    children: [
                      if (_routineService.specialPassCount > 0)
                        Container(
                          margin: const EdgeInsets.only(right: 6),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF3C7),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'SPECIAL 패스 ${_routineService.specialPassCount}',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFFB45309),
                            ),
                          ),
                        ),
                      Text(
                        '$done / 3 완료',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w900,
                          color: teamColor,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 9),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: SizedBox(
                  height: 6,
                  child: Stack(
                    children: [
                      Container(color: const Color(0xFFF1F5F9)),
                      AnimatedFractionallySizedBox(
                        duration: const Duration(milliseconds: 260),
                        curve: Curves.easeOutCubic,
                        widthFactor: ratio.clamp(0.0, 1.0),
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                teamColor,
                                Color.lerp(
                                  teamColor,
                                  const Color(0xFFF59E0B),
                                  0.4,
                                )!,
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _routineChip(
                      label: '퀴즈 1판',
                      done: _routineService.quizDone,
                      teamColor: teamColor,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const QuizLobyPage()),
                      ),
                    ),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: _routineChip(
                      label: '라운지 투표',
                      done: _routineService.loungeDone,
                      teamColor: teamColor,
                      onTap: () => widget.onTabTab(1),
                    ),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: _routineChip(
                      label: '다이어리',
                      done: _routineService.studioDone,
                      teamColor: teamColor,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const BaseballMemoBookListPage(),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _routineChip({
    required String label,
    required bool done,
    required Color teamColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color: done
              ? teamColor.withValues(alpha: 0.09)
              : const Color(0xFFFAFBFD),
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
            color: done
                ? teamColor.withValues(alpha: 0.38)
                : const Color(0xFFE8EDF4),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: done ? teamColor : Colors.transparent,
                border: Border.all(
                  color: done ? teamColor : const Color(0xFFCBD5E1),
                  width: 1.5,
                ),
              ),
              child: done
                  ? const Icon(Icons.check, size: 10, color: Colors.white)
                  : null,
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: done ? teamColor : const Color(0xFF334155),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// ③ 포토제닉 4열 크리에이티브 허브 (커스텀 파스텔 벡터 아이콘 타일)
  Widget _buildCreativeHub() {
    final items = [
      (
        icon: Icons.menu_book_rounded,
        iconColor: const Color(0xFFCA8A04),
        bg: const Color(0xFFFEF9C3),
        title: '다이어리',
        sub: '직관 노트',
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const BaseballMemoBookListPage()),
        ),
      ),
      (
        icon: Icons.grid_view_rounded,
        iconColor: const Color(0xFF9333EA),
        bg: const Color(0xFFF3E8FF),
        title: '야구네컷',
        sub: '네컷 촬영',
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const BaseballFourCutStudioPage()),
        ),
      ),
      (
        icon: Icons.photo_library_rounded,
        iconColor: const Color(0xFFE11D48),
        bg: const Color(0xFFFFE4E6),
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
        icon: Icons.confirmation_number_rounded,
        iconColor: const Color(0xFF2563EB),
        bg: const Color(0xFFDBEAFE),
        title: '티켓스캔',
        sub: '원탭 기록',
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const TickerCameraScanPage()),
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
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE8EDF4)),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0F172A).withValues(alpha: 0.035),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: item.bg,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(item.icon, color: item.iconColor, size: 21),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.title,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    item.sub,
                    style: const TextStyle(
                      fontSize: 9.5,
                      color: Color(0xFF64748B),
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
                final score = me?.score ?? 0;
                final progress = QuizTierUtils.getTierProgress(score);
                final rankText = me != null ? '종합 ${me.rank}위' : '랭킹 도전 중';
                final nextHint = progress.nextTier.isNotEmpty
                    ? '${progress.nextTier}까지 ${progress.remainingScore}P'
                    : '최고 티어 달성!';

                return GestureDetector(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const QuizLobyPage()),
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          teamColor.withValues(alpha: 0.08),
                          Colors.white,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: teamColor.withValues(alpha: 0.22),
                        width: 1.2,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              '야잘알 퀴즈',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2.5,
                              ),
                              decoration: BoxDecoration(
                                color: teamColor,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                progress.currentTier,
                                style: const TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          '${score}P',
                          style: const TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF0F172A),
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$rankText · $nextHint',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 10.5,
                            color: Color(0xFF64748B),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: progress.progress.clamp(0.05, 1.0),
                            minHeight: 5,
                            backgroundColor: const Color(
                              0xFF0F172A,
                            ).withValues(alpha: 0.08),
                            valueColor: AlwaysStoppedAnimation(teamColor),
                          ),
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
                                color: teamColor,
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
                                    style: const TextStyle(
                                      fontSize: 19,
                                      fontWeight: FontWeight.w900,
                                      color: Color(0xFF0F172A),
                                      letterSpacing: -0.5,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  if (recent5.isEmpty)
                                    const Text(
                                      '티켓 기록하기',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        color: Color(0xFF64748B),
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
                                                : const Color(0xFFCBD5E1),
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
                                                  : const Color(0xFF475569),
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
                            SizedBox(
                              width: 44,
                              height: 44,
                              child: CustomPaint(
                                painter: _WinRateDonutPainter(
                                  ratio: rate,
                                  color: teamColor,
                                ),
                                child: Center(
                                  child: Text(
                                    '$ratePct%',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w900,
                                      color: teamColor,
                                    ),
                                  ),
                                ),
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

  /// ⑤ 실시간 야잘알 Top 3 미니 포디움 (2위 - 1위 중앙 강조 - 3위)
  Widget _buildMiniPodiumCard(TeamProvider teamProvider, Color teamColor) {
    return Consumer<QuizRankingProvider>(
      builder: (context, rankingProvider, _) {
        final top3 = rankingProvider.overallRankings.take(3).toList();
        return GestureDetector(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const QuizRankingPage()),
          ),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: _elevatedCardDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      '👑 실시간 야잘알 Top 3',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      '전체 랭킹 →',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: teamColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 11),
                if (top3.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10),
                    child: Text(
                      '이번 시즌 랭킹을 불러오는 중입니다...',
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFF64748B),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  )
                else
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (top3.length > 1)
                        Expanded(
                          flex: 10,
                          child: _podiumSlot(
                            user: top3[1],
                            rankLabel: '2위',
                            isFirst: false,
                            teamProvider: teamProvider,
                            teamColor: teamColor,
                          ),
                        ),
                      if (top3.length > 1) const SizedBox(width: 8),
                      Expanded(
                        flex: 11,
                        child: _podiumSlot(
                          user: top3[0],
                          rankLabel: '👑',
                          isFirst: true,
                          teamProvider: teamProvider,
                          teamColor: teamColor,
                        ),
                      ),
                      if (top3.length > 2) const SizedBox(width: 8),
                      if (top3.length > 2)
                        Expanded(
                          flex: 10,
                          child: _podiumSlot(
                            user: top3[2],
                            rankLabel: '3위',
                            isFirst: false,
                            teamProvider: teamProvider,
                            teamColor: teamColor,
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _podiumSlot({
    required RankingUserModel user,
    required String rankLabel,
    required bool isFirst,
    required TeamProvider teamProvider,
    required Color teamColor,
  }) {
    final userTeam = user.teamName != null
        ? teamProvider.findTeamByName(user.teamName!)
        : null;
    return Container(
      padding: EdgeInsets.fromLTRB(6, isFirst ? 12 : 9, 6, 10),
      decoration: BoxDecoration(
        gradient: isFirst
            ? const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFFFFBEB), Colors.white],
              )
            : null,
        color: isFirst ? null : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: isFirst ? const Color(0xFFFCD34D) : const Color(0xFFE8EDF4),
          width: isFirst ? 1.5 : 1,
        ),
        boxShadow: isFirst
            ? [
                BoxShadow(
                  color: const Color(0xFFF59E0B).withValues(alpha: 0.14),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Column(
        children: [
          Text(
            rankLabel,
            style: TextStyle(
              fontSize: isFirst ? 14 : 11,
              fontWeight: FontWeight.w900,
              color: const Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 4),
          Container(
            width: isFirst ? 36 : 30,
            height: isFirst ? 36 : 30,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(
                color: isFirst
                    ? const Color(0xFFF59E0B)
                    : const Color(0xFFE2E8F0),
                width: 1.5,
              ),
            ),
            child: userTeam != null
                ? Image.asset(userTeam.logoPath, fit: BoxFit.contain)
                : Icon(Icons.person_rounded, size: 16, color: teamColor),
          ),
          const SizedBox(height: 5),
          Text(
            user.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${user.score}P',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w900,
              color: teamColor,
            ),
          ),
        ],
      ),
    );
  }

  /// ⑥ 인라인 떡밥 투표 + 썸네일 라운지 피드 카드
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
                  const Text(
                    '💬 실시간 팬 라운지',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900),
                  ),
                  GestureDetector(
                    onTap: () => widget.onTabTab(1),
                    child: Text(
                      '라운지 가기 →',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: teamColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // 인라인 오늘의 떡밥 투표
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [teamColor.withValues(alpha: 0.08), Colors.white],
                  ),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: teamColor.withValues(alpha: 0.22)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            '⚾ $_pollQuestion',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _pollVotedIdx != null
                              ? '$totalVotes명 참여'
                              : '탭해서 투표',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: teamColor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _inlinePollBtn(
                            label: _pollOptA,
                            pct: '$pctA%',
                            idx: 0,
                            teamColor: teamColor,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: _inlinePollBtn(
                            label: _pollOptB,
                            pct: '$pctB%',
                            idx: 1,
                            teamColor: teamColor,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (posts.isNotEmpty) const SizedBox(height: 10),
              for (int i = 0; i < posts.length; i++) ...[
                if (i > 0) const SizedBox(height: 7),
                GestureDetector(
                  onTap: () => widget.onTabTab(1),
                  child: Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFAFBFD),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE8EDF4)),
                    ),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(11),
                          child: Container(
                            width: 44,
                            height: 44,
                            color: teamColor.withValues(alpha: 0.1),
                            child: posts[i].mediaUrls.isNotEmpty
                                ? Image.network(
                                    posts[i].mediaUrls.first,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => Icon(
                                      Icons.auto_stories_rounded,
                                      color: teamColor,
                                      size: 20,
                                    ),
                                  )
                                : Icon(
                                    Icons.auto_stories_rounded,
                                    color: teamColor,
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
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${posts[i].userNickName} · ❤️ ${posts[i].likesCount}',
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF64748B),
                                ),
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

  Widget _inlinePollBtn({
    required String label,
    required String pct,
    required int idx,
    required Color teamColor,
  }) {
    final voted = _pollVotedIdx != null;
    final active = _pollVotedIdx == idx;
    return GestureDetector(
      onTap: () => _voteInlinePoll(idx),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
        decoration: BoxDecoration(
          color: active ? teamColor : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: active ? teamColor : const Color(0xFFE2E8F0),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: active ? Colors.white : const Color(0xFF334155),
                ),
              ),
            ),
            if (voted) ...[
              const SizedBox(width: 4),
              Text(
                pct,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w900,
                  color: active ? Colors.white : teamColor,
                ),
              ),
            ],
          ],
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
                        color: teamColor,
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
                      color: const Color(0xFFFAFBFD),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE8EDF4)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          '함께 직관할 메이트를 먼저 모집해보세요!',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '모집하기 →',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: teamColor,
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
                        color: const Color(0xFFFAFBFD),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFE8EDF4)),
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
                                            alpha: 0.1,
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
                                            color: teamColor,
                                          ),
                                        ),
                                      ),
                                    Expanded(
                                      child: Text(
                                        list[i].title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${list[i].gameDate} ${list[i].gameTime}',
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    color: Color(0xFF64748B),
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
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: teamColor.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Text(
                              '${list[i].participants.length} / ${list[i].maxParticipants}명',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                                color: teamColor,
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
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: const Color(0xFFE8EDF4)),
      boxShadow: [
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

  const _WinRateDonutPainter({required this.ratio, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - 6) / 2;

    final trackPaint = Paint()
      ..color = const Color(0xFFE2E8F0)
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
