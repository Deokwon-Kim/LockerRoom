import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lockerroom/bottom_tab_bar/bottom_tab_bar.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/const/firestore_constants.dart';
import 'package:lockerroom/model/quiz_question_model.dart';
import 'package:lockerroom/model/quiz_result_model.dart';
import 'package:lockerroom/page/quiz/quiz_data.dart';
import 'package:lockerroom/page/quiz/team_mock_exam_page.dart';
import 'package:lockerroom/page/quiz/quiz_play_page.dart';
import 'package:lockerroom/model/quiz_trophy_model.dart';
import 'package:lockerroom/widgets/rookie_call_up_overlay.dart';
import 'package:lockerroom/provider/badge_provider.dart';
import 'package:lockerroom/provider/profile_provider.dart';
import 'package:lockerroom/provider/quiz_provider.dart';
import 'package:lockerroom/provider/quiz_ranking_provider.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:lockerroom/provider/user_provider.dart';
import 'package:lockerroom/services/quiz_remote_service.dart';
import 'package:lockerroom/utils/quiz_season_utils.dart';
import 'package:lockerroom/utils/quiz_mission_utils.dart';
import 'package:lockerroom/utils/quiz_tier_utils.dart';
import 'package:lockerroom/widgets/champion_overlay.dart';
import 'package:lockerroom/widgets/season_result_overlay.dart';
import 'package:lockerroom/widgets/season_start_overlay.dart';
import 'package:lockerroom/widgets/team_battle_dialog.dart';
import 'package:lockerroom/widgets/team_champion_badges.dart';
import 'package:lockerroom/widgets/team_champion_overlay.dart';
import 'package:lockerroom/widgets/tier_up_overlay.dart';
import 'package:lockerroom/widgets/ilu_user_avatar.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lockerroom/widgets/liquid_glass_ui.dart';

class QuizLobyPage extends StatefulWidget {
  final bool isBottomBarVisible;
  const QuizLobyPage({super.key, this.isBottomBarVisible = true});

  @override
  State<QuizLobyPage> createState() => _QuizLobyPageState();
}

class _QuizLobyPageState extends State<QuizLobyPage> {
  SharedPreferences? _prefs;
  QuizMode _selectedMode = QuizMode.normal;
  String _selectedDifficulty = 'all';

  // 티어 승급 오버레이 상태
  bool _showTierUpOverlay = false;
  String _oldTier = "";
  String _newTier = "";

  // 타격왕/구단 챔피언 시상식 오버레이 미리보기 ON/OFF 상태 (디버그/개발자 전용)
  bool _ceremonyPreviewEnabled = false;
  bool _teamChampionPreviewEnabled = false;
  bool _useTestQuizCollection = FirestoreConstants.useTestCollections;

  // 루키 온보딩 & 오늘의 1구 승부 상태
  bool _dailyOnePitchDone = false;
  bool _rookieOnePitchEverDone = false;
  int? _dailyOnePitchPicked;
  bool _rookiePracticeDone = false;
  bool _rookieCallUpShown = false;
  bool _showCallUpOverlay = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      await FirestoreConstants.loadTestCollectionMode();
      _prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      if (_useTestQuizCollection != FirestoreConstants.useTestCollections) {
        setState(() {
          _useTestQuizCollection = FirestoreConstants.useTestCollections;
        });
      }
      final rankProvider = context.read<QuizRankingProvider>();
      final currentSeasonId = QuizSeasonUtils.getCurrentSeasonId();

      // 0. 현재 시즌 로컬 캐시 즉시 로드 (새 시즌이면 PROSPECT / 0P / -)
      await rankProvider.loadMyOverallFromLocal(currentSeasonId);

      // 1. 기본 데이터 로드
      if (!mounted) return;
      QuizRemoteService.instance.syncRemoteQuestions();
      await context.read<QuizProvider>().fetchMyHistory();
      if (!mounted) return;
      await _syncRookieOnboardingState();
      if (!mounted) return;
      context.read<UserProvider>().loadNickname();

      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null) {
        context.read<ProfileProvider>().subscribeMyProfileImage(uid);
      }

      // 2. 지난 시즌 결과 오버레이 확인 (필요한 경우에만 지난 시즌 랭킹 로드)
      final lastResultShownSeason = _prefs?.getString(
        'last_result_shown_season',
      );
      final prevSeasonId = QuizSeasonUtils.getPreviousSeasonId();
      final bool inTransitionWindow =
          QuizSeasonUtils.isWithinSeasonTransitionWindow();
      final bool needShowResultOverlay =
          inTransitionWindow &&
          prevSeasonId != null &&
          lastResultShownSeason != currentSeasonId;

      if (needShowResultOverlay) {
        // 지난 시즌 결과 오버레이 표시를 위해 지난 시즌 랭킹 로드
        await rankProvider.setSeason(prevSeasonId);
        if (mounted) {
          await _checkAndShowSeasonResultOverlay();
        }
      }

      // 3. 현재 시즌으로 복귀/설정 및 랭킹 데이터 최신화
      if (mounted) {
        if (rankProvider.selectedSeason != currentSeasonId) {
          await rankProvider.setSeason(currentSeasonId);
        } else {
          await rankProvider.fetchRankings(true);
        }
        await rankProvider.loadDefendingBattingKing();
      }

      // 4. 새 시즌 시작 오버레이 실행 (현재 시즌 기준)
      if (mounted) {
        await _checkAndShowSeasonStartOverlay();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode =
        MediaQuery.of(context).platformBrightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDarkMode ? const Color(0xFF0F172A) : BACKGROUND_COLOR,
      body: Stack(
        children: [
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 10),
                        // 1️⃣ 상단 프로필 + LIVE 시즌 배지 행
                        _buildTopHeader(),
                        const SizedBox(height: 14),

                        // 2️⃣ 구단 컬러 그라데이션 히어로 카드 (티어 + 시즌 D-Day 통합)
                        _buildHeroTierCard(),
                        const SizedBox(height: 14),

                        // 2.5️⃣ 오늘의 1구 승부 & 대타 구원 등판
                        _buildDailyOnePitchCard(isDarkMode),
                        const SizedBox(height: 10),
                        _buildTeamRescueStrip(isDarkMode),
                        const SizedBox(height: 14),

                        // 3️⃣ 순백 에디토리얼 기록 요약 Bento 카드
                        _buildSeasonCard(),
                        const SizedBox(height: 14),

                        // 4️⃣ 루키 1군 콜업 미션(졸업 전) 또는 오늘의 미션 카드(졸업 후)
                        if (_isRookieUser(context.watch<QuizProvider>()))
                          _buildRookieCallUpMissionCard(isDarkMode)
                        else
                          _buildMissionSection(),

                        // 🛠️ 타격왕/구단 챔피언/뱃지·리본·칭호·트로피/테스트 모드 ON/OFF 스위치 (개발자 계정 전용)
                        if (QuizRankingProvider.isDevPreviewAccount) ...[
                          const SizedBox(height: 14),
                          _buildRewardsMasterPreviewToggle(isDarkMode),
                          const SizedBox(height: 8),
                          _buildCeremonyPreviewToggle(isDarkMode),
                          _buildTeamChampionPreviewToggle(isDarkMode),
                          const SizedBox(height: 8),
                          _buildTestCollectionToggle(isDarkMode),
                        ],
                        if (kDebugMode) ...[
                          const SizedBox(height: 8),
                          _buildDebugSeasonAndTierCard(isDarkMode),
                        ],
                      ],
                    ),
                  ),
                ),
                // 5️⃣ 하단 고정 도전하기 CTA 버튼
                _buildFixedPlayButton(),
              ],
            ),
          ),

          // 5. 티어 상승 오버레이 — SafeArea 바깥에서 풀스크린으로 표시
          if (_showTierUpOverlay)
            Positioned.fill(
              child: TierUpOverlay(
                oldTier: _oldTier,
                newTier: _newTier,
                onDismiss: () {
                  setState(() {
                    _showTierUpOverlay = false;
                  });
                },
              ),
            ),

          // 6. 루키 1군 콜업 축하 오버레이
          if (_showCallUpOverlay)
            Positioned.fill(
              child: RookieCallUpOverlay(
                teamName:
                    context.read<TeamProvider>().selectedTeam?.name ?? '우리 팀',
                teamColor:
                    context.read<TeamProvider>().selectedTeam?.color ?? BUTTON,
                onDismiss: () {
                  setState(() {
                    _showCallUpOverlay = false;
                    if (_selectedMode == QuizMode.practice) {
                      _selectedMode = QuizMode.normal;
                    }
                  });
                },
              ),
            ),
        ],
      ),
    );
  }

  // 1️⃣ 상단 헤더 (뒤로가기 + 프로필 + LIVE 시즌 배지)
  Widget _buildTopHeader() {
    final currentSeasonId = QuizSeasonUtils.getCurrentSeasonId();
    final seasonLabel = QuizSeasonUtils.getSeasonLabel(currentSeasonId);
    return Consumer<UserProvider>(
      builder: (context, up, child) {
        final profileProvider = Provider.of<ProfileProvider>(context);
        final teamProvider = context.read<TeamProvider>();
        final isDarkMode =
            MediaQuery.of(context).platformBrightness == Brightness.dark;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 0, 16, 0),
              child: Row(
                children: [
                  // 뒤로가기 버튼
                  IconButton(
                    icon: Icon(
                      Icons.arrow_back_ios_new,
                      color: isDarkMode ? WHITE : BUTTON,
                      size: 19,
                    ),
                    onPressed: () => Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(
                        settings: const RouteSettings(name: '홈_메인'),
                        builder: (context) => BottomTabBar(),
                      ),
                      (route) => false,
                    ),
                  ),
                  // 프로필 사진
                  CircleAvatar(
                    backgroundColor: GRAYSCALE_LABEL_200,
                    radius: 19,
                    backgroundImage: profileProvider.image != null
                        ? FileImage(profileProvider.image!)
                        : (profileProvider.imageUrl != null
                              ? NetworkImage(profileProvider.imageUrl!)
                              : null),
                    child:
                        (profileProvider.image == null &&
                            profileProvider.imageUrl == null)
                        ? IluInitialAvatar(name: up.nickname ?? '야구팬', size: 36)
                        : null,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          up.nickname ?? '야구팬',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: isDarkMode ? WHITE : BUTTON,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          teamProvider.selectedTeam?.name ?? 'ILU 팬',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: isDarkMode
                                ? Colors.white70
                                : (teamProvider.selectedTeam?.color ?? BUTTON),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: isDarkMode ? const Color(0xFF1E293B) : WHITE,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: isDarkMode
                            ? Colors.white12
                            : GRAYSCALE_LABEL_100,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(
                            color: Color(0xFF10B981),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          '$seasonLabel · LIVE',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: isDarkMode ? WHITE : BUTTON,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Consumer<QuizRankingProvider>(
              builder: (context, qrp, _) {
                final kingTitle = qrp.myDisplayKingTitle;
                final teamChampTitle = qrp.defendingTeamChampionTitle;
                final showKing = kingTitle != null;
                final showTeam =
                    qrp.isDefendingChampionTeam(
                      teamProvider.selectedTeam?.name,
                    ) &&
                    teamChampTitle != null;
                if (!showKing && !showTeam) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (showKing)
                        BattingKingTitlePill(label: kingTitle, fontSize: 10),
                      if (showTeam)
                        TeamFanTitlePill(
                          label: teamChampTitle,
                          teamColor: teamProvider.selectedTeam?.color ?? BUTTON,
                        ),
                    ],
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }

  // 3️⃣ 순백 에디토리얼 내 타격 리포트 Bento 카드 (타율 중심 개편)
  Widget _buildSeasonCard() {
    final isDarkMode =
        MediaQuery.of(context).platformBrightness == Brightness.dark;
    final quizProvider = context.watch<QuizProvider>();
    final history = quizProvider.myHistory;
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;

    return Consumer<QuizRankingProvider>(
      builder: (context, qrp, child) {
        final myScore = currentUserId != null
            ? qrp.getOverallScore(currentUserId)
            : 0;
        final myRank = currentUserId != null
            ? qrp.getOverallRank(currentUserId)
            : 0;
        final bestCombo = history.fold<int>(0, (m, r) {
          final c = r.boxScore?.maxCombo ?? 0;
          return c > m ? c : m;
        });

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDarkMode ? const Color(0xFF151E32) : WHITE,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isDarkMode ? Colors.white10 : GRAYSCALE_LABEL_100,
              ),
              boxShadow: [
                BoxShadow(
                  color: BLACK.withValues(alpha: isDarkMode ? 0.25 : 0.035),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '내 시즌 리포트',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        fontFamily: 'Pretendard',
                        color: isDarkMode ? WHITE : BUTTON,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: myRank > 0
                            ? GREEN_SUCCESS_SURFACE_5
                            : YELLOW_INFO_SURFACE_5,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: myRank > 0
                              ? GREEN_SUCCESS_BORDER_10
                              : YELLOW_INFO_BORDER_10,
                        ),
                      ),
                      child: Text(
                        myRank > 0 ? '시즌 $myRank위' : '총 ${history.length}경기',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: myRank > 0
                              ? GREEN_SUCCESS_TEXT_50
                              : YELLOW_INFO_TEXT_50,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isDarkMode
                              ? Colors.white.withValues(alpha: 0.04)
                              : BACKGROUND_COLOR,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isDarkMode
                                ? Colors.white10
                                : GRAYSCALE_LABEL_100,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '시즌 포인트',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: isDarkMode
                                    ? Colors.white54
                                    : GRAYSCALE_LABEL_600,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${myScore}P',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                fontFamily: 'Pretendard',
                                color: ACCENT_CORAL,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isDarkMode
                              ? Colors.white.withValues(alpha: 0.04)
                              : BACKGROUND_COLOR,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isDarkMode
                                ? Colors.white10
                                : GRAYSCALE_LABEL_100,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '최고 콤보 · 총 ${history.length}경기',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: isDarkMode
                                    ? Colors.white54
                                    : GRAYSCALE_LABEL_600,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              history.isNotEmpty
                                  ? '🔥 $bestCombo콤보'
                                  : '첫 도전 대기',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w900,
                                fontFamily: 'Pretendard',
                                color: isDarkMode ? WHITE : BUTTON,
                              ),
                            ),
                          ],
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
    );
  }

  // 3️⃣ 구단 컬러 그라데이션 히어로 카드 (시안 v3)
  Widget _buildHeroTierCard() {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    final teamProvider = context.read<TeamProvider>();
    final teamColor = teamProvider.selectedTeam?.color ?? BUTTON;
    final daysLeft = QuizSeasonUtils.getSeasonRemainingDays();
    final dDayText = daysLeft == 0 ? '오늘 마감' : '종료 D-$daysLeft';

    return Consumer<QuizRankingProvider>(
      builder: (context, qrp, child) {
        final rank = currentUserId != null
            ? qrp.getOverallRank(currentUserId)
            : 0;
        final myScore = currentUserId != null
            ? qrp.getOverallScore(currentUserId)
            : 0;
        final tierProgress = QuizTierUtils.getTierProgress(myScore);
        final tierName = QuizTierUtils.getTierName(myScore);

        final emblemPath = QuizTierUtils.getTierEmblem(tierName);
        final totalParticipants = qrp.rankings.length;

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: teamColor,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: teamColor.withValues(alpha: 0.28),
                  blurRadius: 22,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (qrp.isDefendingChampionTeam(
                      teamProvider.selectedTeam?.name,
                    ) &&
                    qrp.defendingKingSeasonId != null) ...[
                  DefendingTeamRibbonBanner(
                    teamName: teamProvider.selectedTeam?.name ?? '내 구단',
                    seasonChipText:
                        '${QuizSeasonUtils.getSeasonShortCode(qrp.defendingKingSeasonId!)} 우승',
                    teamColor: teamColor,
                  ),
                  const SizedBox(height: 12),
                ],
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Image.asset(emblemPath, width: 16, height: 16),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                'MY TIER · ${tierName.toUpperCase()}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        dDayText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFFFFD875),
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tierName.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                              fontFamily: 'Pretendard',
                              letterSpacing: -0.5,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            rank > 0
                                ? '종합 $rank위 · $totalParticipants명 도전 중'
                                : '$totalParticipants명이 시즌 도전 중',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.white.withValues(alpha: 0.78),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '${myScore}P',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFFFFD875),
                        fontFamily: 'Pretendard',
                      ),
                    ),
                  ],
                ),
                if (qrp.isDefendingBattingKing) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.fromLTRB(5, 4, 10, 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF59E0B).withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: const Color(0xFFFDE68A).withValues(alpha: 0.6),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 16,
                          height: 16,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: const Color(0xFF06070B),
                            border: Border.all(
                              color: const Color(0xFFFDE68A),
                              width: 0.8,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Image.asset(
                            'assets/images/batting_king_trophy.jpg',
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Flexible(
                          child: Text(
                            '디펜딩 타격왕 특전 · 비디오 판독 찬스 +1회 활성',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Color(0xFFFEF3C7),
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Stack(
                  children: [
                    Container(
                      height: 7,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    FractionallySizedBox(
                      widthFactor: tierProgress.progress.clamp(0.05, 1.0),
                      child: Container(
                        height: 7,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFB04D),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      tierProgress.nextTier.isNotEmpty
                          ? '다음 등급 ${tierProgress.nextTier}까지'
                          : '최고 등급 LEGEND 달성',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: Colors.white.withValues(alpha: 0.8),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        tierProgress.remainingScore > 0
                            ? '${tierProgress.nextTier}까지 ${tierProgress.remainingScore}P 남음'
                            : '최고 등급 달성!',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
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
    );
  }

  void _launchQuizCategory(String category) {
    final mode = _selectedMode;
    if (category == '응원가') {
      _showCheerSongDialog(mode);
      return;
    }
    showDialog(
      context: context,
      builder: (context) => TeamBattleDialog(
        onStart: () {
          Navigator.push(
            this.context,
            MaterialPageRoute(
              settings: const RouteSettings(name: '퀴즈_플레이'),
              builder: (context) => QuizPlayPage(
                category: category,
                mode: mode,
                difficulty: mode == QuizMode.threeOut
                    ? 'all'
                    : _selectedDifficulty,
              ),
            ),
          );
        },
      ),
    );
  }

  void _showCheerSongDialog(QuizMode mode) {
    final isDarkMode =
        MediaQuery.of(context).platformBrightness == Brightness.dark;
    final teamColor =
        context.read<TeamProvider>().selectedTeam?.color ?? BUTTON;
    final modeLabel = mode == QuizMode.threeOut
        ? '🔥 3아웃 서바이벌'
        : 'CLASSIC 10문제';
    String selectedSubCategory = '응원가(인트로)';

    showDialog(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (dialogCtx, setDialogState) {
            final isIntro = selectedSubCategory == '응원가(인트로)';
            return Dialog(
              backgroundColor: Colors.transparent,
              insetPadding: const EdgeInsets.symmetric(horizontal: 22),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(26),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // 구단 컬러 상단 헤더
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
                      decoration: BoxDecoration(color: teamColor),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: const Text(
                                  '🎵 응원가 퀴즈',
                                  style: TextStyle(
                                    color: WHITE,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.25),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  modeLabel,
                                  style: const TextStyle(
                                    color: Color(0xFFFFD875),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            '어떤 방식으로 도전할까요?',
                            style: TextStyle(
                              color: WHITE,
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              fontFamily: 'Pretendard',
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '선택한 경기 모드로 즉시 타석에 입장합니다.',
                            style: TextStyle(
                              color: WHITE.withValues(alpha: 0.82),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // 본문: 인트로 vs 가사 선택 타일 + 액션
                    Container(
                      color: isDarkMode
                          ? const Color(0xFF0F172A)
                          : BACKGROUND_COLOR,
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildCheerSongOptionTile(
                            emoji: '🎵',
                            title: '응원가 인트로',
                            tag: '음원 재생',
                            subtitle: '1~5초 전주를 듣고 팀·선수 맞히기',
                            tintBg: const Color(0xFFFFF7ED),
                            tagFg: const Color(0xFFC2410C),
                            isSelected: isIntro,
                            isDarkMode: isDarkMode,
                            accentColor: teamColor,
                            onTap: () => setDialogState(
                              () => selectedSubCategory = '응원가(인트로)',
                            ),
                          ),
                          const SizedBox(height: 10),
                          _buildCheerSongOptionTile(
                            emoji: '📝',
                            title: '응원가 가사',
                            tag: '빈칸 추론',
                            subtitle: '가사 빈칸에 들어갈 핵심 구절 맞히기',
                            tintBg: const Color(0xFFEFF6FF),
                            tagFg: const Color(0xFF1D4ED8),
                            isSelected: !isIntro,
                            isDarkMode: isDarkMode,
                            accentColor: teamColor,
                            onTap: () => setDialogState(
                              () => selectedSubCategory = '응원가(가사)',
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                flex: 1,
                                child: SizedBox(
                                  height: 46,
                                  child: OutlinedButton(
                                    onPressed: () => Navigator.pop(dialogCtx),
                                    style: OutlinedButton.styleFrom(
                                      backgroundColor: isDarkMode
                                          ? const Color(0xFF151E32)
                                          : WHITE,
                                      foregroundColor: isDarkMode
                                          ? Colors.white70
                                          : GRAYSCALE_LABEL_600,
                                      side: BorderSide(
                                        color: isDarkMode
                                            ? Colors.white12
                                            : GRAYSCALE_LABEL_200,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                    ),
                                    child: const Text(
                                      '취소',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 9),
                              Expanded(
                                flex: 2,
                                child: SizedBox(
                                  height: 46,
                                  child: ElevatedButton(
                                    onPressed: () {
                                      Navigator.pop(dialogCtx);
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          settings: const RouteSettings(
                                            name: '퀴즈_플레이',
                                          ),
                                          builder: (_) => QuizPlayPage(
                                            category: selectedSubCategory,
                                            mode: mode,
                                            difficulty:
                                                mode == QuizMode.threeOut
                                                ? 'all'
                                                : _selectedDifficulty,
                                          ),
                                        ),
                                      );
                                    },
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: teamColor,
                                      foregroundColor: WHITE,
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                    ),
                                    child: Text(
                                      isIntro ? '인트로 시작하기 ⚾' : '가사 시작하기 ⚾',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontFamily: 'Pretendard',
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
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildCheerSongOptionTile({
    required String emoji,
    required String title,
    required String tag,
    required String subtitle,
    required Color tintBg,
    required Color tagFg,
    required bool isSelected,
    required bool isDarkMode,
    required Color accentColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDarkMode ? const Color(0xFF151E32) : WHITE,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isSelected
                ? accentColor
                : (isDarkMode ? Colors.white12 : GRAYSCALE_LABEL_100),
            width: isSelected ? 1.8 : 1.0,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: accentColor.withValues(alpha: 0.12),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: isDarkMode ? Colors.white10 : tintBg,
                borderRadius: BorderRadius.circular(13),
              ),
              alignment: Alignment.center,
              child: Text(emoji, style: const TextStyle(fontSize: 20)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          fontFamily: 'Pretendard',
                          color: isDarkMode ? WHITE : BUTTON,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: isDarkMode ? Colors.white10 : tintBg,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          tag,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: isDarkMode ? Colors.white70 : tagFg,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: isDarkMode ? Colors.white60 : GRAYSCALE_LABEL_600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              isSelected
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: isSelected
                  ? accentColor
                  : (isDarkMode ? Colors.white24 : GRAYSCALE_LABEL_300),
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  // 5️⃣ 오늘의 미션 섹션
  Widget _buildMissionSection() {
    final isDarkMode =
        MediaQuery.of(context).platformBrightness == Brightness.dark;
    final quizProvider = context.watch<QuizProvider>();
    final rankProvider = context.watch<QuizRankingProvider>();
    final currentUser = FirebaseAuth.instance.currentUser;

    if (_prefs == null || currentUser == null) {
      return const SizedBox(
        height: 100,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    // [수정] 미션 기준 점수도 종합 점수를 사용
    final userScore = rankProvider.getOverallScore(currentUser.uid);

    // 동적 시드 및 티어 기반 미션 생성
    final missions = QuizMissionUtils.getDailyMissions(
      currentUser.uid,
      userScore,
      quizProvider.myHistory,
      _prefs!,
    );

    final completedCount = missions.where((m) => m.isCompleted).length;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDarkMode ? const Color(0xFF151E32) : WHITE,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isDarkMode ? Colors.white10 : GRAYSCALE_LABEL_100,
          ),
          boxShadow: [
            BoxShadow(
              color: BLACK.withValues(alpha: isDarkMode ? 0.25 : 0.035),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '오늘의 미션',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: isDarkMode ? WHITE : BUTTON,
                    fontFamily: 'Pretendard',
                  ),
                ),
                GestureDetector(
                  onLongPress: () async {
                    if (_prefs != null) {
                      await QuizMissionUtils.resetDailyMissions(
                        currentUser.uid,
                        _prefs!,
                      );
                      setState(() {});
                      if (mounted) {
                        LiquidGlassToast.show(
                          context,
                          '테스트용: 오늘 미션 수령 상태가 초기화되었습니다.',
                          duration: Duration(seconds: 2),
                        );
                      }
                    }
                  },
                  child: Text(
                    '$completedCount / ${missions.length} 완료',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: isDarkMode ? Colors.white54 : GRAYSCALE_LABEL_500,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...missions.map((mission) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _buildMissionItem(mission),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildMissionItem(QuizMission mission) {
    // 진행도 보정 (목표를 초과하지 않게)
    final progressVal = mission.currentValue > mission.targetValue
        ? mission.targetValue
        : mission.currentValue;
    final statusText = '($progressVal/${mission.targetValue})';

    final isDarkMode =
        MediaQuery.of(context).platformBrightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: mission.isClaimed
            ? (isDarkMode
                  ? Colors.white.withOpacity(0.05)
                  : Colors.grey.shade50)
            : (isDarkMode ? const Color(0xFF1B2436) : Colors.white),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: mission.isCompleted && !mission.isClaimed
              ? Colors.green.shade400
              : (isDarkMode
                    ? Colors.white.withOpacity(0.1)
                    : Colors.grey.shade200),
          width: mission.isCompleted && !mission.isClaimed ? 1.5 : 1.0,
        ),
      ),
      child: Row(
        children: [
          Icon(
            mission.isCompleted
                ? Icons.check_circle
                : Icons.radio_button_unchecked,
            color: mission.isCompleted
                ? Colors.green
                : (isDarkMode ? Colors.white24 : Colors.grey.shade300),
            size: 24,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  mission.title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: mission.isClaimed
                        ? (isDarkMode ? Colors.white24 : Colors.grey.shade500)
                        : (isDarkMode ? Colors.white : Colors.black87),
                    decoration: mission.isClaimed
                        ? TextDecoration.lineThrough
                        : null,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      statusText,
                      style: TextStyle(
                        fontSize: 12,
                        color: mission.isCompleted
                            ? Colors.green
                            : (isDarkMode
                                  ? Colors.white54
                                  : Colors.grey.shade500),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: isDarkMode
                            ? Colors.orange.withOpacity(0.1)
                            : Colors.orange.shade50,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        mission.rewardLabel,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: isDarkMode
                              ? Colors.orange.shade300
                              : Colors.orange.shade800,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // 보상 받기 버튼
          if (mission.isCompleted && !mission.isClaimed)
            ElevatedButton(
              onPressed: () => _claimMissionReward(mission),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 0,
                ),
                minimumSize: const Size(60, 32),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                elevation: 0,
              ),
              child: const Text(
                '받기',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
            )
          else if (mission.isClaimed)
            Text(
              '완료됨',
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey.shade400,
                fontWeight: FontWeight.bold,
              ),
            ),
        ],
      ),
    );
  }

  // 보상 지급 처리
  Future<void> _claimMissionReward(QuizMission mission) async {
    if (_prefs == null) return;

    // 1. 상태 즉시 업데이트 방지 로직 (더블 클릭 방지용 임시 처리)
    setState(() {
      _prefs!.setBool('${mission.id}_claimed', true);
    });

    // 2. Firestore에 보상 결과 추가 (별도 퀴즈 완료가 아닌 Pts 직접 부여)
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final userProvider = context.read<UserProvider>();
        final nameToSave = userProvider.nickname ?? '미션달성자';

        final rankProvider = context.read<QuizRankingProvider>();
        final scoreBefore = rankProvider.getOverallScore(user.uid);
        final tierBefore = QuizTierUtils.getTierName(scoreBefore);

        // 팀 정보 확보용
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();
        final teamName = userDoc.data()?['team'] as String?;

        final rewardResult = QuizResultModel(
          userId: user.uid,
          userNickName: nameToSave,
          category: '일일미션', // 카테고리를 미션으로 분리
          totalQuestions: 0,
          correctAnswers: 0,
          atBats: 0,
          hits: 1,
          score: mission.rewardPts,
          completedAt: DateTime.now(),
          timeTakenSeconds: 0,
          questionIds: [],
          answerResults: {},
          teamName: teamName,
          seasonId: QuizSeasonUtils.getCurrentSeasonId(),
        );

        final firestoreData = rewardResult.toJson();
        // 랭킹 시스템 합산용 category
        firestoreData['category'] = '일일미션 보상';

        await FirebaseFirestore.instance
            .collection(FirestoreConstants.quizResults)
            .doc(user.uid)
            .collection(FirestoreConstants.quizResultsSub)
            .add(firestoreData);

        if (mounted) {
          LiquidGlassToast.show(context, '⚾ 미션 달성! 보너스 포인트가 반영되었습니다.');

          // 점수 부여 후 랭킹 강제 업데이트 반영
          await context.read<QuizRankingProvider>().fetchRankings(true);

          // 승급 여부 체크 (결과 화면과 동일한 시즌별 포인트 기준 키 사용)
          if (mounted) {
            final scoreAfter = rankProvider.getOverallScore(user.uid);
            final tierAfter = QuizTierUtils.getTierName(scoreAfter);
            final seasonId = QuizSeasonUtils.getCurrentSeasonId();
            final prefsKey = 'last_shown_tier_pts_${seasonId}_${user.uid}';
            final lastShownTier = _prefs?.getString(prefsKey) ?? '';
            final isPromoted =
                QuizTierUtils.tierRankIndex(tierAfter) >
                QuizTierUtils.tierRankIndex(tierBefore);

            if (isPromoted && lastShownTier != tierAfter) {
              // 새로운 승격일 때만 오버레이 표시
              await _prefs?.setString(prefsKey, tierAfter);
              setState(() {
                _oldTier = tierBefore;
                _newTier = tierAfter;
                _showTierUpOverlay = true;
              });
            }
          }
        }
      }
    } catch (e) {
      debugPrint('미션 보상 지급 에러: $e');
      // 실패 시 다시 되돌림
      setState(() {
        _prefs!.setBool('${mission.id}_claimed', false);
      });
    }
  }

  // 5️⃣ 하단 고정 플레이 버튼
  Widget _buildFixedPlayButton() {
    final isDarkMode =
        MediaQuery.of(context).platformBrightness == Brightness.dark;
    final teamProvider = context.read<TeamProvider>();
    final teamColor = teamProvider.selectedTeam?.color ?? BUTTON;
    final media = MediaQuery.of(context);
    final bottomPad = widget.isBottomBarVisible
        ? (media.padding.bottom + 16)
        : (media.viewPadding.bottom + 14);

    return AnimatedPadding(
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.fromLTRB(16, 10, 16, bottomPad),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _showCategorySheet(context),
        child: Container(
          width: double.infinity,
          height: 54,
          decoration: BoxDecoration(
            color: isDarkMode ? Colors.white : teamColor,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: (isDarkMode ? Colors.black : teamColor).withValues(
                  alpha: 0.24,
                ),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Text(
            '도전하기 ⚾',
            style: TextStyle(
              color: isDarkMode ? Colors.black : Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.w800,
              fontFamily: 'Pretendard',
            ),
          ),
        ),
      ),
    );
  }

  String _formatMockExamTeamTitle(String rawTeamName) {
    final normalized = rawTeamName.replaceAll(' ', '');
    switch (normalized) {
      case '두산베어스':
        return '두산 베어스 영역 모의고사';
      case 'LG트윈스':
        return 'LG 트윈스 영역 모의고사';
      case '삼성라이온즈':
        return '삼성 라이온즈 영역 모의고사';
      case 'KIA타이거즈':
        return 'KIA 타이거즈 영역 모의고사';
      case '한화이글스':
        return '한화 이글스 영역 모의고사';
      case '롯데자이언츠':
        return '롯데 자이언츠 영역 모의고사';
      case 'SSG랜더스':
        return 'SSG 랜더스 영역 모의고사';
      case 'KT위즈':
        return 'KT 위즈 영역 모의고사';
      case 'NC다이노스':
        return 'NC 다이노스 영역 모의고사';
      case '키움히어로즈':
        return '키움 히어로즈 영역 모의고사';
      default:
        return '${rawTeamName.isEmpty ? '구단' : rawTeamName} 영역 모의고사';
    }
  }

  // 새로 디자인된 2단계 도전하기 바텀시트 (시안 v3)
  void _showCategorySheet(BuildContext context) {
    final isDarkMode =
        MediaQuery.of(context).platformBrightness == Brightness.dark;
    final selectedTeam = context.read<TeamProvider>().selectedTeam;
    final teamColor = selectedTeam?.color ?? BUTTON;
    final mockExamTitle = _formatMockExamTeamTitle(selectedTeam?.name ?? '');
    String selectedCategory = '랜덤';
    String selectedCategoryLabel = '전체 랜덤';

    final categories =
        <({String emoji, String label, String value, Color tint})>[
          (
            emoji: '🏟️',
            label: '전체 랜덤',
            value: '랜덤',
            tint: const Color(0xFFEFF6FF),
          ),
          (
            emoji: '🎵',
            label: '응원가',
            value: '응원가',
            tint: const Color(0xFFFFF7ED),
          ),
          (
            emoji: '📜',
            label: 'KBO 역사',
            value: 'KBO역사',
            tint: const Color(0xFFEEF2FF),
          ),
          (
            emoji: '⚾',
            label: '야구 규칙',
            value: '야구룰',
            tint: const Color(0xFFECFDF5),
          ),
          (
            emoji: '🥇',
            label: '기록들',
            value: '기록',
            tint: const Color(0xFFFFF1F2),
          ),
          (
            emoji: '👤',
            label: '선수 퀴즈',
            value: '선수퀴즈',
            tint: const Color(0xFFF5F3FF),
          ),
        ];

    int sheetTab = 0; // 0: 퀴즈 모드, 1: 모의고사 (builder 재호출 시 초기화 방지)
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDarkMode ? const Color(0xFF0F172A) : WHITE,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            final modeLabel = _selectedMode == QuizMode.threeOut
                ? '🔥 3아웃 서바이벌'
                : 'CLASSIC 10문제';
            return SafeArea(
              top: false,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(sheetCtx).size.height * 0.9,
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: isDarkMode
                                ? Colors.white24
                                : GRAYSCALE_LABEL_200,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '출전 모드 선택',
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w900,
                              fontFamily: 'Pretendard',
                              color: isDarkMode ? WHITE : BUTTON,
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.pop(sheetCtx),
                            icon: Icon(
                              Icons.close_rounded,
                              color: isDarkMode
                                  ? Colors.white60
                                  : GRAYSCALE_LABEL_500,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      // A안 · 상단 2탭 분리 (퀴즈 모드 | 모의고사)
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: isDarkMode
                              ? const Color(0xFF182235)
                              : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: GestureDetector(
                                onTap: () => setSheetState(() => sheetTab = 0),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: sheetTab == 0
                                        ? teamColor
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(9),
                                  ),
                                  child: Text(
                                    '퀴즈 모드',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w900,
                                      color: sheetTab == 0
                                          ? WHITE
                                          : (isDarkMode
                                                ? Colors.white70
                                                : const Color(0xFF475569)),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: GestureDetector(
                                onTap: () => setSheetState(() => sheetTab = 1),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: sheetTab == 1
                                        ? teamColor
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(9),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        '모의고사',
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w900,
                                          color: sheetTab == 1
                                              ? WHITE
                                              : (isDarkMode
                                                    ? Colors.white70
                                                    : const Color(0xFF475569)),
                                        ),
                                      ),
                                      const SizedBox(width: 5),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 5,
                                          vertical: 1.5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFC81E1E),
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                        ),
                                        child: const Text(
                                          'NEW',
                                          style: TextStyle(
                                            fontSize: 9,
                                            fontWeight: FontWeight.w900,
                                            color: WHITE,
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
                      ),
                      const SizedBox(height: 16),
                      if (sheetTab == 0) ...[
                        Text(
                          '1단계 · 경기 모드 선택',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: isDarkMode
                                ? Colors.white60
                                : GRAYSCALE_LABEL_600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: _buildModeOptionCard(
                                badge: 'PRACTICE',
                                title: '📋 일반 10문제',
                                subtitle: '자유 난이도 · 비랭킹',
                                isSelected: _selectedMode != QuizMode.threeOut,
                                isDarkMode: isDarkMode,
                                accentColor: const Color(0xFF0F766E),
                                onTap: () {
                                  setSheetState(
                                    () => _selectedMode = QuizMode.normal,
                                  );
                                  setState(() {});
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _buildModeOptionCard(
                                badge: 'RANKED',
                                title: '🔥 3아웃 서바이벌',
                                subtitle: '공식 시즌 랭킹 · 9이닝',
                                isSelected: _selectedMode == QuizMode.threeOut,
                                isDarkMode: isDarkMode,
                                accentColor: ACCENT_CORAL,
                                onTap: () {
                                  setSheetState(
                                    () => _selectedMode = QuizMode.threeOut,
                                  );
                                  setState(() {});
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          '2단계 · 퀴즈 종목 선택',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: isDarkMode
                                ? Colors.white60
                                : GRAYSCALE_LABEL_600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: categories.length,
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                mainAxisSpacing: 8,
                                crossAxisSpacing: 8,
                                childAspectRatio: 2.75,
                              ),
                          itemBuilder: (context, index) {
                            final item = categories[index];
                            final isSelected = selectedCategory == item.value;
                            return InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () {
                                setSheetState(() {
                                  selectedCategory = item.value;
                                  selectedCategoryLabel = item.label;
                                });
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 150),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? (isDarkMode
                                            ? const Color(0xFF1E293B)
                                            : WHITE)
                                      : (isDarkMode
                                            ? const Color(0xFF151E32)
                                            : BACKGROUND_COLOR),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: isSelected
                                        ? ACCENT_CORAL
                                        : (isDarkMode
                                              ? Colors.white12
                                              : GRAYSCALE_LABEL_100),
                                    width: isSelected ? 1.6 : 1.0,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 30,
                                      height: 30,
                                      decoration: BoxDecoration(
                                        color: isDarkMode
                                            ? Colors.white10
                                            : item.tint,
                                        borderRadius: BorderRadius.circular(9),
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        item.emoji,
                                        style: const TextStyle(fontSize: 15),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        item.label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800,
                                          fontFamily: 'Pretendard',
                                          color: isDarkMode ? WHITE : BUTTON,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 16),
                        if (_selectedMode == QuizMode.threeOut)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: const Color(0xFF131230),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: ACCENT_CORAL.withValues(alpha: 0.25),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: ACCENT_CORAL.withValues(
                                        alpha: 0.5,
                                      ),
                                    ),
                                  ),
                                  child: const Text(
                                    '🏆 공식 시즌 랭킹전 · 공정 룰',
                                    style: TextStyle(
                                      color: Color(0xFFFDA4AF),
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  '이닝별 자동 난이도 상승',
                                  style: TextStyle(
                                    color: WHITE,
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '모든 유저가 동일한 조건으로 포인트 경쟁!\n• 1~3회 선발(15초) → 4~6회 필승조(12초) → 7~9회 마무리(9초)',
                                  style: TextStyle(
                                    color: WHITE.withValues(alpha: 0.8),
                                    fontSize: 12,
                                    height: 1.45,
                                  ),
                                ),
                              ],
                            ),
                          )
                        else ...[
                          Text(
                            '3단계 · 난이도 선택 (연습 전용)',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: isDarkMode
                                  ? Colors.white60
                                  : GRAYSCALE_LABEL_600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children:
                                const [
                                  ('all', '전체'),
                                  ('easy', '쉬움'),
                                  ('medium', '보통'),
                                  ('hard', '어려움'),
                                ].map((d) {
                                  final isSel = _selectedDifficulty == d.$1;
                                  return Expanded(
                                    child: Padding(
                                      padding: EdgeInsets.only(
                                        right: d.$1 != 'hard' ? 6 : 0,
                                      ),
                                      child: GestureDetector(
                                        onTap: () {
                                          setSheetState(
                                            () => _selectedDifficulty = d.$1,
                                          );
                                          setState(() {});
                                        },
                                        child: AnimatedContainer(
                                          duration: const Duration(
                                            milliseconds: 160,
                                          ),
                                          height: 36,
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            color: isSel
                                                ? teamColor
                                                : (isDarkMode
                                                      ? const Color(0xFF1F273B)
                                                      : const Color(
                                                          0xFFF1F5F9,
                                                        )),
                                            borderRadius: BorderRadius.circular(
                                              11,
                                            ),
                                            border: Border.all(
                                              color: isSel
                                                  ? teamColor
                                                  : (isDarkMode
                                                        ? Colors.white12
                                                        : GRAYSCALE_LABEL_200),
                                            ),
                                          ),
                                          child: Text(
                                            d.$2,
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w800,
                                              fontFamily: 'Pretendard',
                                              color: isSel
                                                  ? WHITE
                                                  : (isDarkMode
                                                        ? Colors.white70
                                                        : GRAYSCALE_LABEL_700),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                          ),
                        ],
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton(
                            onPressed: () {
                              Navigator.pop(sheetCtx);
                              _launchQuizCategory(selectedCategory);
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: teamColor,
                              foregroundColor: WHITE,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(15),
                              ),
                            ),
                            child: Text(
                              _selectedMode == QuizMode.threeOut
                                  ? '$modeLabel · $selectedCategoryLabel 공식 랭킹전 ⚾'
                                  : '$modeLabel · $selectedCategoryLabel (${switch (_selectedDifficulty) {
                                      'easy' => '쉬움',
                                      'medium' => '보통',
                                      'hard' => '어려움',
                                      _ => '전체',
                                    }}) 시작하기 ⚾',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                fontFamily: 'Pretendard',
                              ),
                            ),
                          ),
                        ),
                      ] else ...[
                        // 모의고사 전용 탭 (1·3단계 숨김 · 혼란 0%)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0F172A),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                '19문항 · 100점 만점 · 난이도 고정',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: WHITE,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2.5,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFC81E1E),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: const Text(
                                  '시즌제 미적용',
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w900,
                                    color: WHITE,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        if ((selectedTeam?.name ?? '').replaceAll(' ', '') !=
                            '대한민국') ...[
                          GestureDetector(
                            onTap: () {
                              Navigator.pop(sheetCtx);
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  settings: const RouteSettings(
                                    name: '구단별_모의고사',
                                  ),
                                  builder: (_) => const TeamMockExamPage(),
                                ),
                              );
                            },
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 14,
                              ),
                              decoration: BoxDecoration(
                                color: isDarkMode
                                    ? const Color(0xFF182235)
                                    : paperColor,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: GRAYSCALE_LABEL_200),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 38,
                                    height: 38,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: teamColor,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: const Text(
                                      '📝',
                                      style: TextStyle(fontSize: 18),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          mockExamTitle,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: -0.3,
                                            color: isDarkMode
                                                ? WHITE
                                                : const Color(0xFF14161A),
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '2026시즌 19문항',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w600,
                                            color: isDarkMode
                                                ? Colors.white70
                                                : const Color(0xFF64748B),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    Icons.chevron_right_rounded,
                                    size: 22,
                                    color: isDarkMode
                                        ? Colors.white
                                        : const Color(0xFF14161A),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                        GestureDetector(
                          onTap: () {
                            Navigator.pop(sheetCtx);
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                settings: const RouteSettings(name: '구단별_모의고사'),
                                builder: (_) => const TeamMockExamPage(
                                  initialTeamName: '대한민국',
                                ),
                              ),
                            );
                          },
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 14,
                            ),
                            decoration: BoxDecoration(
                              color: isDarkMode
                                  ? const Color(0xFF182235)
                                  : paperColor,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: GRAYSCALE_LABEL_200),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 38,
                                  height: 38,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF0A2E6E),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Text(
                                    '🇰🇷',
                                    style: TextStyle(fontSize: 18),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '대한민국 대표팀 영역 모의고사',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: -0.3,
                                          color: isDarkMode
                                              ? WHITE
                                              : const Color(0xFF14161A),
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '2026 국제대회 · 19문항',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: isDarkMode
                                              ? Colors.white70
                                              : const Color(0xFF64748B),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFC81E1E),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: const Text(
                                    'NEW',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w900,
                                      color: WHITE,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Center(
                          child: Text(
                            '원하는 영역 카드를 누르면 바로 시험지가 열려요',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: isDarkMode
                                  ? Colors.white60
                                  : const Color(0xFF64748B),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildModeOptionCard({
    required String badge,
    required String title,
    required String subtitle,
    required bool isSelected,
    required bool isDarkMode,
    required Color accentColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: isSelected
              ? (isDarkMode ? const Color(0xFF182235) : WHITE)
              : (isDarkMode
                    ? const Color(0xFF151E32)
                    : const Color(0xFFF8FAFC)),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? accentColor
                : (isDarkMode ? Colors.white12 : Colors.grey.shade300),
            width: isSelected ? 1.8 : 1.0,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: accentColor.withValues(alpha: 0.18),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2.5,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? accentColor.withValues(alpha: 0.22)
                        : (isDarkMode ? Colors.white10 : Colors.grey.shade200),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    badge,
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.4,
                      color: isSelected
                          ? (isDarkMode ? accentColor : Colors.black87)
                          : (isDarkMode
                                ? Colors.white54
                                : Colors.grey.shade600),
                    ),
                  ),
                ),
                Icon(
                  isSelected
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  size: 16,
                  color: isSelected
                      ? accentColor
                      : (isDarkMode ? Colors.white24 : Colors.grey.shade400),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                fontFamily: 'Pretendard',
                color: isDarkMode ? Colors.white : Colors.black87,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 11,
                color: isDarkMode ? Colors.white60 : Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- 시즌 오버레이 로직 ---

  Future<void> _checkAndShowSeasonResultOverlay() async {
    final prefs = await SharedPreferences.getInstance();
    final lastResultShownSeason = prefs.getString('last_result_shown_season');
    final currentSeasonId = QuizSeasonUtils.getCurrentSeasonId();

    debugPrint(
      "[SeasonOverlay] Result Check - Last: $lastResultShownSeason, Current: $currentSeasonId",
    );

    if (!QuizSeasonUtils.isWithinSeasonTransitionWindow()) {
      await prefs.setString('last_result_shown_season', currentSeasonId);
      return;
    }

    bool shouldShow = lastResultShownSeason != currentSeasonId;

    if (shouldShow && mounted) {
      debugPrint("[SeasonOverlay] Showing Result Overlay...");
      await prefs.setString('last_result_shown_season', currentSeasonId);
      if (!mounted) return;
      await _showSeasonResultDialog(context);
    }
  }

  Future<bool> _hasQuizRecordInSeason(String uid, String seasonId) async {
    try {
      final snap = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection(FirestoreConstants.quizResultsSub)
          .where('seasonId', isEqualTo: seasonId)
          .limit(1)
          .get();
      return snap.docs.isNotEmpty;
    } catch (e) {
      debugPrint('[SeasonOverlay] season record check error ($seasonId): $e');
      return false;
    }
  }

  Future<void> _checkAndShowSeasonStartOverlay() async {
    final prefs = await SharedPreferences.getInstance();
    final currentSeasonId = QuizSeasonUtils.getCurrentSeasonId();
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null || userId.isEmpty) return;

    final key = 'last_shown_season_$userId';
    final lastShownSeason = prefs.getString(key);

    debugPrint(
      "[SeasonOverlay] Start Check - Last: $lastShownSeason, Current: $currentSeasonId",
    );

    // 4월은 테스트 시즌이므로 시작 오버레이를 표시하지 않음
    if (currentSeasonId == '2026_04') return;

    // 이미 이번 시즌 시작 오버레이를 처리(노출/스킵)한 경우 재노출 방지
    if (lastShownSeason == currentSeasonId) return;

    // 이미 이번 시즌을 플레이 중인 유저(앱 재설치·새 기기 포함)는 노출하지 않음
    final hasCurrentRecord = await _hasQuizRecordInSeason(
      userId,
      currentSeasonId,
    );
    if (hasCurrentRecord) {
      debugPrint(
        "[SeasonOverlay] Skipped Start Overlay: already playing $currentSeasonId",
      );
      await prefs.setString(key, currentSeasonId);
      return;
    }

    // 지난 시즌까지 참여했던 기록이 있는 유저에게만(날짜 무관: 1일/15일 모두) 새 시즌 오버레이 노출
    final prevSeasonId = QuizSeasonUtils.getPreviousSeasonId();
    if (prevSeasonId == null) {
      await prefs.setString(key, currentSeasonId);
      return;
    }

    final hasPrevRecord = await _hasQuizRecordInSeason(userId, prevSeasonId);
    if (!hasPrevRecord) {
      debugPrint(
        "[SeasonOverlay] Skipped Start Overlay: no record in $prevSeasonId",
      );
      await prefs.setString(key, currentSeasonId);
      return;
    }

    if (mounted) {
      debugPrint("[SeasonOverlay] Showing Start Overlay...");
      await prefs.setString(key, currentSeasonId);
      if (!mounted) return;
      await _showSeasonOverlayDialog(context);
    }
  }

  Future<void> _showSeasonResultDialog(BuildContext context) async {
    final rankProvider = context.read<QuizRankingProvider>();
    final teamProvider = context.read<TeamProvider>();
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    final selectedTeamName = teamProvider.selectedTeam?.name;
    final prevSeasonId = QuizSeasonUtils.getPreviousSeasonId();

    if (prevSeasonId == null) return;

    final prevSeasonLabel = QuizSeasonUtils.getSeasonLabel(prevSeasonId);

    final myRanking = currentUserId != null
        ? rankProvider.getMyRanking(currentUserId)
        : null;
    final currentUserPhotoUrl = FirebaseAuth.instance.currentUser?.photoURL;
    final fallbackAvatarUrl = myRanking?.profileUrl ?? currentUserPhotoUrl;
    final myTeamRanking = selectedTeamName != null
        ? rankProvider.getMyTeamRanking(selectedTeamName)
        : null;

    final bool isIndividualChampion = (myRanking?.rank == 1);
    final bool isTeamChampion = (myTeamRanking?.rank == 1);
    final bool isChampion = isIndividualChampion || isTeamChampion;
    final bool isTop50 = (myRanking != null && myRanking.rank <= 50);

    if (myRanking != null) {
      context.read<BadgeProvider>().checkSeasonalBadges(myRanking.rank);
    }

    if (isTop50 && currentUserId != null && mounted) {
      rankProvider.saveTrophy(
        QuizTrophyModel(
          id: '',
          userId: currentUserId,
          seasonId: prevSeasonId,
          seasonLabel: prevSeasonLabel,
          userName: myRanking.name,
          teamName: selectedTeamName,
          teamLogoUrl: teamProvider.selectedTeam?.logoPath,
          score: myRanking.score,
          rank: myRanking.rank,
          type: TrophyType.individual,
          earnedAt: DateTime.now(),
        ),
      );
    }

    // 1. 시즌 리포트 오버레이 (1위가 아닐 때만 노출)
    final myBattingEntry = currentUserId != null
        ? rankProvider.battingKingRankings
              .where((e) => e.userId == currentUserId)
              .firstOrNull
        : null;

    if (!isChampion && mounted && myRanking != null) {
      await showGeneralDialog<void>(
        context: context,
        barrierDismissible: false,
        barrierColor: Colors.black.withOpacity(0.95),
        transitionDuration: const Duration(milliseconds: 400),
        useRootNavigator: true,
        pageBuilder: (context, animation, secondaryAnimation) {
          return SeasonResultOverlay(
            seasonLabel: prevSeasonLabel,
            totalScore: myRanking.score,
            finalRank: '${myRanking.rank}위',
            seasonAvg: myBattingEntry?.seasonBattingAverage,
            totalHits: myBattingEntry?.totalHits,
            totalAtBats: myBattingEntry?.totalAtBats,
            seasonId: prevSeasonId,
            rankNum: myRanking.rank,
            onDismiss: () => Navigator.of(context, rootNavigator: true).pop(),
          );
        },
      );
    }

    // 2. 개인 챔피언 오버레이 (1위일 때만)
    if (isIndividualChampion && mounted && myRanking != null) {
      // 트로피 자동 수집 (영구 저장)
      if (currentUserId != null) {
        rankProvider.saveTrophy(
          QuizTrophyModel(
            id: '',
            userId: currentUserId,
            seasonId: prevSeasonId,
            seasonLabel: prevSeasonLabel,
            userName: myRanking.name,
            teamName: selectedTeamName,
            teamLogoUrl: teamProvider.selectedTeam?.logoPath,
            score: myRanking.score,
            type: TrophyType.individual,
            earnedAt: DateTime.now(),
            seasonAvg: myBattingEntry?.seasonBattingAverage,
            totalHits: myBattingEntry?.totalHits,
            totalAtBats: myBattingEntry?.totalAtBats,
            titleLabel:
                '${QuizSeasonUtils.getSeasonShortCode(prevSeasonId)} 시즌 챔프',
          ),
        );
      }

      await showGeneralDialog<void>(
        context: context,
        barrierDismissible: false,
        barrierColor: Colors.black.withOpacity(0.95),
        transitionDuration: const Duration(milliseconds: 400),
        useRootNavigator: true,
        pageBuilder: (context, animation, secondaryAnimation) {
          return ChampionOverlay(
            winnerName: myRanking.name,
            teamName: selectedTeamName,
            totalScore: myRanking.score,
            currentRank: '1위',
            seasonLabel: prevSeasonLabel,
            avatarUrl: fallbackAvatarUrl,
            teamLogoUrl: teamProvider.selectedTeam?.logoPath,
            type: ChampionType.individual,
            seasonAvg: myBattingEntry?.seasonBattingAverage,
            totalHits: myBattingEntry?.totalHits,
            totalAtBats: myBattingEntry?.totalAtBats,
            titleLabel:
                '${QuizSeasonUtils.getSeasonShortCode(prevSeasonId)} 시즌 챔프',
            onDismiss: () => Navigator.of(context, rootNavigator: true).pop(),
          );
        },
      );
    }

    // 3. 팀 우승 오버레이 (구단 1위 + 시즌 최소 참여 유저)
    final bool hasSeasonParticipation =
        (myBattingEntry?.totalAtBats ?? 0) >= 10 || myRanking != null;
    if (isTeamChampion &&
        hasSeasonParticipation &&
        mounted &&
        myTeamRanking != null) {
      context.read<BadgeProvider>().unlockTeamChampionBadge();
      if (currentUserId != null) {
        rankProvider.saveTrophy(
          QuizTrophyModel(
            id: '',
            userId: currentUserId,
            seasonId: prevSeasonId,
            seasonLabel: prevSeasonLabel,
            userName: myRanking?.name ?? '익명 팬',
            teamName: selectedTeamName ?? '내 팀',
            teamLogoUrl: teamProvider.selectedTeam?.logoPath,
            score: myTeamRanking.totalScore,
            type: TrophyType.team,
            earnedAt: DateTime.now(),
            seasonAvg: myTeamRanking.battingAverage,
            totalHits: myTeamRanking.totalHits,
            totalAtBats: myTeamRanking.totalAtBats,
            titleLabel:
                '${QuizSeasonUtils.getSeasonShortCode(prevSeasonId)} 우승 구단 팬',
          ),
        );
      }

      final resolvedTeamName = selectedTeamName ?? '내 팀';
      await showGeneralDialog<void>(
        context: context,
        barrierDismissible: false,
        barrierColor: Colors.black.withValues(alpha: 0.95),
        transitionDuration: const Duration(milliseconds: 400),
        useRootNavigator: true,
        pageBuilder: (dialogCtx, animation, secondaryAnimation) {
          return TeamChampionOverlay(
            teamName: resolvedTeamName,
            seasonLabel: prevSeasonLabel,
            seasonShortCode: QuizSeasonUtils.getSeasonShortCode(prevSeasonId),
            teamAvg: myTeamRanking.battingAverage,
            teamHits: myTeamRanking.totalHits,
            teamAtBats: myTeamRanking.totalAtBats,
            teamScore: myTeamRanking.totalScore,
            teamLogoPath: teamProvider.selectedTeam?.logoPath,
            topContributors: rankProvider.getTeamTopContributors(
              resolvedTeamName,
            ),
            onDismiss: () => Navigator.of(dialogCtx, rootNavigator: true).pop(),
          );
        },
      );
    }
  }

  Future<void> _showSeasonOverlayDialog(BuildContext context) async {
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withOpacity(0.92),
      transitionDuration: const Duration(milliseconds: 300),
      useRootNavigator: true,
      pageBuilder: (context, animation, secondaryAnimation) {
        return Consumer2<QuizRankingProvider, TeamProvider>(
          builder: (context, rankProvider, teamProvider, child) {
            final selectedTeam = teamProvider.selectedTeam;
            return SeasonStartOverlay(
              seasonLabel: QuizSeasonUtils.getSeasonLabel(
                QuizSeasonUtils.getCurrentSeasonId(),
              ),
              userScore: 0,
              userRank: null,
              totalUsers: rankProvider.rankings.length,
              teamColor: selectedTeam?.color,
              onDismiss: () => Navigator.of(context, rootNavigator: true).pop(),
            );
          },
        );
      },
    );
  }

  Widget _buildRewardsMasterPreviewToggle(bool isDarkMode) {
    final qrp = context.watch<QuizRankingProvider>();
    final teamProvider = context.read<TeamProvider>();
    final teamColor = teamProvider.selectedTeam?.color ?? BUTTON;
    final enabled = qrp.devPreviewChampionRewards;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: enabled
              ? const Color(0xFFD4AF37)
              : (isDarkMode
                    ? Colors.white.withValues(alpha: 0.08)
                    : Colors.black.withValues(alpha: 0.06)),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: const Color(0xFF0B1020),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: const Color(0xFFD4AF37).withValues(alpha: 0.65),
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: Image.asset(
              'assets/images/team_champion_trophy.jpg',
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '뱃지·리본·칭호·트로피 미리보기',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: isDarkMode ? Colors.white : const Color(0xFF0F172A),
                  ),
                ),
                Text(
                  'ON 시 로비·랭킹·뱃지함 전체 적용',
                  style: TextStyle(
                    fontSize: 11,
                    color: isDarkMode
                        ? Colors.white60
                        : const Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: enabled,
            activeTrackColor: teamColor,
            onChanged: (value) {
              context.read<QuizRankingProvider>().setDevPreviewChampionRewards(
                value,
                teamName: teamProvider.selectedTeam?.name,
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildCeremonyPreviewToggle(bool isDarkMode) {
    final teamColor =
        context.read<TeamProvider>().selectedTeam?.color ?? BUTTON;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _ceremonyPreviewEnabled
              ? const Color(0xFFD4AF37)
              : (isDarkMode
                    ? Colors.white.withValues(alpha: 0.08)
                    : Colors.black.withValues(alpha: 0.06)),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: const Color(0xFFD4AF37).withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.emoji_events_rounded,
              color: Color(0xFFD4AF37),
              size: 19,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '타격왕 시상식 오버레이 미리보기',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: isDarkMode ? Colors.white : const Color(0xFF0F172A),
                  ),
                ),
                Text(
                  'ON 시 5막 연출·음원·저장/공유 테스트',
                  style: TextStyle(
                    fontSize: 11,
                    color: isDarkMode
                        ? Colors.white60
                        : const Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: _ceremonyPreviewEnabled,
            activeTrackColor: teamColor,
            onChanged: (value) async {
              setState(() => _ceremonyPreviewEnabled = value);
              if (value) {
                await _openChampionPreviewOverlay();
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildTeamChampionPreviewToggle(bool isDarkMode) {
    final teamColor =
        context.read<TeamProvider>().selectedTeam?.color ?? BUTTON;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _teamChampionPreviewEnabled
              ? teamColor
              : (isDarkMode
                    ? Colors.white.withValues(alpha: 0.08)
                    : Colors.black.withValues(alpha: 0.06)),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: teamColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.flag_rounded, color: teamColor, size: 19),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '구단 챔피언 오버레이 미리보기',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: isDarkMode ? Colors.white : const Color(0xFF0F172A),
                  ),
                ),
                Text(
                  'ON 시 D안 하이라이트 필름·구단 트로피 테스트',
                  style: TextStyle(
                    fontSize: 11,
                    color: isDarkMode
                        ? Colors.white60
                        : const Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: _teamChampionPreviewEnabled,
            activeTrackColor: teamColor,
            onChanged: (value) async {
              setState(() => _teamChampionPreviewEnabled = value);
              if (value) {
                await _openTeamChampionPreviewOverlay();
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDebugSeasonAndTierCard(bool isDarkMode) {
    final teamColor =
        context.read<TeamProvider>().selectedTeam?.color ?? BUTTON;
    final rankingProvider = context.watch<QuizRankingProvider>();
    final isEnded = rankingProvider.devSimulatedSeasonEnded;

    return GestureDetector(
      onTap: () => _showDebugSeasonAndTierSheet(isDarkMode),
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 0),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: isEnded
              ? const Color(0xFFFFF7E6)
              : (isDarkMode ? const Color(0xFF1E293B) : Colors.white),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isEnded
                ? const Color(0xFFF6D89B)
                : (isDarkMode
                      ? Colors.white.withValues(alpha: 0.08)
                      : Colors.black.withValues(alpha: 0.06)),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: isEnded
                    ? const Color(0xFFFDE68A)
                    : teamColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.tune_rounded,
                color: isEnded ? const Color(0xFF92400E) : teamColor,
                size: 19,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isEnded
                        ? 'DEBUG · 시즌 종료 미리보기 활성화 중'
                        : '시즌 종료 · 티어 상승 시뮬레이터',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: isEnded
                          ? const Color(0xFF92400E)
                          : (isDarkMode
                                ? Colors.white
                                : const Color(0xFF0F172A)),
                    ),
                  ),
                  Text(
                    'DB 변경 없이 시즌 종료 연출 & 점수별 티어 상승 테스트',
                    style: TextStyle(
                      fontSize: 11,
                      color: isEnded
                          ? const Color(0xFFB45309)
                          : (isDarkMode
                                ? Colors.white60
                                : const Color(0xFF64748B)),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: isEnded ? const Color(0xFF92400E) : Colors.grey,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showDebugSeasonAndTierSheet(bool isDarkMode) async {
    final teamColor =
        context.read<TeamProvider>().selectedTeam?.color ?? BUTTON;
    final teamName =
        context.read<TeamProvider>().selectedTeam?.name ?? '두산 베어스';
    final rankingProvider = context.read<QuizRankingProvider>();

    DevSeasonEndScenario selectedScenario =
        rankingProvider.devSimulatedScenario;
    final beforeCtrl = TextEditingController(text: '1150');
    final afterCtrl = TextEditingController(text: '1250');

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDarkMode ? const Color(0xFF0F172A) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            final beforeVal = int.tryParse(beforeCtrl.text.trim()) ?? 0;
            final afterVal = int.tryParse(afterCtrl.text.trim()) ?? 0;
            final oldTier = QuizTierUtils.getTierName(beforeVal);
            final newTier = QuizTierUtils.getTierName(afterVal);
            final sameTier = oldTier == newTier;

            final scenarios = [
              (DevSeasonEndScenario.king, '타격왕 1위', '개인 우승 오버레이 · 칭호'),
              (DevSeasonEndScenario.team, '우승 구단 팬', '팀 세레머니 · 구단 뱃지'),
              (DevSeasonEndScenario.both, '타격왕 + 우승 구단', '2관왕 오버레이 연속 재생'),
              (DevSeasonEndScenario.normal, '일반 완주', '종료 상태 라벨만 확인'),
            ];
            const presets = [
              ('MINOR', 400),
              ('MAJOR', 1200),
              ('ALL-STAR', 2500),
              ('MVP', 5000),
              ('LEGEND', 10000),
            ];

            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                14,
                20,
                MediaQuery.of(sheetCtx).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey.withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'DEBUG · 시즌 종료 & 티어 시뮬레이터',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: isDarkMode
                            ? Colors.white
                            : const Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '실제 Firestore 데이터를 변경하지 않는 로컬 테스트입니다.',
                      style: TextStyle(
                        fontSize: 12,
                        color: isDarkMode
                            ? Colors.white60
                            : const Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      '1. 시즌 종료 시나리오',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: isDarkMode
                            ? Colors.white70
                            : const Color(0xFF334155),
                      ),
                    ),
                    const SizedBox(height: 8),
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                      childAspectRatio: 2.35,
                      children: scenarios.map((sc) {
                        final selected = selectedScenario == sc.$1;
                        return GestureDetector(
                          onTap: () =>
                              setSheetState(() => selectedScenario = sc.$1),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: selected
                                  ? teamColor.withValues(alpha: 0.12)
                                  : (isDarkMode
                                        ? const Color(0xFF1E293B)
                                        : const Color(0xFFF8FAFC)),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: selected
                                    ? teamColor
                                    : (isDarkMode
                                          ? Colors.white12
                                          : const Color(0xFFE2E8F0)),
                                width: selected ? 1.4 : 1,
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  sc.$2,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: isDarkMode
                                        ? Colors.white
                                        : const Color(0xFF0F172A),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  sc.$3,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: isDarkMode
                                        ? Colors.white60
                                        : const Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () async {
                              rankingProvider.triggerDevSeasonEnd(
                                selectedScenario,
                                teamName: teamName,
                              );
                              Navigator.pop(sheetCtx);
                              if (!mounted) return;
                              if (selectedScenario ==
                                      DevSeasonEndScenario.king ||
                                  selectedScenario ==
                                      DevSeasonEndScenario.both) {
                                await _openChampionPreviewOverlay();
                              }
                              if (!mounted) return;
                              if (selectedScenario ==
                                      DevSeasonEndScenario.team ||
                                  selectedScenario ==
                                      DevSeasonEndScenario.both) {
                                await _openTeamChampionPreviewOverlay();
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: teamColor,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text(
                              '시즌 종료 실행하기',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: () {
                            rankingProvider.resetDevSeasonEnd();
                            Navigator.pop(sheetCtx);
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: isDarkMode
                                ? Colors.white70
                                : const Color(0xFF475569),
                            side: BorderSide(
                              color: isDarkMode
                                  ? Colors.white24
                                  : const Color(0xFFCBD5E1),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            '리셋',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Divider(
                      height: 1,
                      color: isDarkMode
                          ? Colors.white12
                          : const Color(0xFFE2E8F0),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      '2. 티어 상승 시뮬레이션 (점수 직접 입력)',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: isDarkMode
                            ? Colors.white70
                            : const Color(0xFF334155),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: beforeCtrl,
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setSheetState(() {}),
                            decoration: InputDecoration(
                              labelText: '이전 점수',
                              isDense: true,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 10),
                          child: Icon(Icons.arrow_forward_rounded, size: 18),
                        ),
                        Expanded(
                          child: TextField(
                            controller: afterCtrl,
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setSheetState(() {}),
                            decoration: InputDecoration(
                              labelText: '변경 점수',
                              isDense: true,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: presets.map((p) {
                        return ActionChip(
                          label: Text(
                            '${p.$1} (${p.$2})',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          onPressed: () {
                            beforeCtrl.text = '${(p.$2 - 50).clamp(0, 99999)}';
                            afterCtrl.text = '${p.$2 + 50}';
                            setSheetState(() {});
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          sameTier ? '$oldTier (동일 티어)' : '$oldTier → $newTier',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: sameTier
                                ? (isDarkMode
                                      ? Colors.white60
                                      : const Color(0xFF64748B))
                                : teamColor,
                          ),
                        ),
                        ElevatedButton(
                          onPressed: () {
                            Navigator.pop(sheetCtx);
                            if (!mounted) return;
                            setState(() {
                              _oldTier = oldTier;
                              _newTier = newTier;
                              _showTierUpOverlay = true;
                            });
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0F172A),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Text(
                            '티어 상승 오버레이 실행',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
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
        );
      },
    );
    beforeCtrl.dispose();
    afterCtrl.dispose();
  }

  Widget _buildTestCollectionToggle(bool isDarkMode) {
    final teamColor =
        context.read<TeamProvider>().selectedTeam?.color ?? BUTTON;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _useTestQuizCollection
              ? teamColor
              : (isDarkMode
                    ? Colors.white.withValues(alpha: 0.08)
                    : Colors.black.withValues(alpha: 0.06)),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: teamColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.science_rounded, color: teamColor, size: 19),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '퀴즈 결과 테스트 모드 (quiz_results_test)',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: isDarkMode ? Colors.white : const Color(0xFF0F172A),
                  ),
                ),
                Text(
                  _useTestQuizCollection
                      ? 'ON · quiz_results_test / results_test에 저장'
                      : 'OFF · 운영 컬렉션(quiz_results)에 저장',
                  style: TextStyle(
                    fontSize: 11,
                    color: isDarkMode
                        ? Colors.white60
                        : const Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: _useTestQuizCollection,
            activeTrackColor: teamColor,
            onChanged: (value) async {
              await FirestoreConstants.setUseTestCollections(value);
              if (!mounted) return;
              setState(() => _useTestQuizCollection = value);
              context.read<QuizProvider>().fetchMyHistory();
              context.read<QuizRankingProvider>().fetchRankings(true);
              LiquidGlassToast.show(
                context,
                value
                    ? '테스트 모드 ON: 이제 퀴즈 결과가 quiz_results_test에 저장됩니다.'
                    : '테스트 모드 OFF: 운영 컬렉션(quiz_results)을 사용합니다.',
                duration: const Duration(seconds: 2),
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _openTeamChampionPreviewOverlay() async {
    if (!mounted) return;
    final rankProvider = context.read<QuizRankingProvider>();
    final teamProvider = context.read<TeamProvider>();
    final currentSeasonId = QuizSeasonUtils.getCurrentSeasonId();
    final seasonLabel = QuizSeasonUtils.getSeasonLabel(currentSeasonId);
    final selectedTeamName = teamProvider.selectedTeam?.name ?? '두산 베어스';
    final myTeamRanking = rankProvider.getMyTeamRanking(selectedTeamName);

    final int teamAb = (myTeamRanking?.totalAtBats ?? 0) > 0
        ? myTeamRanking!.totalAtBats
        : 842;
    final int teamHits = (myTeamRanking?.totalAtBats ?? 0) > 0
        ? myTeamRanking!.totalHits
        : 689;
    final double teamAvg = (myTeamRanking?.totalAtBats ?? 0) > 0
        ? myTeamRanking!.battingAverage
        : 0.818;

    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.95),
      transitionDuration: const Duration(milliseconds: 350),
      useRootNavigator: true,
      pageBuilder: (dialogCtx, animation, secondaryAnimation) {
        return TeamChampionOverlay(
          teamName: selectedTeamName,
          seasonLabel: seasonLabel,
          seasonShortCode: QuizSeasonUtils.getSeasonShortCode(currentSeasonId),
          teamAvg: teamAvg,
          teamHits: teamHits,
          teamAtBats: teamAb,
          teamScore: myTeamRanking?.totalScore ?? 24500,
          teamLogoPath: teamProvider.selectedTeam?.logoPath,
          topContributors: rankProvider.getTeamTopContributors(
            selectedTeamName,
          ),
          onDismiss: () => Navigator.of(dialogCtx, rootNavigator: true).pop(),
        );
      },
    );

    if (mounted) {
      setState(() => _teamChampionPreviewEnabled = false);
    }
  }

  Future<void> _openChampionPreviewOverlay() async {
    if (!mounted) return;
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    final rankProvider = context.read<QuizRankingProvider>();
    final teamProvider = context.read<TeamProvider>();
    final userProvider = context.read<UserProvider>();
    final profileProvider = context.read<ProfileProvider>();

    final currentSeasonId = QuizSeasonUtils.getCurrentSeasonId();
    final seasonLabel = QuizSeasonUtils.getSeasonLabel(currentSeasonId);
    final selectedTeamName = teamProvider.selectedTeam?.name ?? '두산 베어스';
    final myBattingEntry = currentUserId != null
        ? rankProvider.battingKingRankings
              .where((e) => e.userId == currentUserId)
              .firstOrNull
        : null;
    final myRanking = currentUserId != null
        ? rankProvider.getMyRanking(currentUserId)
        : null;

    final int previewAtBats = (myBattingEntry?.totalAtBats ?? 0) > 0
        ? myBattingEntry!.totalAtBats
        : 28;
    final int previewHits = (myBattingEntry?.totalAtBats ?? 0) > 0
        ? myBattingEntry!.totalHits
        : 25;
    final double previewAvg = (myBattingEntry?.totalAtBats ?? 0) > 0
        ? myBattingEntry!.seasonBattingAverage
        : 0.893;

    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.95),
      transitionDuration: const Duration(milliseconds: 350),
      useRootNavigator: true,
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        return ChampionOverlay(
          winnerName: myRanking?.name ?? userProvider.nickname ?? '콩콩',
          teamName: selectedTeamName,
          totalScore: myRanking?.score ?? 2500,
          currentRank: '1위',
          seasonLabel: seasonLabel,
          avatarUrl: profileProvider.imageUrl,
          teamLogoUrl: teamProvider.selectedTeam?.logoPath,
          type: ChampionType.individual,
          seasonAvg: previewAvg,
          totalHits: previewHits,
          totalAtBats: previewAtBats,
          titleLabel:
              '${QuizSeasonUtils.getSeasonShortCode(currentSeasonId)} 시즌 챔프',
          onDismiss: () =>
              Navigator.of(dialogContext, rootNavigator: true).pop(),
        );
      },
    );

    if (mounted) {
      setState(() => _ceremonyPreviewEnabled = false);
    }
  }

  bool _isRookieUser(QuizProvider quizProvider) {
    if (_rookieCallUpShown) return false;
    return quizProvider.myHistory.length < 3;
  }

  Future<void> _syncRookieOnboardingState() async {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? 'guest';
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final dailyKey = 'daily_one_pitch_${uid}_$todayStr';

    final dailyPicked = prefs.getInt(dailyKey);
    final onePitchEver = prefs.getBool('rookie_one_pitch_ever_$uid') ?? false;
    final practiceDone = prefs.getBool('rookie_practice_done_$uid') ?? false;
    final callUpShown = prefs.getBool('rookie_callup_shown_$uid') ?? false;

    if (!mounted) return;
    final history = context.read<QuizProvider>().myHistory;
    final hasCheer = history.any((r) => r.category.startsWith('응원가'));
    final hasOfficial = history.any((r) => r.mode != 'practice');

    final step1 = (dailyPicked != null) || onePitchEver;
    final step2 = practiceDone || hasCheer;
    final step3 = hasOfficial;
    final isVeteran = history.length >= 3;
    final shouldGraduate =
        !callUpShown && !isVeteran && step1 && step2 && step3;

    if (shouldGraduate || (!callUpShown && isVeteran)) {
      await prefs.setBool('rookie_callup_shown_$uid', true);
    }

    if (!mounted) return;
    setState(() {
      _dailyOnePitchDone = dailyPicked != null;
      _dailyOnePitchPicked = dailyPicked;
      _rookieOnePitchEverDone = step1;
      _rookiePracticeDone = practiceDone;
      _rookieCallUpShown = callUpShown || shouldGraduate || isVeteran;
      if (shouldGraduate) {
        _showCallUpOverlay = true;
      } else if (_isRookieUser(context.read<QuizProvider>()) &&
          history.isEmpty) {
        _selectedMode = QuizMode.practice;
      }
    });
  }

  QuizQuestionModel _getDailyOnePitchQuestion() {
    final pool = <QuizQuestionModel>[
      ...QuizData.getByCategory('KBO역사'),
      ...QuizData.getByCategory('야구룰'),
      ...QuizData.getByCategory('선수퀴즈'),
    ].where((q) => q.audioPath == null && q.options.length >= 4).toList();

    final now = DateTime.now();
    final seed = now.year * 10000 + now.month * 100 + now.day;
    return pool[seed % pool.length];
  }

  Widget _buildDailyOnePitchCard(bool isDarkMode) {
    final teamColor =
        context.read<TeamProvider>().selectedTeam?.color ?? BUTTON;
    final q = _getDailyOnePitchQuestion();

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: teamColor.withValues(alpha: 0.65),
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: teamColor.withValues(alpha: 0.08),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: teamColor,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  '⚡ 오늘의 1구 승부 · 딱 1문제',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                _dailyOnePitchDone ? '오늘 참여 완료 ✓' : '감점 없음 · 워밍업',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: _dailyOnePitchDone
                      ? const Color(0xFF16A34A)
                      : const Color(0xFFF97316),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            q.question,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: isDarkMode ? Colors.white : const Color(0xFF0F172A),
              height: 1.32,
            ),
          ),
          const SizedBox(height: 8),
          GridView.builder(
            padding: EdgeInsets.zero,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 4,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
              childAspectRatio: 3.9,
            ),
            itemBuilder: (context, idx) {
              final isCorrect = idx == q.correctIndex;
              final isPicked = _dailyOnePitchPicked == idx;
              Color bg = isDarkMode
                  ? const Color(0xFF0F172A)
                  : const Color(0xFFF8FAFC);
              Color border = isDarkMode
                  ? Colors.white12
                  : const Color(0xFFE2E8F0);
              Color textColor = isDarkMode
                  ? Colors.white
                  : const Color(0xFF0F172A);

              if (_dailyOnePitchDone) {
                if (isCorrect) {
                  bg = const Color(0xFFDCFCE7);
                  border = const Color(0xFF16A34A);
                  textColor = const Color(0xFF14532D);
                } else if (isPicked) {
                  bg = const Color(0xFFFEE2E2);
                  border = const Color(0xFFDC2626);
                  textColor = const Color(0xFF7F1D1D);
                }
              }

              return InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: _dailyOnePitchDone
                    ? null
                    : () async {
                        final uid =
                            FirebaseAuth.instance.currentUser?.uid ?? 'guest';
                        final prefs =
                            _prefs ?? await SharedPreferences.getInstance();
                        final todayStr = DateFormat(
                          'yyyy-MM-dd',
                        ).format(DateTime.now());
                        await prefs.setInt(
                          'daily_one_pitch_${uid}_$todayStr',
                          idx,
                        );
                        await prefs.setBool('rookie_one_pitch_ever_$uid', true);
                        if (!mounted) return;
                        setState(() {
                          _dailyOnePitchDone = true;
                          _dailyOnePitchPicked = idx;
                          _rookieOnePitchEverDone = true;
                        });
                        await _syncRookieOnboardingState();
                      },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: border),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    q.options[idx],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: textColor,
                    ),
                  ),
                ),
              );
            },
          ),
          if (_dailyOnePitchDone) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: isDarkMode
                    ? const Color(0xFF0F172A)
                    : const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color:
                      (_dailyOnePitchPicked == q.correctIndex
                              ? const Color(0xFF16A34A)
                              : const Color(0xFFDC2626))
                          .withValues(alpha: 0.4),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _dailyOnePitchPicked == q.correctIndex
                        ? '⚾ 정타! ${q.explanation}'
                        : '아쉬운 파울! 정답: ${q.options[q.correctIndex]} · ${q.explanation}',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: isDarkMode ? Colors.white70 : GRAYSCALE_LABEL_800,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => _showCategorySheet(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: teamColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        elevation: 0,
                      ),
                      child: const Text(
                        '타격감 좋네요! 이어서 도전하기 →',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTeamRescueStrip(bool isDarkMode) {
    final teamProvider = context.watch<TeamProvider>();
    final rankProvider = context.watch<QuizRankingProvider>();
    final myTeam = teamProvider.selectedTeam;
    if (myTeam == null) return const SizedBox.shrink();

    final teams = rankProvider.overallTeamRankings;
    final myIdx = teams.indexWhere(
      (t) => t.teamName == myTeam.name || t.teamName == myTeam.symplename,
    );

    String message = '${myTeam.name}의 시즌 팀 포인트를 끌어올릴 대타가 필요해요!';
    if (myIdx > 0) {
      final target = teams[myIdx - 1];
      final me = teams[myIdx];
      final diffScore = (target.totalScore - me.totalScore).abs();
      message =
          '${myTeam.name}가 ${target.rank}위 ${target.teamName}를 ${diffScore}P 차로 추격 중! 1타석만 보태주세요.';
    } else if (myIdx == 0 && teams.length > 1) {
      final second = teams[1];
      final diffScore = (teams[0].totalScore - second.totalScore).abs();
      message =
          '${myTeam.name} 1위 수성 중! 2위 ${second.teamName}와 ${diffScore}P 차이 · 1타석 더 보태주세요.';
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      decoration: BoxDecoration(
        color: isDarkMode
            ? const Color(0xFF451A03).withValues(alpha: 0.45)
            : const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDarkMode
              ? const Color(0xFFB45309).withValues(alpha: 0.5)
              : const Color(0xFFFDE68A),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '🚨 우리 팀 대타 구원 등판',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: isDarkMode
                        ? const Color(0xFFFCD34D)
                        : const Color(0xFFB45309),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  message,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: isDarkMode
                        ? Colors.white.withValues(alpha: 0.9)
                        : const Color(0xFF78350F),
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  settings: const RouteSettings(name: '퀴즈_플레이'),
                  builder: (context) =>
                      const QuizPlayPage(category: '랜덤', mode: QuizMode.normal),
                ),
              ).then((_) {
                if (mounted) {
                  context.read<QuizProvider>().fetchMyHistory().then((_) {
                    if (mounted) _syncRookieOnboardingState();
                  });
                }
              });
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFB45309),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
              minimumSize: Size.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              elevation: 0,
            ),
            child: const Text(
              '대타 출격',
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRookieCallUpMissionCard(bool isDarkMode) {
    final history = context.watch<QuizProvider>().myHistory;
    final step1 = _rookieOnePitchEverDone || _dailyOnePitchDone;
    final step2 =
        _rookiePracticeDone || history.any((r) => r.category.startsWith('응원가'));
    final step3 = history.any((r) => r.mode != 'practice');
    final doneCount = [step1, step2, step3].where((e) => e).length;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDarkMode ? Colors.white12 : const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '🎟️ 루키 1군 콜업 미션',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: isDarkMode ? Colors.white : const Color(0xFF0F172A),
                ),
              ),
              Text(
                '$doneCount / 3 완료',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color:
                      context.read<TeamProvider>().selectedTeam?.color ??
                      BUTTON,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _buildRookieStepRow('1. 오늘의 1구 승부 1문제 풀기', step1, isDarkMode),
          const SizedBox(height: 6),
          _buildRookieStepRow('2. 연습 타석 또는 응원가 1판 완주', step2, isDarkMode),
          const SizedBox(height: 6),
          _buildRookieStepRow('3. 공식 10문제 첫 기록 세우기', step3, isDarkMode),
        ],
      ),
    );
  }

  Widget _buildRookieStepRow(String label, bool done, bool isDarkMode) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: done
            ? const Color(0xFFDCFCE7).withValues(alpha: isDarkMode ? 0.16 : 1)
            : (isDarkMode ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC)),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: done
              ? const Color(0xFF86EFAC)
              : (isDarkMode ? Colors.white10 : const Color(0xFFE2E8F0)),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: done ? FontWeight.w700 : FontWeight.w600,
                color: done
                    ? (isDarkMode
                          ? const Color(0xFF86EFAC)
                          : const Color(0xFF15803D))
                    : (isDarkMode ? Colors.white70 : const Color(0xFF334155)),
              ),
            ),
          ),
          Text(
            done ? '완료 ✓' : '미완료',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: done
                  ? (isDarkMode
                        ? const Color(0xFF86EFAC)
                        : const Color(0xFF15803D))
                  : (isDarkMode ? Colors.white38 : const Color(0xFF94A3B8)),
            ),
          ),
        ],
      ),
    );
  }
}
