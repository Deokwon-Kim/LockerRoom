import 'package:flutter_test/flutter_test.dart';
import 'package:lockerroom/data/mock_exam_badge_data.dart';
import 'package:lockerroom/data/team_mock_exam_data.dart';
import 'package:lockerroom/data/team_mock_exam_official_data.dart';
import 'package:lockerroom/model/quiz_question_model.dart';

void main() {
  group('2026 공식 모의고사 문제 데이터 무결성', () {
    final allTeams = <String, List<QuizQuestionModel>>{
      '두산베어스': kDoosan2026OfficialQuestions,
      ...kOfficial2026MockExamsByTeam,
    };

    test('10개 구단 + 대한민국 총 11개 영역이 모두 32문항씩 존재한다', () {
      expect(allTeams.length, 11);
      for (final entry in allTeams.entries) {
        expect(
          entry.value.length,
          32,
          reason: '${entry.key} 공식 문항 수는 32개여야 합니다.',
        );
      }
    });

    test('모든 문항의 quizId·질문·보기·정답 인덱스·해설이 유효하다', () {
      final globalIds = <String>{};
      for (final entry in allTeams.entries) {
        final team = entry.key;
        for (final q in entry.value) {
          expect(
            globalIds.add(q.quizId),
            isTrue,
            reason: '중복 quizId 발견: ${q.quizId} ($team)',
          );
          expect(
            q.question.trim().isNotEmpty,
            isTrue,
            reason: '빈 문제 문구: ${q.quizId}',
          );
          expect(
            q.options.length,
            greaterThanOrEqualTo(4),
            reason: '보기 개수 부족: ${q.quizId}',
          );
          expect(
            q.options.toSet().length,
            q.options.length,
            reason: '중복 보기 발견: ${q.quizId} -> ${q.options}',
          );
          expect(
            q.options.every((o) => o.trim().isNotEmpty),
            isTrue,
            reason: '빈 보기 텍스트 발견: ${q.quizId}',
          );
          expect(
            q.correctIndex,
            inInclusiveRange(0, q.options.length - 1),
            reason: '잘못된 correctIndex: ${q.quizId}',
          );
          expect(
            q.explanation.trim().isNotEmpty,
            isTrue,
            reason: '빈 해설: ${q.quizId}',
          );
        }
      }
    });

    test('buildTeamOnlyMockExam: KBO 구단과 대한민국 모두 16 + 3 = 19문항을 중복 없이 출제하고 정답을 유지한다', () {
      List<QuizQuestionModel> fakeCheers(String team) => List.generate(
        5,
        (i) => QuizQuestionModel(
          quizId: 'fake_cheer_${team}_$i',
          category: '응원가(인트로)',
          question: '전주를 듣고 선수를 고르시오 $i',
          options: ['선수A$i', '선수B$i', '선수C$i', '선수D$i'],
          correctIndex: 1,
          difficulty: 'easy',
          explanation: '$team 선수B$i',
          teamName: team,
          audioPath: 'audio/fake_$i.m4a',
        ),
      );

      for (final entry in allTeams.entries) {
        final team = entry.key;
        final officialById = {for (final q in entry.value) q.quizId: q};
        final cheers = fakeCheers(team);
        final exam = buildTeamOnlyMockExam(team, extraTeamQuestions: cheers);

        expect(exam.length, 19, reason: '$team 시험지는 19문항이어야 합니다.');
        expect(
          exam.map((q) => q.quizId).toSet().length,
          19,
          reason: '$team 시험지에 중복 문항이 있습니다.',
        );

        final cheerCount = exam.where((q) => q.quizId.startsWith('fake_cheer_')).length;
        expect(cheerCount, 3, reason: '$team 응원가는 정확히 3문항 섞여야 합니다.');

        final written = exam.where((q) => !q.quizId.startsWith('fake_cheer_')).toList();
        expect(
          written.where((q) => q.difficulty == 'easy').length,
          7,
          reason: '$team 필기 하 난이도는 7문항이어야 합니다.',
        );
        expect(
          written.where((q) => q.difficulty == 'medium').length,
          6,
          reason: '$team 필기 중 난이도는 6문항이어야 합니다.',
        );
        expect(
          written.where((q) => q.difficulty == 'hard').length,
          3,
          reason: '$team 필기 상 난이도는 3문항이어야 합니다.',
        );

        final totalPoints = exam.fold<int>(0, (sum, q) => sum + mockExamQuestionPoints(q));
        expect(
          totalPoints,
          kMockExamMaxRawScore,
          reason: '$team 시험지 총점은 100점 만점이어야 합니다.',
        );

        // 보기 셔플 이후에도 정답 텍스트가 원본과 일치하는지 검증
        for (final q in exam) {
          final original = officialById[q.quizId];
          if (original == null) continue;
          expect(
            q.options[q.correctIndex],
            original.options[original.correctIndex],
            reason: '셔플 후 정답 불일치: ${q.quizId}',
          );
        }
      }
    });
  });

  group('모의고사 뱃지 데이터', () {
    test('뱃지 5종이 중복 ID 없이 정의되고 칭호 템플릿을 정상 치환한다', () {
      expect(kMockExamBadges.length, 5);
      expect(kMockExamBadges.map((b) => b.id).toSet().length, 5);

      for (final b in kMockExamBadges) {
        expect(b.name.isNotEmpty, isTrue);
        expect(b.condition.isNotEmpty, isTrue);
        expect(b.assetPath.startsWith('assets/images/mock_badges/'), isTrue);
        expect(findMockExamBadge(b.id)?.id, b.id);
      }

      expect(findMockExamBadge('mock_grade1')!.buildTitle('두산'), '2026 두산 1등급');
      expect(findMockExamBadge('mock_perfect')!.buildTitle('대한민국'), '2026 대한민국 만점 성덕');
      expect(findMockExamBadge('mock_top1')!.buildTitle('LG'), '2026 LG 수석');
      expect(findMockExamBadge('not_exists'), isNull);
    });
  });
}
