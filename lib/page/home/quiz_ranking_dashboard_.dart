import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:lockerroom/bottom_tab_bar/quiz_tab_bar.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/model/ranking_user_model.dart';
import 'package:lockerroom/model/team_model.dart';
import 'package:lockerroom/provider/quiz_ranking_provider.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:lockerroom/widgets/ilu_user_avatar.dart';
import 'package:provider/provider.dart';

class QuizRankingDashboard extends StatefulWidget {
  final TeamModel selectedTeam;
  const QuizRankingDashboard({required this.selectedTeam});

  @override
  State<QuizRankingDashboard> createState() => QuizRankingDashboardState();
}

class QuizRankingDashboardState extends State<QuizRankingDashboard> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startAutoSlide();
  }

  void _startAutoSlide() {
    _timer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (_pageController.hasClients) {
        int nextPage = (_currentPage + 1) % 2;
        _pageController.animateToPage(
          nextPage,
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const goldColor = Color(0xFFE9C46A);
    return Consumer2<QuizRankingProvider, TeamProvider>(
      builder: (context, rankProvider, teamProvider, _) {
        final currentUserId = FirebaseAuth.instance.currentUser?.uid;

        final top3Batting = rankProvider.battingKingRankings.take(3).toList();
        final myIndividualRanking = currentUserId != null
            ? rankProvider.getMyRanking(currentUserId)
            : null;
        final mySeasonAvg = currentUserId != null
            ? rankProvider.getFormattedSeasonBattingAverage(currentUserId)
            : '.000';

        return Container(
          width: double.infinity,
          height: 136,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.12),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.18),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Stack(
              children: [
                // 배경 그라데이션 (Apple Sports 다크 네이비 + 메쉬 글로우)
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          const Color(0xFF090D16),
                          const Color(0xFF131C31),
                          widget.selectedTeam.color.withValues(alpha: 0.35),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: -30,
                  top: -30,
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: goldColor.withValues(alpha: 0.10),
                    ),
                  ),
                ),
                // 배경 트로피 이미지 워터마크
                Positioned(
                  top: -12,
                  right: -10,
                  child: Transform.rotate(
                    angle: 0.22,
                    child: Opacity(
                      opacity: 0.14,
                      child: Image.asset(
                        'assets/images/quiz/quiz_trophy_champion2.png',
                        height: 145,
                      ),
                    ),
                  ),
                ),
                // 콘텐츠
                Column(
                  children: [
                    SizedBox(
                      height: 112,
                      child: PageView(
                        controller: _pageController,
                        onPageChanged: (index) =>
                            setState(() => _currentPage = index),
                        children: [
                          // 1번째 화면: 퀴즈 배너
                          GestureDetector(
                            onTap: () =>
                                Navigator.of(context, rootNavigator: true).push(
                                  MaterialPageRoute(
                                    settings: const RouteSettings(name: '퀴즈_로비'),
                                    builder: (context) =>
                                        QuizTabBar(initialIndex: 0),
                                  ),
                                ),
                            child: Container(
                              color: Colors.transparent,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 52,
                                    height: 52,
                                    decoration: BoxDecoration(
                                      color: goldColor.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: goldColor.withValues(alpha: 0.35),
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.emoji_events_rounded,
                                      color: goldColor,
                                      size: 30,
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: goldColor,
                                            borderRadius: BorderRadius.circular(
                                              30,
                                            ),
                                          ),
                                          child: const Text(
                                            'NEW · 3아웃 서바이벌',
                                            style: TextStyle(
                                              color: Color(0xFF090D16),
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.w900,
                                              letterSpacing: 0.4,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        const Text(
                                          '야잘알 테스트 도전하기',
                                          style: TextStyle(
                                            color: WHITE,
                                            fontSize: 16,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '야구 상식을 뽐내고 팬 랭킹에 도전해 보세요!',
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: WHITE.withValues(alpha: 0.72),
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    width: 30,
                                    height: 30,
                                    decoration: BoxDecoration(
                                      color: WHITE.withValues(alpha: 0.1),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.arrow_forward_ios_rounded,
                                      color: goldColor,
                                      size: 14,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          // 2번째 화면: 랭킹 배너
                          _buildRankingBanner(
                            context,
                            goldColor,
                            rankProvider,
                            top3Batting,
                            myIndividualRanking,
                            mySeasonAvg,
                          ),
                        ],
                      ),
                    ),

                    // 인디케이터
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                          2,
                          (index) => AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            width: _currentPage == index ? 16 : 6,
                            height: 5,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(4),
                              color: _currentPage == index
                                  ? goldColor
                                  : Colors.white24,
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
    );
  }

  Widget _buildRankingBanner(
    BuildContext context,
    Color goldColor,
    QuizRankingProvider rankProvider,
    List<BattingKingEntry> top3Batting,
    RankingUserModel? myIndividualRanking,
    String mySeasonAvg,
  ) {
    return GestureDetector(
      onTap: () => Navigator.of(
        context,
        rootNavigator: true,
      ).push(MaterialPageRoute(settings: const RouteSettings(name: '퀴즈_로비'), builder: (_) => QuizTabBar(initialIndex: 3))),
      child: Container(
        color: Colors.transparent,
        padding: const EdgeInsets.fromLTRB(14, 12, 12, 8),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: goldColor,
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: const Text(
                      'FAN RANKING TOP 3',
                      style: TextStyle(
                        color: Color(0xFF1A1A1A),
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                  const SizedBox(height: 5),
                  const Text(
                    '퀴즈 명예의 전당',
                    style: TextStyle(
                      color: WHITE,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    myIndividualRanking != null
                        ? '내 순위: ${myIndividualRanking.rank}위 (타율 $mySeasonAvg)'
                        : '지금 도전하고 타율을 올려보세요!',
                    style: const TextStyle(fontSize: 11, color: WHITE),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (rankProvider.isLoading && top3Batting.isEmpty)
              SizedBox(
                width: 60,
                child: Center(
                  child: SizedBox(
                    width: 10,
                    height: 10,
                    child: CircularProgressIndicator(
                      color: goldColor,
                      strokeWidth: 2,
                    ),
                  ),
                ),
              )
            else if (top3Batting.isNotEmpty)
              Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (top3Batting.length > 1)
                    _buildCompactTopItem(
                      top3Batting[1].name,
                      top3Batting[1].formattedBattingAverage,
                      2,
                      top3Batting[1].profileUrl,
                    ),
                  if (top3Batting.isNotEmpty) ...[
                    const SizedBox(width: 4),
                    _buildCompactTopItem(
                      top3Batting[0].name,
                      top3Batting[0].formattedBattingAverage,
                      1,
                      top3Batting[0].profileUrl,
                    ),
                  ],
                  if (top3Batting.length > 2) ...[
                    const SizedBox(width: 4),
                    _buildCompactTopItem(
                      top3Batting[2].name,
                      top3Batting[2].formattedBattingAverage,
                      3,
                      top3Batting[2].profileUrl,
                    ),
                  ],
                ],
              )
            else
              Icon(Icons.military_tech_rounded, color: goldColor, size: 36),
            const SizedBox(width: 8),
            Icon(Icons.arrow_forward_ios_rounded, color: goldColor, size: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildCompactTopItem(
    String name,
    String valueLabel,
    int rank,
    String? profileUrl,
  ) {
    final double avatarSize = rank == 1 ? 36 : 30;
    final Color medalColor = rank == 1
        ? const Color(0xFFFFD700)
        : (rank == 2 ? const Color(0xFFC0C0C0) : const Color(0xFFCD7F32));

    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Stack(
          alignment: Alignment.bottomRight,
          children: [
            Container(
              width: avatarSize,
              height: avatarSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: medalColor, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: medalColor.withValues(alpha: 0.2),
                    blurRadius: 4,
                  ),
                ],
              ),
              child: ClipOval(
                child: profileUrl != null && profileUrl.isNotEmpty
                    ? Image.network(
                        profileUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            IluInitialAvatar(name: name, size: avatarSize),
                      )
                    : IluInitialAvatar(name: name, size: avatarSize),
              ),
            ),
            Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: medalColor,
                shape: BoxShape.circle,
              ),
              child: Text(
                '$rank',
                style: const TextStyle(
                  fontSize: 7,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1A1A),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        SizedBox(
          width: 38,
          child: Text(
            name,
            style: const TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
        ),
        Text(
          valueLabel,
          style: const TextStyle(fontSize: 8, color: Colors.white70),
        ),
      ],
    );
  }
}
