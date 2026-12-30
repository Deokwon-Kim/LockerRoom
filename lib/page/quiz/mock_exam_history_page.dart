import 'dart:math';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/data/mock_exam_badge_data.dart';
import 'package:lockerroom/page/quiz/team_mock_exam_page.dart';
import 'package:lockerroom/page/quiz/widgets/mock_exam_share_sheet.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:lockerroom/provider/user_provider.dart';
import 'package:lockerroom/service/mock_exam_ranking_service.dart';
import 'package:provider/provider.dart';

class MockExamHistoryPage extends StatelessWidget {
  const MockExamHistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? const Color(0xFF162138) : Colors.white;
    final rule = isDark ? const Color(0xFF24324F) : const Color(0xFFE2E8F0);
    final ink = isDark ? Colors.white : const Color(0xFF14161A);
    final muted = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final bg = isDark ? const Color(0xFF0B1220) : const Color(0xFFF4F6FA);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.chevron_left_rounded, size: 28, color: ink),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Column(
          children: [
            Text(
              '2026 구단별 모의고사',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: muted,
              ),
            ),
            Text(
              '내 응시 기록장',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                color: ink,
              ),
            ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: rule),
        ),
      ),
      body: const MockExamHistoryBody(),
    );
  }
}

class MockExamHistoryBody extends StatefulWidget {
  const MockExamHistoryBody({super.key});

  @override
  State<MockExamHistoryBody> createState() => _MockExamHistoryBodyState();
}

class _MockExamHistoryBodyState extends State<MockExamHistoryBody> {
  bool _isLoading = true;
  List<MockExamAttempt> _attempts = [];
  MockExamBadgeState _badgeState = const MockExamBadgeState(unlockedIds: {});

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid.isEmpty) {
      if (mounted) {
        setState(() {
          _attempts = [];
          _badgeState = const MockExamBadgeState(unlockedIds: {});
          _isLoading = false;
        });
      }
      return;
    }
    try {
      final results = await Future.wait([
        MockExamRankingService.fetchMyHistory(uid: uid),
        MockExamRankingService.fetchMyBadgeState(uid: uid),
      ]);
      if (!mounted) return;
      setState(() {
        _attempts = results[0] as List<MockExamAttempt>;
        _badgeState = results[1] as MockExamBadgeState;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _attempts = [];
        _isLoading = false;
      });
    }
  }

  Future<void> _equipBadge(String badgeId) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid.isEmpty) return;
    setState(() {
      _badgeState = MockExamBadgeState(
        unlockedIds: _badgeState.unlockedIds,
        equippedId: badgeId,
      );
    });
    final teamName =
        context.read<TeamProvider>().selectedTeam?.name ??
        (_attempts.isNotEmpty ? _attempts.first.teamName : null);
    await MockExamRankingService.setEquippedBadge(
      uid: uid,
      badgeId: badgeId,
      teamName: teamName,
    );
  }

  String _teamDisplayTitle(String raw) {
    final key = raw.replaceAll(' ', '');
    switch (key) {
      case '두산베어스':
        return '두산 베어스 영역';
      case 'LG트윈스':
        return 'LG 트윈스 영역';
      case '삼성라이온즈':
        return '삼성 라이온즈 영역';
      case 'KIA타이거즈':
        return 'KIA 타이거즈 영역';
      case '한화이글스':
        return '한화 이글스 영역';
      case '롯데자이언츠':
        return '롯데 자이언츠 영역';
      case 'SSG랜더스':
        return 'SSG 랜더스 영역';
      case 'KT위즈':
        return 'KT 위즈 영역';
      case 'NC다이노스':
        return 'NC 다이노스 영역';
      case '키움히어로즈':
        return '키움 히어로즈 영역';
      case '대한민국':
        return '대한민국 대표팀 영역';
      default:
        return '${raw.isEmpty ? '구단' : raw} 영역';
    }
  }

  String _formatDate(DateTime dt) {
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$m.$d $hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF0B1220) : const Color(0xFFF4F6FA);
    final surface = isDark ? const Color(0xFF162138) : Colors.white;
    final rule = isDark ? const Color(0xFF24324F) : const Color(0xFFE2E8F0);
    final ink = isDark ? Colors.white : const Color(0xFF14161A);
    final muted = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final gold = isDark ? const Color(0xFFF4D58D) : const Color(0xFF9A6B13);
    final goldBar = isDark ? const Color(0xFFE9C46A) : const Color(0xFFD9A441);
    final goldSoft = isDark
        ? const Color(0xFFE9C46A).withValues(alpha: 0.16)
        : const Color(0xFFFBF1D6);
    final goldBorder = isDark
        ? const Color(0xFFE9C46A).withValues(alpha: 0.35)
        : const Color(0xFFEDD69B);
    final rose = isDark ? const Color(0xFFFB7185) : const Color(0xFFE11D48);
    final teamColor =
        context.watch<TeamProvider>().selectedTeam?.color ?? BUTTON;

    final totalCount = _attempts.length;
    MockExamAttempt? bestAttempt;
    int avgScore = 0;
    int fastestMs = 0;
    int growthDelta = 0;
    final gradeCounts = <String, int>{};

    if (totalCount > 0) {
      var sum = 0;
      bestAttempt = _attempts.first;
      fastestMs = _attempts.first.elapsedMs;
      for (final a in _attempts) {
        sum += a.score;
        if (a.score > bestAttempt!.score ||
            (a.score == bestAttempt.score &&
                a.elapsedMs < bestAttempt.elapsedMs)) {
          bestAttempt = a;
        }
        if (a.elapsedMs < fastestMs) fastestMs = a.elapsedMs;
        gradeCounts[a.grade] = (gradeCounts[a.grade] ?? 0) + 1;
      }
      avgScore = (sum / totalCount).round();
      final oldest = _attempts.last;
      growthDelta = bestAttempt!.score - oldest.score;
    }

    // 그래프는 1회(가장 오래된 순) -> 최신 순 전체 노출 (가로 스크롤, 최신 쪽이 기본 노출)
    final chartItems = _attempts.reversed.toList();
    const chartStartIndex = 1;

    return _isLoading
        ? Center(
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: teamColor,
            ),
          )
        : RefreshIndicator(
              onRefresh: _load,
              color: teamColor,
              child: totalCount == 0
                  ? ListView(
                      padding: const EdgeInsets.all(20),
                      children: [
                        const SizedBox(height: 48),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 34,
                          ),
                          decoration: BoxDecoration(
                            color: surface,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: rule),
                          ),
                          child: Column(
                            children: [
                              const Text(
                                '📒',
                                style: TextStyle(fontSize: 38),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                '아직 응시 기록이 없어요',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                  color: ink,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '첫 모의고사를 풀고 내 기록장과\n우리 팀 석차를 채워보세요!',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  height: 1.5,
                                  color: muted,
                                ),
                              ),
                              const SizedBox(height: 18),
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton(
                                  onPressed: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        settings: const RouteSettings(name: '구단별_모의고사'),
                                        builder: (_) =>
                                            const TeamMockExamPage(),
                                      ),
                                    );
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: teamColor,
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 14,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  child: const Text(
                                    '모의고사 풀러 가기 →',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                      children: [
                        // 2026 모의고사 커스텀 뱃지 컬렉션 (탭해서 대표 칭호 장착)
                        Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.fromLTRB(14, 13, 14, 12),
                          decoration: BoxDecoration(
                            color: surface,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: rule),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    '2026 모의고사 뱃지',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w900,
                                      color: ink,
                                    ),
                                  ),
                                  Text(
                                    '${_badgeState.unlockedIds.length} / ${kMockExamBadges.length} 획득',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: gold,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              SizedBox(
                                height: 104,
                                child: ListView.separated(
                                  scrollDirection: Axis.horizontal,
                                  itemCount: kMockExamBadges.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(width: 8),
                                  itemBuilder: (context, i) {
                                    final b = kMockExamBadges[i];
                                    final earned = _badgeState.unlockedIds
                                        .contains(b.id);
                                    final equipped =
                                        _badgeState.equippedId == b.id;
                                    return GestureDetector(
                                      onTap: earned
                                          ? () => _equipBadge(b.id)
                                          : null,
                                      child: Container(
                                        width: 86,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 7,
                                        ),
                                        decoration: BoxDecoration(
                                          color: equipped
                                              ? goldSoft
                                              : (earned ? Colors.white : bg),
                                          borderRadius: BorderRadius.circular(
                                            14,
                                          ),
                                          border: Border.all(
                                            color: equipped
                                                ? goldBar
                                                : (earned ? goldBorder : rule),
                                            width: equipped ? 1.6 : 1,
                                          ),
                                        ),
                                        child: Opacity(
                                          opacity: earned ? 1.0 : 0.4,
                                          child: Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Image.asset(
                                                b.assetPath,
                                                width: 48,
                                                height: 48,
                                                fit: BoxFit.contain,
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                b.name,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 9.5,
                                                  fontWeight: FontWeight.w800,
                                                  color: isDark && earned && !equipped
                                                      ? const Color(0xFF14161A)
                                                      : ink,
                                                ),
                                              ),
                                              Text(
                                                equipped
                                                    ? '장착 중'
                                                    : (earned ? '탭해서 장착' : '잠김'),
                                                style: TextStyle(
                                                  fontSize: 8.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: equipped ? gold : muted,
                                                ),
                                              ),
                                            ],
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
                        // 2×2 요약 지표
                        Row(
                          children: [
                            Expanded(
                              child: _StatCard(
                                label: '총 응시 횟수',
                                value: '$totalCount회',
                                sub: '꾸준히 도전 중',
                                bg: surface,
                                border: rule,
                                labelColor: muted,
                                valueColor: ink,
                                subColor: muted,
                              ),
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: _StatCard(
                                label: '최고 점수',
                                value: '${bestAttempt!.score}점',
                                sub: '${bestAttempt.grade} · BEST',
                                bg: goldSoft,
                                border: goldBorder,
                                labelColor: muted,
                                valueColor: gold,
                                subColor: muted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 9),
                        Row(
                          children: [
                            Expanded(
                              child: _StatCard(
                                label: '평균 점수',
                                value: '$avgScore점',
                                sub: '최근 $totalCount회 기준',
                                bg: surface,
                                border: rule,
                                labelColor: muted,
                                valueColor: ink,
                                subColor: muted,
                              ),
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: _StatCard(
                                label: '최단 풀이 시간',
                                value: MockExamRankingService.formatElapsed(
                                  fastestMs,
                                ),
                                sub: '${bestAttempt.total}문항 기준',
                                bg: surface,
                                border: rule,
                                labelColor: muted,
                                valueColor: ink,
                                subColor: muted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // 점수 성장 추이 차트
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: surface,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: rule),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    '점수 성장 추이',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w900,
                                      color: ink,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 3.5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: rose,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      growthDelta > 0
                                          ? '첫 시험 대비 +$growthDelta점'
                                          : '도전 기록 누적 중',
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              SizedBox(
                                height: 112,
                                child: SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  reverse: true,
                                  physics: const BouncingScrollPhysics(),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: List.generate(
                                      chartItems.length,
                                      (i) {
                                        final item = chartItems[i];
                                        final isBest =
                                            item.id == bestAttempt!.id;
                                        final h = max(
                                          14.0,
                                          (item.score / 100.0) * 68.0,
                                        );
                                        return SizedBox(
                                          width: 34,
                                          child: Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.end,
                                            children: [
                                              Text(
                                                '${item.score}',
                                                style: TextStyle(
                                                  fontSize: 9.5,
                                                  fontWeight: FontWeight.w800,
                                                  color: isBest ? gold : muted,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Container(
                                                width: 20,
                                                height: h,
                                                decoration: BoxDecoration(
                                                  color: isBest
                                                      ? goldBar
                                                      : teamColor.withValues(
                                                          alpha: isDark
                                                              ? 0.45
                                                              : 0.14,
                                                        ),
                                                  borderRadius:
                                                      const BorderRadius.vertical(
                                                        top: Radius.circular(6),
                                                        bottom: Radius.circular(
                                                          3,
                                                        ),
                                                      ),
                                                  border: Border.all(
                                                    color: isBest
                                                        ? goldBar
                                                        : rule,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(height: 5),
                                              Text(
                                                '${chartStartIndex + i}회',
                                                style: TextStyle(
                                                  fontSize: 9.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: muted,
                                                ),
                                              ),
                                            ],
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Container(
                                height: 1,
                                color: rule,
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  for (final g in [
                                    '1등급',
                                    '2등급',
                                    '3등급',
                                    '4등급',
                                    '5등급',
                                  ])
                                    if ((gradeCounts[g] ?? 0) > 0)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 9,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: bg,
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                        child: Text(
                                          '$g ${gradeCounts[g]}회',
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w800,
                                            color: ink,
                                          ),
                                        ),
                                      ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        Padding(
                          padding: const EdgeInsets.only(left: 2, bottom: 8),
                          child: Text(
                            '최근 응시 내역',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                              color: ink,
                            ),
                          ),
                        ),
                        ...List.generate(_attempts.length, (idx) {
                          final a = _attempts[idx];
                          final attemptNo = totalCount - idx;
                          final isBest = a.id == bestAttempt!.id;
                          return GestureDetector(
                            onTap: () {
                              final nick =
                                  context.read<UserProvider>().nickname ??
                                  'ilu 직관러';
                              final rowTeamColor =
                                  context
                                      .read<TeamProvider>()
                                      .findTeamByName(a.teamName)
                                      ?.color ??
                                  teamColor;
                              showMockExamShareSheet(
                                context,
                                teamName: a.teamName,
                                teamColor: rowTeamColor,
                                nickname: nick,
                                score: a.score,
                                correct: a.correct,
                                total: a.total,
                                grade: a.grade,
                                elapsedMs: a.elapsedMs,
                                submittedAt: a.submittedAt,
                                isBest: isBest,
                              );
                            },
                            child: Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 13,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: surface,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isBest ? goldBorder : rule,
                                width: isBest ? 1.5 : 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: isBest ? goldSoft : bg,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    '$attemptNo회',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w900,
                                      color: isBest ? gold : ink,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Flexible(
                                            child: Text(
                                              _teamDisplayTitle(a.teamName),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w800,
                                                color: ink,
                                              ),
                                            ),
                                          ),
                                          if (isBest) ...[
                                            const SizedBox(width: 5),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 5,
                                                    vertical: 1.5,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: goldSoft,
                                                borderRadius:
                                                    BorderRadius.circular(4),
                                                border: Border.all(
                                                  color: goldBorder,
                                                ),
                                              ),
                                              child: Text(
                                                'BEST',
                                                style: TextStyle(
                                                  fontSize: 9,
                                                  fontWeight: FontWeight.w900,
                                                  color: gold,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${_formatDate(a.submittedAt)} · ${a.correct}/${a.total} 정답 · ${MockExamRankingService.formatElapsed(a.elapsedMs)}',
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w600,
                                          color: muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      '${a.score}점',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w900,
                                        color: isBest ? gold : ink,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                    Text(
                                      a.grade,
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        color: rose,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            ),
                          );
                        }),
                      ],
                    ),
            );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final String sub;
  final Color bg;
  final Color border;
  final Color labelColor;
  final Color valueColor;
  final Color subColor;

  const _StatCard({
    required this.label,
    required this.value,
    required this.sub,
    required this.bg,
    required this.border,
    required this.labelColor,
    required this.valueColor,
    required this.subColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: labelColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
              color: valueColor,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            sub,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: subColor,
            ),
          ),
        ],
      ),
    );
  }
}
