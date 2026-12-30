import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FirestoreConstants {
  static const String _testCollectionPrefKey = 'debug_use_test_quiz_collections';
  static const String _devEmail = 'kdw0032@gmail.com';

  /// 디버그 빌드 또는 릴리즈 환경의 개발자 계정 여부
  static bool get canUseTestCollections =>
      kDebugMode || FirebaseAuth.instance.currentUser?.email == _devEmail;

  /// 테스트 컬렉션 분리 사용 여부 (디버그 또는 개발자 계정에서만 ON/OFF 가능)
  static bool _useTestCollections = false;
  static bool get useTestCollections =>
      canUseTestCollections && _useTestCollections;

  static Future<void> loadTestCollectionMode() async {
    if (!canUseTestCollections) return;
    final prefs = await SharedPreferences.getInstance();
    _useTestCollections = prefs.getBool(_testCollectionPrefKey) ?? false;
  }

  static Future<void> setUseTestCollections(bool enabled) async {
    if (!canUseTestCollections) return;
    _useTestCollections = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_testCollectionPrefKey, enabled);
  }

  /// 퀴즈 문제 컬렉션 (운영: quizzes / 테스트: quizzes_test)
  static String get quizzes => useTestCollections ? 'quizzes_test' : 'quizzes';

  /// 퀴즈 결과 루트 컬렉션 (운영: quiz_results / 테스트: quiz_results_test)
  static String get quizResults =>
      useTestCollections ? 'quiz_results_test' : 'quiz_results';

  /// 퀴즈 결과 서브 컬렉션 (운영: results / 테스트: results_test)
  /// collectionGroup 쿼리 시 환경 분리를 위해 필요합니다.
  static String get quizResultsSub =>
      useTestCollections ? 'results_test' : 'results';

  /// 퀴즈 챔피언(트로피) 컬렉션
  static String get trophies =>
      useTestCollections ? 'quiz_champions_test' : 'quiz_champions';

  /// 모의고사 영역 석차 컬렉션 (운영: mock_exam_rankings / 테스트: mock_exam_rankings_test)
  static String get mockExamRankings =>
      useTestCollections ? 'mock_exam_rankings_test' : 'mock_exam_rankings';

  /// 모의고사 개인 응시 기록장 컬렉션 (운영: mock_exam_history / 테스트: mock_exam_history_test)
  static String get mockExamHistory =>
      useTestCollections ? 'mock_exam_history_test' : 'mock_exam_history';

  /// 필요 시 사용자 데이터 등에 대해서도 세분화 가능
  // static String get users => kDebugMode ? 'users_test' : 'users';
}
