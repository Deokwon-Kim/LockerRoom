import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/data/mock_exam_badge_data.dart';
import 'package:lockerroom/page/quiz/quiz_record_page.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:lockerroom/service/mock_exam_ranking_service.dart';
import 'package:provider/provider.dart';

class MockExamRankingTab extends StatefulWidget {
  final String? initialTeamName;

  const MockExamRankingTab({super.key, this.initialTeamName});

  @override
  State<MockExamRankingTab> createState() => _MockExamRankingTabState();
}

class _MockExamRankingTabState extends State<MockExamRankingTab> {
  static const List<({String key, String short})> _teams = [
    (key: '두산베어스', short: '두산'),
    (key: 'LG트윈스', short: 'LG'),
    (key: '삼성라이온즈', short: '삼성'),
    (key: 'KIA타이거즈', short: 'KIA'),
    (key: '한화이글스', short: '한화'),
    (key: '롯데자이언츠', short: '롯데'),
    (key: 'SSG랜더스', short: 'SSG'),
    (key: 'KT위즈', short: 'KT'),
    (key: 'NC다이노스', short: 'NC'),
    (key: '키움히어로즈', short: '키움'),
    (key: '대한민국', short: '대한민국'),
  ];

  late String _selectedTeam;
  bool _isLoading = true;
  MockExamLeaderboardData? _data;

  @override
  void initState() {
    super.initState();
    final userTeam = widget.initialTeamName ??
        context.read<TeamProvider>().selectedTeam?.name ??
        '두산베어스';
    final normalized = userTeam.replaceAll(' ', '');
    _selectedTeam = _teams.any((t) => t.key == normalized)
        ? normalized
        : '두산베어스';
    _load();
  }

  String _teamDisplayTitle(String key) {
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
        return key;
    }
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      final res = await MockExamRankingService.fetchLeaderboard(
        teamName: _selectedTeam,
        myUid: uid,
      );
      if (!mounted) return;
      setState(() {
        _data = res;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _data = const MockExamLeaderboardData(
          entries: [],
          myEntry: null,
          totalCount: 0,
          topPercent: 0,
        );
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF0B1220) : const Color(0xFFF4F6FA);
    final surface = isDark ? const Color(0xFF162138) : Colors.white;
    final rule = isDark ? const Color(0xFF24324F) : const Color(0xFFE2E8F0);
    final ink = isDark ? Colors.white : const Color(0xFF14161A);
    final muted = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final goldText =
        isDark ? const Color(0xFFF4D58D) : const Color(0xFF9A6B13);
    final teamColor =
        context.read<TeamProvider>().selectedTeam?.color ?? BUTTON;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final data = _data;

    return Container(
      color: bg,
      child: Column(
        children: [
          // 10개 구단 필터 칩
          SizedBox(
            height: 46,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
              scrollDirection: Axis.horizontal,
              itemCount: _teams.length,
              separatorBuilder: (_, _) => const SizedBox(width: 6),
              itemBuilder: (context, idx) {
                final t = _teams[idx];
                final active = t.key == _selectedTeam;
                return GestureDetector(
                  onTap: () {
                    if (active) return;
                    setState(() => _selectedTeam = t.key);
                    _load();
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: active ? ink : surface,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: active ? ink : rule),
                    ),
                    child: Text(
                      t.short,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: active ? (isDark ? const Color(0xFF0B1220) : Colors.white) : muted,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          Expanded(
            child: _isLoading
                ? Center(
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: teamColor,
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _load,
                    color: teamColor,
                    child: (data == null || data.entries.isEmpty)
                        ? ListView(
                            padding: const EdgeInsets.all(24),
                            children: [
                              const SizedBox(height: 60),
                              Container(
                                padding: const EdgeInsets.all(24),
                                decoration: BoxDecoration(
                                  color: surface,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(color: rule),
                                ),
                                child: Column(
                                  children: [
                                    const Text(
                                      '📝',
                                      style: TextStyle(fontSize: 32),
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      '아직 ${_teamDisplayTitle(_selectedTeam)} 영역\n응시자가 없어요',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        color: ink,
                                        height: 1.4,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      '첫 번째 수험생이 되어 수석에 도전해보세요!',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                            itemCount: data.entries.length + 1,
                            itemBuilder: (context, idx) {
                              if (idx == 0) {
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            '${_teamDisplayTitle(_selectedTeam)} 영역 석차',
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w900,
                                              color: ink,
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              color: data.totalCount < 10
                                                  ? const Color(0xFFFCF0D0)
                                                  : Colors.transparent,
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                              border: data.totalCount < 10
                                                  ? Border.all(
                                                      color: const Color(
                                                        0xFFEAD59E,
                                                      ),
                                                    )
                                                  : null,
                                            ),
                                            child: Text(
                                              data.totalCount < 10
                                                  ? '초대 수석 경쟁 중'
                                                  : '총 ${data.totalCount}명 응시',
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w800,
                                                color: data.totalCount < 10
                                                    ? const Color(0xFF9A6B13)
                                                    : muted,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Container(
                                        width: double.infinity,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 11,
                                          vertical: 8,
                                        ),
                                        decoration: BoxDecoration(
                                          color: surface,
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          border: Border.all(color: rule),
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              '최고 점수 기준 · 동점 시 짧은 풀이 시간 → 먼저 달성 순',
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                color: ink,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              '2026년 연간 누적 · 월간 시즌제 미적용 (리셋 없음)',
                                              style: TextStyle(
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w600,
                                                color: muted,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }
                              final e = data.entries[idx - 1];
                              final isMe = uid != null && e.uid == uid;
                              final isFirst = e.rank == 1;
                              final badgeDef = e.equippedBadgeId != null
                                  ? findMockExamBadge(e.equippedBadgeId!)
                                  : null;
                              final rowTeamShort = _selectedTeam.replaceAll(
                                RegExp(
                                  r'(베어스|트윈스|라이온즈|타이거즈|이글스|자이언츠|랜더스|위즈|다이노스|히어로즈)$',
                                ),
                                '',
                              );

                              Color rankBg = isDark
                                  ? const Color(0xFF0B1220)
                                  : const Color(0xFFF4F6FA);
                              Color rankFg = muted;
                              Color? rankBorder;
                              if (e.rank == 1) {
                                rankBg = isDark
                                    ? const Color(0xFFE9C46A)
                                        .withValues(alpha: 0.18)
                                    : const Color(0xFFFBF1D6);
                                rankFg = goldText;
                                rankBorder = isDark
                                    ? const Color(0xFFE9C46A)
                                        .withValues(alpha: 0.4)
                                    : const Color(0xFFEDD69B);
                              } else if (e.rank == 2) {
                                rankBg = isDark
                                    ? Colors.white10
                                    : const Color(0xFFEEF2F7);
                                rankFg = isDark
                                    ? Colors.white70
                                    : const Color(0xFF475569);
                                rankBorder = isDark
                                    ? Colors.white24
                                    : const Color(0xFFCBD5E1);
                              } else if (e.rank == 3) {
                                rankBg = isDark
                                    ? const Color(0xFF9A542A)
                                        .withValues(alpha: 0.25)
                                    : const Color(0xFFF9EBE2);
                                rankFg = isDark
                                    ? const Color(0xFFF5CBA7)
                                    : const Color(0xFF9A542A);
                                rankBorder = isDark
                                    ? const Color(0xFF9A542A)
                                        .withValues(alpha: 0.5)
                                    : const Color(0xFFE9C7B1);
                              }

                              return Container(
                                margin: const EdgeInsets.only(bottom: 7),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 13,
                                  vertical: 11,
                                ),
                                decoration: BoxDecoration(
                                  color: isMe
                                      ? teamColor.withValues(
                                          alpha: isDark ? 0.24 : 0.08,
                                        )
                                      : surface,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: isMe ? teamColor : rule,
                                    width: isMe ? 1.5 : 1,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 28,
                                      height: 28,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: rankBg,
                                        borderRadius: BorderRadius.circular(8),
                                        border: rankBorder != null
                                            ? Border.all(color: rankBorder)
                                            : null,
                                      ),
                                      child: Text(
                                        '${e.rank}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w900,
                                          color: rankFg,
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
                                                  e.nickname,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w800,
                                                    color: ink,
                                                  ),
                                                ),
                                              ),
                                              if (badgeDef != null) ...[
                                                const SizedBox(width: 4),
                                                Image.asset(
                                                  badgeDef.assetPath,
                                                  width: 18,
                                                  height: 18,
                                                  fit: BoxFit.contain,
                                                ),
                                              ],
                                              if (isMe) ...[
                                                const SizedBox(width: 5),
                                                Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 5,
                                                        vertical: 1.5,
                                                      ),
                                                  decoration: BoxDecoration(
                                                    color: teamColor,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          4,
                                                        ),
                                                  ),
                                                  child: const Text(
                                                    '나',
                                                    style: TextStyle(
                                                      fontSize: 9,
                                                      fontWeight:
                                                          FontWeight.w900,
                                                      color: Colors.white,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${e.correct}/${e.total} 정답 · ${MockExamRankingService.formatElapsed(e.elapsedMs)}${isFirst ? ' · 수석' : ''}${badgeDef != null ? ' · ${badgeDef.buildTitle(rowTeamShort)}' : ''}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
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
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          '${e.score}점',
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w900,
                                            color: isFirst ? goldText : ink,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                        ),
                                        Text(
                                          e.grade,
                                          style: const TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w800,
                                            color: Color(0xFFE11D48),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
          ),

          // 하단 내 최고 기록 고정 바 (탭하면 내 응시 기록장으로 이동)
          if (data?.myEntry != null)
            SafeArea(
              top: false,
              child: GestureDetector(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      settings: const RouteSettings(name: '퀴즈_기록'),
                      builder: (_) => const QuizRecordPage(initialTabIndex: 1),
                    ),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  decoration: BoxDecoration(
                    color: surface,
                    border: Border(top: BorderSide(color: rule)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '나의 최고 기록 · 기록장 보기 ›',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: muted,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${data!.myEntry!.rank}위 · 상위 ${data.topPercent}%',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                              color: ink,
                            ),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${data.myEntry!.score}점 (${data.myEntry!.grade})',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              color: ink,
                            ),
                          ),
                          Text(
                            '풀이 ${MockExamRankingService.formatElapsed(data.myEntry!.elapsedMs)}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: muted,
                            ),
                          ),
                        ],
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
}
