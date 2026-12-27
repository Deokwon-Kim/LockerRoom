import 'package:flutter/material.dart';
import 'package:lockerroom/model/quiz_question_model.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:provider/provider.dart';

class JerseyPlayerEntry {
  final String team;
  final String name;
  final int number;
  final String position;
  final String difficulty; // 'easy' | 'medium' | 'hard'

  const JerseyPlayerEntry({
    required this.team,
    required this.name,
    required this.number,
    required this.position,
    this.difficulty = 'medium',
  });
}

/// 10개 구단 대표 선수 등번호 데이터 (2026 시즌 기준)
const List<JerseyPlayerEntry> kJerseyPlayers = [
  // 두산 베어스
  JerseyPlayerEntry(team: '두산베어스', name: '양의지', number: 25, position: '포수', difficulty: 'easy'),
  JerseyPlayerEntry(team: '두산베어스', name: '정수빈', number: 31, position: '외야수', difficulty: 'easy'),
  JerseyPlayerEntry(team: '두산베어스', name: '곽빈', number: 47, position: '투수', difficulty: 'easy'),
  JerseyPlayerEntry(team: '두산베어스', name: '김택연', number: 63, position: '투수', difficulty: 'medium'),
  JerseyPlayerEntry(team: '두산베어스', name: '양석환', number: 53, position: '내야수', difficulty: 'medium'),

  // LG 트윈스
  JerseyPlayerEntry(team: 'LG트윈스', name: '오지환', number: 10, position: '내야수', difficulty: 'easy'),
  JerseyPlayerEntry(team: 'LG트윈스', name: '박해민', number: 17, position: '외야수', difficulty: 'easy'),
  JerseyPlayerEntry(team: 'LG트윈스', name: '홍창기', number: 51, position: '외야수', difficulty: 'easy'),
  JerseyPlayerEntry(team: 'LG트윈스', name: '김현수', number: 22, position: '외야수', difficulty: 'medium'),
  JerseyPlayerEntry(team: 'LG트윈스', name: '임찬규', number: 1, position: '투수', difficulty: 'medium'),

  // 삼성 라이온즈
  JerseyPlayerEntry(team: '삼성라이온즈', name: '구자욱', number: 5, position: '외야수', difficulty: 'easy'),
  JerseyPlayerEntry(team: '삼성라이온즈', name: '원태인', number: 18, position: '투수', difficulty: 'easy'),
  JerseyPlayerEntry(team: '삼성라이온즈', name: '강민호', number: 47, position: '포수', difficulty: 'easy'),
  JerseyPlayerEntry(team: '삼성라이온즈', name: '김영웅', number: 30, position: '내야수', difficulty: 'medium'),
  JerseyPlayerEntry(team: '삼성라이온즈', name: '김지찬', number: 58, position: '외야수', difficulty: 'medium'),

  // KIA 타이거즈
  JerseyPlayerEntry(team: 'KIA타이거즈', name: '김도영', number: 5, position: '내야수', difficulty: 'easy'),
  JerseyPlayerEntry(team: 'KIA타이거즈', name: '양현종', number: 54, position: '투수', difficulty: 'easy'),
  JerseyPlayerEntry(team: 'KIA타이거즈', name: '나성범', number: 47, position: '외야수', difficulty: 'easy'),
  JerseyPlayerEntry(team: 'KIA타이거즈', name: '최형우', number: 34, position: '외야수', difficulty: 'medium'),
  JerseyPlayerEntry(team: 'KIA타이거즈', name: '정해영', number: 62, position: '투수', difficulty: 'medium'),

  // 한화 이글스
  JerseyPlayerEntry(team: '한화이글스', name: '류현진', number: 99, position: '투수', difficulty: 'easy'),
  JerseyPlayerEntry(team: '한화이글스', name: '노시환', number: 8, position: '내야수', difficulty: 'easy'),
  JerseyPlayerEntry(team: '한화이글스', name: '문동주', number: 1, position: '투수', difficulty: 'easy'),
  JerseyPlayerEntry(team: '한화이글스', name: '채은성', number: 22, position: '내야수', difficulty: 'medium'),
  JerseyPlayerEntry(team: '한화이글스', name: '김서현', number: 44, position: '투수', difficulty: 'hard'),

  // 롯데 자이언츠
  JerseyPlayerEntry(team: '롯데자이언츠', name: '전준우', number: 8, position: '외야수', difficulty: 'easy'),
  JerseyPlayerEntry(team: '롯데자이언츠', name: '윤동희', number: 91, position: '외야수', difficulty: 'easy'),
  JerseyPlayerEntry(team: '롯데자이언츠', name: '김원중', number: 34, position: '투수', difficulty: 'medium'),
  JerseyPlayerEntry(team: '롯데자이언츠', name: '박세웅', number: 21, position: '투수', difficulty: 'medium'),
  JerseyPlayerEntry(team: '롯데자이언츠', name: '황성빈', number: 0, position: '외야수', difficulty: 'hard'),

  // SSG 랜더스
  JerseyPlayerEntry(team: 'SSG랜더스', name: '최정', number: 14, position: '내야수', difficulty: 'easy'),
  JerseyPlayerEntry(team: 'SSG랜더스', name: '김광현', number: 29, position: '투수', difficulty: 'easy'),
  JerseyPlayerEntry(team: 'SSG랜더스', name: '박성한', number: 2, position: '내야수', difficulty: 'medium'),
  JerseyPlayerEntry(team: 'SSG랜더스', name: '문승원', number: 42, position: '투수', difficulty: 'hard'),
  JerseyPlayerEntry(team: 'SSG랜더스', name: '최지훈', number: 54, position: '외야수', difficulty: 'medium'),

  // KT 위즈
  JerseyPlayerEntry(team: 'KT위즈', name: '강백호', number: 50, position: '포수/외야수', difficulty: 'easy'),
  JerseyPlayerEntry(team: 'KT위즈', name: '고영표', number: 1, position: '투수', difficulty: 'easy'),
  JerseyPlayerEntry(team: 'KT위즈', name: '박영현', number: 60, position: '투수', difficulty: 'medium'),
  JerseyPlayerEntry(team: 'KT위즈', name: '장성우', number: 22, position: '포수', difficulty: 'medium'),
  JerseyPlayerEntry(team: 'KT위즈', name: '허경민', number: 13, position: '내야수', difficulty: 'hard'),

  // NC 다이노스
  JerseyPlayerEntry(team: 'NC다이노스', name: '박민우', number: 2, position: '내야수', difficulty: 'easy'),
  JerseyPlayerEntry(team: 'NC다이노스', name: '박건우', number: 37, position: '외야수', difficulty: 'easy'),
  JerseyPlayerEntry(team: 'NC다이노스', name: '손아섭', number: 31, position: '외야수', difficulty: 'medium'),
  JerseyPlayerEntry(team: 'NC다이노스', name: '구창모', number: 59, position: '투수', difficulty: 'medium'),
  JerseyPlayerEntry(team: 'NC다이노스', name: '김주원', number: 7, position: '내야수', difficulty: 'hard'),

  // 키움 히어로즈
  JerseyPlayerEntry(team: '키움히어로즈', name: '송성문', number: 24, position: '내야수', difficulty: 'easy'),
  JerseyPlayerEntry(team: '키움히어로즈', name: '김혜성', number: 3, position: '내야수', difficulty: 'easy'),
  JerseyPlayerEntry(team: '키움히어로즈', name: '이주형', number: 2, position: '외야수', difficulty: 'medium'),
  JerseyPlayerEntry(team: '키움히어로즈', name: '안우진', number: 41, position: '투수', difficulty: 'medium'),
  JerseyPlayerEntry(team: '키움히어로즈', name: '하영민', number: 50, position: '투수', difficulty: 'hard'),
];

/// 등번호 → 선수 이름 / 선수 이름 → 등번호 양방향 문제 자동 생성 (총 100문항)
List<QuizQuestionModel> buildJerseyNumberQuestions() {
  final result = <QuizQuestionModel>[];

  for (var i = 0; i < kJerseyPlayers.length; i++) {
    final p = kJerseyPlayers[i];
    final sameTeam = kJerseyPlayers
        .where((e) => e.team == p.team && e.name != p.name)
        .toList();
    final otherTeams = kJerseyPlayers
        .where((e) => e.team != p.team && e.name != p.name)
        .toList();

    // 1) 유형 A: 등번호 보고 선수 이름 맞히기
    final playerDistractors = <String>[];
    for (final cand in [...sameTeam, ...otherTeams]) {
      if (playerDistractors.length >= 3) break;
      if (cand.name != p.name && !playerDistractors.contains(cand.name)) {
        playerDistractors.add(cand.name);
      }
    }
    final optsA = <String>[p.name, ...playerDistractors];
    final rotateA = i % optsA.length;
    final rotatedA = [
      ...optsA.sublist(rotateA),
      ...optsA.sublist(0, rotateA),
    ];

    result.add(
      QuizQuestionModel(
        quizId: 'jersey_n2p_${p.team}_${p.number}_$i',
        category: '등번호',
        question: '[${p.team}] No. ${p.number} 등번호의 주인공은?\n(${p.position} · 2026 시즌 기준)',
        options: rotatedA,
        correctIndex: rotatedA.indexOf(p.name),
        difficulty: p.difficulty,
        explanation: '${p.team} ${p.position} ${p.name} 선수의 등번호는 ${p.number}번이에요. (2026 시즌 기준)',
        teamName: p.team,
      ),
    );

    // 2) 유형 B: 선수 이름 보고 등번호 맞히기
    final numDistractors = <int>[];
    final candidateNums = <int>[
      ...sameTeam.map((e) => e.number),
      (p.number + 7) % 100,
      (p.number + 12) % 100,
      (p.number + 23) % 100,
      (p.number + 4) % 100,
    ];
    for (final num in candidateNums) {
      if (numDistractors.length >= 3) break;
      if (num != p.number && !numDistractors.contains(num)) {
        numDistractors.add(num);
      }
    }
    final answerB = 'No. ${p.number}';
    final optsB = <String>[
      answerB,
      ...numDistractors.map((n) => 'No. $n'),
    ];
    final rotateB = (i + 1) % optsB.length;
    final rotatedB = [
      ...optsB.sublist(rotateB),
      ...optsB.sublist(0, rotateB),
    ];

    result.add(
      QuizQuestionModel(
        quizId: 'jersey_p2n_${p.team}_${p.number}_$i',
        category: '등번호',
        question: '[${p.team}] ${p.name} 선수의 등번호는?\n(${p.position} · 2026 시즌 기준)',
        options: rotatedB,
        correctIndex: rotatedB.indexOf(answerB),
        difficulty: p.difficulty,
        explanation: '${p.team} ${p.position} ${p.name} 선수의 등번호는 ${p.number}번이에요. (2026 시즌 기준)',
        teamName: p.team,
      ),
    );
  }

  return result;
}

/// 그라데이션 없는 솔리드 구단 컬러 미니 유니폼 등번호 배지
class IluJerseyNumberBadge extends StatelessWidget {
  final QuizQuestionModel question;
  final bool revealAnswer;

  const IluJerseyNumberBadge({
    super.key,
    required this.question,
    this.revealAnswer = false,
  });

  @override
  Widget build(BuildContext context) {
    final teamName = question.teamName ?? '';
    final teamColor =
        context.read<TeamProvider>().findTeamByName(teamName)?.color ??
        const Color(0xFF131230);
    final isNumberToPlayer = question.quizId.startsWith('jersey_n2p_');
    final answerText = question.options[question.correctIndex];

    String topText = '???';
    String centerText = '??';

    if (isNumberToPlayer) {
      final numMatch = RegExp(r'No\.\s*(\d+)').firstMatch(question.question);
      centerText = numMatch?.group(1) ?? '?';
      topText = revealAnswer ? answerText : '???';
    } else {
      final nameMatch = RegExp(r'\]\s*(.+?)\s*선수의').firstMatch(question.question);
      topText = nameMatch?.group(1) ?? 'PLAYER';
      centerText = revealAnswer
          ? answerText.replaceAll('No. ', '')
          : '??';
    }

    return Center(
      child: SizedBox(
        width: 112,
        height: 112,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(
              size: const Size(112, 112),
              painter: _JerseyPainter(color: teamColor),
            ),
            Positioned(
              top: 26,
              child: Text(
                topText,
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                  color: Colors.white.withValues(alpha: 0.88),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Text(
                centerText,
                style: const TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -1.0,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _JerseyPainter extends CustomPainter {
  final Color color;
  _JerseyPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 120;
    final sy = size.height / 120;
    final path = Path()
      ..moveTo(36 * sx, 14 * sy)
      ..lineTo(48 * sx, 22 * sy)
      ..quadraticBezierTo(60 * sx, 28 * sy, 72 * sx, 22 * sy)
      ..lineTo(84 * sx, 14 * sy)
      ..lineTo(108 * sx, 30 * sy)
      ..lineTo(98 * sx, 52 * sy)
      ..lineTo(86 * sx, 46 * sy)
      ..lineTo(86 * sx, 106 * sy)
      ..quadraticBezierTo(86 * sx, 111 * sy, 81 * sx, 111 * sy)
      ..lineTo(39 * sx, 111 * sy)
      ..quadraticBezierTo(34 * sx, 111 * sy, 34 * sx, 106 * sy)
      ..lineTo(34 * sx, 46 * sy)
      ..lineTo(22 * sx, 52 * sy)
      ..lineTo(12 * sx, 30 * sy)
      ..close();

    final fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final strokePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    canvas.drawPath(path, fillPaint);
    canvas.drawPath(path, strokePaint);
  }

  @override
  bool shouldRepaint(covariant _JerseyPainter oldDelegate) =>
      oldDelegate.color != color;
}
