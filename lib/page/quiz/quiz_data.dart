import 'package:lockerroom/data/jersey_number_data.dart';
import 'package:lockerroom/model/quiz_question_model.dart';
import 'package:lockerroom/page/quiz/kbo_history_quiz.dart';
import 'package:lockerroom/services/quiz_remote_service.dart';

class QuizData {
  static const String version = '1.0.0';
  static final DateTime lastUpdated = DateTime(2025, 12, 01);

  static Map<String, List<QuizQuestionModel>> getAllQuestions() {
    final svc = QuizRemoteService.instance;
    return {
      'KBO역사': svc.mergeWithLocal('KBO역사', kboHistoryQuestions),
      '야구룰': svc.mergeWithLocal('야구룰', baseballRuelQuestions),
      '선수퀴즈': svc.mergeWithLocal('선수퀴즈', playerQuestions),
      '등번호': svc.mergeWithLocal('등번호', buildJerseyNumberQuestions()),
      '기록': svc.mergeWithLocal('기록', statsQuestions),
      '응원가(인트로)': svc.mergeWithLocal(
        '응원가(인트로)',
        cheerSongQuestions.where((q) => q.category == '응원가(인트로)').toList(),
      ),
      '응원가(가사)': svc.mergeWithLocal(
        '응원가(가사)',
        cheerSongQuestions.where((q) => q.category == '응원가(가사)').toList(),
      ),
      '랜덤': svc.mergeWithLocal('랜덤', randomQuestions),
    };
  }

  // 카테고리별 문제 가져오기
  static List<QuizQuestionModel> getByCategory(String category) {
    final svc = QuizRemoteService.instance;
    if (category == '응원가(인트로)' || category == '응원가(가사)') {
      return svc.mergeWithLocal(
        category,
        cheerSongQuestions.where((q) => q.category == category).toList(),
      );
    }
    if (category == '응원가') {
      final intro = svc.mergeWithLocal(
        '응원가(인트로)',
        cheerSongQuestions.where((q) => q.category == '응원가(인트로)').toList(),
      );
      final lyrics = svc.mergeWithLocal(
        '응원가(가사)',
        cheerSongQuestions.where((q) => q.category == '응원가(가사)').toList(),
      );
      return [...intro, ...lyrics];
    }
    return getAllQuestions()[category] ?? [];
  }

  // 랜덤 문제 가져오기
  static List<QuizQuestionModel> getRandomQuestions(int count) {
    final allQuestions = <QuizQuestionModel>[];
    getAllQuestions().values.forEach((questions) {
      allQuestions.addAll(questions);
    });

    allQuestions.shuffle();
    return allQuestions.take(count).toList();
  }

  // 난이도별 문제 가져오기
  static List<QuizQuestionModel> getByDifficulty(String difficulty) {
    final allQuestions = <QuizQuestionModel>[];
    getAllQuestions().values.forEach((questions) {
      allQuestions.addAll(questions.where((q) => q.difficulty == difficulty));
    });

    return allQuestions;
  }

  // 카테고리 + 난이도별 문제 가져오기 (선택한 난이도만 출제)
  static List<QuizQuestionModel> getByCategoryAndDifficulty(
    String category, {
    String difficulty = 'all',
    int minCount = 10,
  }) {
    final base = category == '랜덤'
        ? getAllQuestions().values.expand((e) => e).toList()
        : getByCategory(category);
    if (difficulty == 'all' || difficulty.isEmpty) {
      return base;
    }
    final filtered = base.where((q) => q.difficulty == difficulty).toList();
    return filtered.isEmpty ? base : filtered;
  }

  static String getDifficultyLabel(String difficulty) {
    switch (difficulty) {
      case 'easy':
        return '쉬움';
      case 'medium':
        return '보통';
      case 'hard':
        return '어려움';
      default:
        return '전체';
    }
  }

  // 전체 문제 개수
  static int getTotalQuestionCount() {
    return getAllQuestions().values.fold(0, (sum, list) => sum + list.length);
  }

  // 카테고리별 문제 개수
  static int getCategoryQuestionCount(String category) {
    return getByCategory(category).length;
  }
}
