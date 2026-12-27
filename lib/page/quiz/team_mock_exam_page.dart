import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:lockerroom/data/jersey_number_data.dart';
import 'package:lockerroom/data/team_mock_exam_data.dart';
import 'package:lockerroom/model/quiz_question_model.dart';
import 'package:lockerroom/page/quiz/quiz_data.dart';
import 'package:lockerroom/provider/tab_provider.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:lockerroom/provider/upload_provider.dart';
import 'package:lockerroom/provider/user_provider.dart';
import 'package:lockerroom/widgets/liquid_glass_ui.dart';
import 'package:provider/provider.dart';

class TeamMockExamPage extends StatefulWidget {
  final String? initialTeamName;

  const TeamMockExamPage({super.key, this.initialTeamName});

  @override
  State<TeamMockExamPage> createState() => _TeamMockExamPageState();
}

class _TeamMockExamPageState extends State<TeamMockExamPage> {
  static const List<String> _teams = [
    '두산베어스',
    'LG트윈스',
    '삼성라이온즈',
    'KIA타이거즈',
    '한화이글스',
    '롯데자이언츠',
    'SSG랜더스',
    'KT위즈',
    'NC다이노스',
    '키움히어로즈',
  ];

  static const Color _paperColor = Color(0xFFFCFCFA);
  static const Color _inkColor = Color(0xFF14161A);
  static const Color _inkSub = Color(0xFF474D59);
  static const Color _ruleColor = Color(0xFF1E2229);

  late String _selectedTeam;
  List<QuizQuestionModel> _questions = [];
  final Map<int, int> _picks = {};
  bool _showReport = false;

  @override
  void initState() {
    super.initState();
    final userTeam = widget.initialTeamName ??
        context.read<TeamProvider>().selectedTeam?.name ??
        '두산베어스';
    _selectedTeam = _teams.contains(userTeam) ? userTeam : '두산베어스';
    _buildExam();
  }

  void _buildExam() {
    final cheerLyrics = QuizData.getByCategory('응원가(가사)')
        .where((q) => q.teamName == _selectedTeam)
        .toList();
    final selected = buildTeamOnlyMockExam(
      _selectedTeam,
      extraTeamQuestions: cheerLyrics,
    );

    setState(() {
      _questions = selected;
      _picks.clear();
      _showReport = false;
    });
  }

  String _teamDisplayTitle(String teamName) {
    final short = teamName.replaceAll(
      RegExp(r'(베어스|트윈스|라이온즈|타이거즈|이글스|자이언츠|랜더스|위즈|다이노스|히어로즈)$'),
      '',
    );
    switch (short) {
      case '두산':
        return '두산 베어스';
      case 'LG':
        return 'LG 트윈스';
      case '삼성':
        return '삼성 라이온즈';
      case 'KIA':
        return 'KIA 타이거즈';
      case '한화':
        return '한화 이글스';
      case '롯데':
        return '롯데 자이언츠';
      case 'SSG':
        return 'SSG 랜더스';
      case 'KT':
        return 'KT 위즈';
      case 'NC':
        return 'NC 다이노스';
      case '키움':
        return '키움 히어로즈';
      default:
        return teamName;
    }
  }

  String _teamShort(String teamName) {
    return teamName.replaceAll(
      RegExp(r'(베어스|트윈스|라이온즈|타이거즈|이글스|자이언츠|랜더스|위즈|다이노스|히어로즈)$'),
      '',
    );
  }

  int _countCorrect() {
    var count = 0;
    for (var i = 0; i < _questions.length; i++) {
      if (_picks[i] == _questions[i].correctIndex) count++;
    }
    return count;
  }

  ({String grade, String comment}) _evaluate(int score) {
    if (score >= 100) {
      return (
        grade: '1등급',
        comment: '완벽해요! 유니폼 마킹부터 구단 역사까지 마스터한 전설의 성덕입니다.',
      );
    }
    if (score >= 90) {
      return (
        grade: '2등급',
        comment: '대단해요! 직관력 만점의 진성 열혈팬이에요.',
      );
    }
    if (score >= 80) {
      return (
        grade: '3등급',
        comment: '좋아요! 구장 갈 때마다 빛나는 응원단장 후보예요.',
      );
    }
    if (score >= 65) {
      return (
        grade: '4등급',
        comment: '잘하고 있어요! 조금만 더 익히면 금방 1등급이에요.',
      );
    }
    return (
      grade: '5등급',
      comment: '귀여운 야린이 입문 중! 다음 직관 전에 한 번 더 도전해봐요.',
    );
  }

  void _shareReport(int score, int correct, String grade) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid.isEmpty) {
      LiquidGlassToast.show(
        context,
        '로그인 후 라운지에 공유할 수 있어요.',
        type: LiquidGlassToastType.warning,
      );
      return;
    }
    final teamTitle = _teamDisplayTitle(_selectedTeam);
    final text =
        '📝 2026 ilu 구단 모의고사 · $teamTitle 영역\n결과: $score점 ($correct/${_questions.length}) · $grade\n다들 우리 팀 영역 몇 등급 나오는지 도전해보세요!';
    final userProvider = context.read<UserProvider>();
    final uploadProvider = context.read<UploadProvider>();
    uploadProvider.setImages([]);
    uploadProvider.startBackgroundPost(
      userId: uid,
      userNickName: userProvider.nickname ?? '야구팬',
      name: userProvider.name ?? '',
      text: text,
      hashtags: ['구단모의고사', _teamShort(_selectedTeam)],
    );
    context.read<TabProvider>().setSelectedIndex(1);
    final nav = Navigator.of(context, rootNavigator: true);
    nav.popUntil((route) => route.isFirst);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (nav.context.mounted) {
        LiquidGlassToast.show(nav.context, '모의고사 성적표를 라운지에 공유했어요!');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final teamColor =
        context.read<TeamProvider>().findTeamByName(_selectedTeam)?.color ??
        const Color(0xFF131230);
    final teamTitle = _teamDisplayTitle(_selectedTeam);

    return Scaffold(
      backgroundColor: _paperColor,
      body: SafeArea(
        child: _showReport
            ? _buildReportView(teamColor: teamColor, teamTitle: teamTitle)
            : _buildExamView(teamColor: teamColor, teamTitle: teamTitle),
      ),
    );
  }

  Widget _buildExamView({
    required Color teamColor,
    required String teamTitle,
  }) {
    const inkColor = _inkColor;
    const inkSub = _inkSub;
    const ruleColor = _ruleColor;
    return Column(
      children: [
        // 시험지 상단 헤더
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(12, 8, 16, 12),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border(bottom: BorderSide(color: ruleColor, width: 2)),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(
                      Icons.chevron_left_rounded,
                      size: 26,
                      color: inkColor,
                    ),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                  ),
                  const Expanded(
                    child: Text(
                      '2026시즌 ilu 야구 모의고사',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                        color: inkSub,
                      ),
                    ),
                  ),
                  const Text(
                    '1',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: inkColor,
                    ),
                  ),
                ],
              ),
              Text(
                '$teamTitle 영역',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                  color: inkColor,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: teamColor,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  '내 응원팀 전용 · 총 20문항',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),

        // 시험지 본문
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: ruleColor),
                ),
                child: const Text(
                  '1번부터 20번까지는 내 응원팀 전용 선택형 문항입니다. 각 문항의 물음에 가장 알맞은 답을 골라 하단 OMR 답안지에 표기하시오. (총 100점 만점 · 문항당 5점)',
                  style: TextStyle(
                    fontSize: 10.5,
                    height: 1.48,
                    color: inkSub,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              ...List.generate(_questions.length, (qi) {
                final q = _questions[qi];
                final isJersey = q.category == '등번호';
                return Container(
                  margin: const EdgeInsets.only(bottom: 18),
                  padding: const EdgeInsets.only(bottom: 14),
                  decoration: const BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: Color(0xFFD6DAE2), width: 1),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${qi + 1}.',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: inkColor,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              q.question.replaceAll('\n', ' '),
                              style: const TextStyle(
                                fontSize: 13.5,
                                height: 1.48,
                                fontWeight: FontWeight.w700,
                                color: inkColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (isJersey) ...[
                        const SizedBox(height: 10),
                        IluJerseyNumberBadge(
                          question: q,
                          revealAnswer: false,
                        ),
                      ],
                      const SizedBox(height: 10),
                      ...List.generate(q.options.length, (oi) {
                        final picked = _picks[qi] == oi;
                        return Padding(
                          padding: const EdgeInsets.only(left: 12, bottom: 5),
                          child: GestureDetector(
                            onTap: () => setState(() => _picks[qi] = oi),
                            behavior: HitTestBehavior.opaque,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: picked ? inkColor : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 19,
                                    height: 19,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: picked ? Colors.white : inkColor,
                                        width: 1.2,
                                      ),
                                    ),
                                    child: Text(
                                      '${oi + 1}',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w800,
                                        color: picked ? Colors.white : inkColor,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      q.options[oi],
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: picked ? Colors.white : inkColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),

        // 하단 OMR 답안지 바
        Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: ruleColor, width: 2)),
          ),
          child: Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: List.generate(_questions.length, (i) {
                      final done = _picks.containsKey(i);
                      return Container(
                        width: 24,
                        height: 24,
                        margin: const EdgeInsets.only(right: 6),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: done ? inkColor : Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: done ? inkColor : const Color(0xFFCBD5E1),
                            width: 1.2,
                          ),
                        ),
                        child: Text(
                          '${i + 1}',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: done
                                ? Colors.white
                                : const Color(0xFF64748B),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              ElevatedButton(
                onPressed: () {
                  if (_picks.length < _questions.length) {
                    LiquidGlassToast.show(
                      context,
                      '아직 안 푼 문항이 있어요! (${_picks.length}/${_questions.length})',
                    );
                    return;
                  }
                  setState(() => _showReport = true);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: teamColor,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 11,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  '채점하기',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildReportView({
    required Color teamColor,
    required String teamTitle,
  }) {
    const inkColor = _inkColor;
    const inkSub = _inkSub;
    const ruleColor = _ruleColor;
    final correct = _countCorrect();
    final score = (_questions.isEmpty)
        ? 0
        : ((correct / _questions.length) * 100).round();
    final eval = _evaluate(score);
    final nick = context.read<UserProvider>().nickname ?? 'ilu 직관러';

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(12, 8, 16, 14),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border(bottom: BorderSide(color: ruleColor, width: 2)),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(
                      Icons.chevron_left_rounded,
                      size: 26,
                      color: inkColor,
                    ),
                  ),
                  const Expanded(
                    child: Text(
                      '2026학년도 ilu 야구능력시험',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: inkSub,
                      ),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
              const Text(
                '모의고사 성적통지표',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: inkColor,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(18),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: ruleColor, width: 2),
                ),
                child: Stack(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '응시 영역',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: inkSub,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$teamTitle 영역',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: inkColor,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '수험생: $nick',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: inkSub,
                          ),
                        ),
                        const SizedBox(height: 18),
                        Table(
                          border: TableBorder.all(color: ruleColor),
                          children: [
                            const TableRow(
                              decoration: BoxDecoration(
                                color: Color(0xFFF4F6FA),
                              ),
                              children: [
                                _Cell(text: '영역', bold: true),
                                _Cell(text: '원점수', bold: true),
                                _Cell(text: '맞힌 문항', bold: true),
                                _Cell(text: '등급', bold: true),
                              ],
                            ),
                            TableRow(
                              children: [
                                _Cell(text: _teamShort(_selectedTeam)),
                                _Cell(text: '$score점', bold: true),
                                _Cell(
                                  text: '$correct / ${_questions.length}',
                                ),
                                _Cell(
                                  text: eval.grade,
                                  bold: true,
                                  color: const Color(0xFFE11D48),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF7F8FA),
                            border: Border.all(
                              color: const Color(0xFFDFE3EA),
                            ),
                          ),
                          child: Text(
                            eval.comment,
                            style: const TextStyle(
                              fontSize: 12.5,
                              height: 1.55,
                              fontWeight: FontWeight.w600,
                              color: inkColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Positioned(
                      right: 0,
                      top: 0,
                      child: Transform.rotate(
                        angle: -0.17,
                        child: Container(
                          width: 66,
                          height: 66,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF1F2),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: const Color(0xFFE11D48),
                              width: 2.5,
                            ),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                eval.grade,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFFE11D48),
                                ),
                              ),
                              const Text(
                                '채점 완료',
                                style: TextStyle(
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFFE11D48),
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
              // 오답/정답 한눈에 보기
              ...List.generate(_questions.length, (i) {
                final q = _questions[i];
                final ok = _picks[i] == q.correctIndex;
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(
                      color: ok
                          ? const Color(0xFFA7F3D0)
                          : const Color(0xFFFECDD3),
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${i + 1}번 · ${ok ? "정답 O" : "오답 X"} (정답: ${q.options[q.correctIndex]})',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: ok
                              ? const Color(0xFF047857)
                              : const Color(0xFFBE123C),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        q.explanation,
                        style: const TextStyle(
                          fontSize: 11.5,
                          height: 1.45,
                          color: inkSub,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 16),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _buildExam,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: inkColor,
                    side: BorderSide(color: ruleColor),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    '다시 풀기',
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: () => _shareReport(score, correct, eval.grade),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: teamColor,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    '라운지에 공유',
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Cell extends StatelessWidget {
  final String text;
  final bool bold;
  final Color? color;

  const _Cell({required this.text, this.bold = false, this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 12,
          fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
          color: color ?? const Color(0xFF14161A),
        ),
      ),
    );
  }
}
