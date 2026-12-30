import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lockerroom/data/team_mock_exam_data.dart';
import 'package:lockerroom/model/quiz_question_model.dart';
import 'package:lockerroom/page/quiz/mock_exam_review_page.dart';

List<QuizQuestionModel> _makeQuestions(int count) {
  return List.generate(count, (i) {
    final diff = i < 7
        ? 'easy'
        : i < 13
        ? 'medium'
        : 'hard';
    return QuizQuestionModel(
      quizId: 'test_q_$i',
      category: '모의고사',
      question: '${i + 1}번 테스트 문제입니다?',
      options: ['보기A-$i', '보기B-$i', '보기C-$i', '보기D-$i'],
      correctIndex: 1,
      explanation: '${i + 1}번 상세 해설 텍스트입니다.',
      difficulty: diff,
    );
  });
}

void main() {
  group('MockExamReviewPage 2열 빨간 펜 채점 시험지 위젯 테스트', () {
    testWidgets('1쪽 상단 점수(100점 만점)·공유·해설·성적표 버튼이 정상 표시된다', (tester) async {
      final questions = _makeQuestions(19);
      final picks = <int, int>{
        for (var i = 0; i < 19; i++) i: 1, // 전부 정답
      };
      picks[18] = 0; // 마지막 8점짜리 1문항 오답 -> 92/100점

      await tester.pumpWidget(
        MaterialApp(
          home: MockExamReviewPage(
            teamTitle: '두산 베어스',
            teamColor: const Color(0xFF131230),
            questions: questions,
            picks: picks,
            gradeLabel: '1등급',
            rawScore: 92,
            maxRawScore: 100,
            onGoToReport: () {},
          ),
        ),
      );

      // 상단 헤더 & 1쪽 점수
      expect(find.text('두산 베어스 영역'), findsOneWidget);
      expect(find.text('채점 결과 · 92/100점 · O 18 · X 1'), findsOneWidget);
      expect(find.byIcon(Icons.ios_share_rounded), findsOneWidget);
      expect(find.text('해설 ON'), findsOneWidget);
      expect(find.text('성적표 →'), findsOneWidget);

      // 1쪽에는 1~4번만 표시됨 (2열 2×2)
      expect(find.textContaining('1번 테스트 문제입니다?'), findsOneWidget);
      expect(find.textContaining('4번 테스트 문제입니다?'), findsOneWidget);
      expect(find.textContaining('5번 테스트 문제입니다?'), findsNothing);
    });

    testWidgets('해설 ON/OFF 토글 시 해설 문구가 숨겨지고 다시 나타난다', (tester) async {
      final questions = _makeQuestions(4);
      final picks = <int, int>{0: 1, 1: 0, 2: 1, 3: 1}; // 2번 오답

      await tester.pumpWidget(
        MaterialApp(
          home: MockExamReviewPage(
            teamTitle: '두산 베어스 영역',
            teamColor: const Color(0xFF131230),
            questions: questions,
            picks: picks,
            rawScore: 96,
            maxRawScore: 100,
          ),
        ),
      );

      expect(find.textContaining('1번 상세 해설 텍스트입니다.'), findsOneWidget);
      expect(find.text('정답'), findsOneWidget); // 2번 오답 문항에 정답 라벨 표시

      await tester.tap(find.text('해설 ON'));
      await tester.pumpAndSettle();

      expect(find.text('해설 OFF'), findsOneWidget);
      expect(find.textContaining('1번 상세 해설 텍스트입니다.'), findsNothing);

      await tester.tap(find.text('해설 OFF'));
      await tester.pumpAndSettle();

      expect(find.text('해설 ON'), findsOneWidget);
      expect(find.textContaining('1번 상세 해설 텍스트입니다.'), findsOneWidget);
    });

    testWidgets('미응답 문항은 ※ 미응답과 정답 라벨을 함께 표시한다', (tester) async {
      final questions = _makeQuestions(4);
      final picks = <int, int>{0: 1}; // 2~4번 미응답

      await tester.pumpWidget(
        MaterialApp(
          home: MockExamReviewPage(
            teamTitle: '두산 베어스 영역',
            teamColor: const Color(0xFF131230),
            questions: questions,
            picks: picks,
            rawScore: 4,
            maxRawScore: 100,
          ),
        ),
      );

      expect(find.text('※ 미응답'), findsNWidgets(3));
      expect(find.text('정답'), findsNWidgets(3));
    });

    testWidgets('다음 쪽 / 이전 쪽 / OMR 번호 이동이 정상 동작한다', (tester) async {
      final questions = _makeQuestions(19);
      final picks = <int, int>{for (var i = 0; i < 19; i++) i: 1};

      await tester.pumpWidget(
        MaterialApp(
          home: MockExamReviewPage(
            teamTitle: '두산 베어스 영역',
            teamColor: const Color(0xFF131230),
            questions: questions,
            picks: picks,
            rawScore: 100,
            maxRawScore: 100,
          ),
        ),
      );

      // 1쪽 -> 다음 쪽 (2/5)
      await tester.tap(find.text('다음 쪽 (2/5) →'));
      await tester.pumpAndSettle();
      expect(find.textContaining('5번 테스트 문제입니다?'), findsOneWidget);
      expect(find.text('← 이전 쪽'), findsOneWidget);

      // 이전 쪽 -> 1쪽 복귀
      await tester.tap(find.text('← 이전 쪽'));
      await tester.pumpAndSettle();
      expect(find.textContaining('1번 테스트 문제입니다?'), findsOneWidget);

      // 하단 OMR 19번 탭 -> 5쪽 이동 & 마지막 버튼 문구 확인
      await tester.tap(find.text('19'));
      await tester.pumpAndSettle();
      expect(find.textContaining('19번 테스트 문제입니다?'), findsOneWidget);
      expect(find.text('성적표 보기 →'), findsOneWidget);
    });

    testWidgets('성적표 → 버튼 탭 시 onGoToReport 콜백을 호출하고 페이지를 닫는다', (tester) async {
      final questions = _makeQuestions(4);
      final picks = <int, int>{for (var i = 0; i < 4; i++) i: 1};
      bool reportOpened = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => MockExamReviewPage(
                      teamTitle: '두산 베어스 영역',
                      teamColor: const Color(0xFF131230),
                      questions: questions,
                      picks: picks,
                      rawScore: 100,
                      maxRawScore: 100,
                      onGoToReport: () => reportOpened = true,
                    ),
                  ),
                ),
                child: const Text('오픈'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('오픈'));
      await tester.pumpAndSettle();
      expect(find.text('성적표 →'), findsOneWidget);

      await tester.tap(find.text('성적표 →'));
      await tester.pumpAndSettle();

      expect(reportOpened, isTrue);
      expect(find.text('오픈'), findsOneWidget);
    });
  });

  group('모의고사 100점 배점 및 문항 오타 회귀 검증', () {
    test('easy=4, medium=6, hard=8, 응원가=4점 배점이 정확하다', () {
      expect(
        mockExamQuestionPoints(
          QuizQuestionModel(
            quizId: 'e',
            category: 'c',
            question: 'q',
            options: ['1', '2'],
            correctIndex: 0,
            explanation: 'e',
            difficulty: 'easy',
          ),
        ),
        4,
      );
      expect(
        mockExamQuestionPoints(
          QuizQuestionModel(
            quizId: 'm',
            category: 'c',
            question: 'q',
            options: ['1', '2'],
            correctIndex: 0,
            explanation: 'e',
            difficulty: 'medium',
          ),
        ),
        6,
      );
      expect(
        mockExamQuestionPoints(
          QuizQuestionModel(
            quizId: 'h',
            category: 'c',
            question: 'q',
            options: ['1', '2'],
            correctIndex: 0,
            explanation: 'e',
            difficulty: 'hard',
          ),
        ),
        8,
      );
      expect(
        mockExamQuestionPoints(
          QuizQuestionModel(
            quizId: 's',
            category: '응원가',
            question: 'q',
            options: ['1', '2'],
            correctIndex: 0,
            explanation: 'e',
            difficulty: 'hard',
            audioPath: 'assets/audio/test.m4a',
          ),
        ),
        4,
      );
    });

    test('두산 베어스 시즌 요약 문항에 자기 모순(두산을 꺾고)이 없다', () {
      final doosan = kDoosan2026OfficialQuestions;
      final summary = doosan.firstWhere(
        (q) => q.question.contains('한 줄로') || q.question.contains('요약'),
      );
      for (final opt in summary.options) {
        expect(opt.contains('두산을 꺾고'), isFalse, reason: opt);
      }
      expect(
        summary.options.any((opt) => opt.contains('LG를 꺾고')),
        isTrue,
      );
    });
  });
}
