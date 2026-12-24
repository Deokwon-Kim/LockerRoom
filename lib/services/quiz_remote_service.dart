import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:lockerroom/model/quiz_question_model.dart';

/// Firestore 기반 동적 퀴즈 병합 + 오류 제보/문제 제안 서비스
///
/// - `quiz_questions/{quizId}`: 기존 로컬 문제를 덮어쓰거나 신규 문제 추가
/// - `quiz_reports/{id}`: 유저 문구/정답 오류 제보 및 새 문제 제안 접수
/// - 오프라인 또는 권한 오류 시 기존 로컬 문제 세트로 안전 폴백
class QuizRemoteService {
  QuizRemoteService._();
  static final QuizRemoteService instance = QuizRemoteService._();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final Map<String, QuizQuestionModel> _remoteOverrides = {};
  bool _loaded = false;

  bool get isLoaded => _loaded;
  Map<String, QuizQuestionModel> get remoteOverrides =>
      Map.unmodifiable(_remoteOverrides);

  Future<void> syncRemoteQuestions({bool force = false}) async {
    if (_loaded && !force) return;
    try {
      final snap = await _firestore
          .collection('quiz_questions')
          .where('isActive', isEqualTo: true)
          .get();
      _remoteOverrides.clear();
      for (final doc in snap.docs) {
        final d = doc.data();
        final optionsRaw = d['options'];
        if (optionsRaw is! List || optionsRaw.length < 2) continue;
        final model = QuizQuestionModel(
          quizId: doc.id,
          category: (d['category'] as String?) ?? '야구룰',
          question: (d['question'] as String?) ?? '',
          options: optionsRaw.map((e) => e.toString()).toList(),
          correctIndex: (d['correctIndex'] as num?)?.toInt() ?? 0,
          difficulty: (d['difficulty'] as String?) ?? 'medium',
          explanation: (d['explanation'] as String?) ?? '',
        );
        if (model.question.trim().isNotEmpty) {
          _remoteOverrides[doc.id] = model;
        }
      }
      _loaded = true;
    } catch (e) {
      debugPrint('[QuizRemoteService] sync failed (using local fallback): $e');
    }
  }

  /// 로컬 리스트에 Firestore 원격 수정/신규 문제를 병합
  List<QuizQuestionModel> mergeWithLocal(
    String category,
    List<QuizQuestionModel> localList,
  ) {
    if (_remoteOverrides.isEmpty) return localList;
    final byId = <String, QuizQuestionModel>{
      for (final q in localList) q.quizId: q,
    };
    for (final entry in _remoteOverrides.entries) {
      if (category == '랜덤' || entry.value.category == category) {
        byId[entry.key] = entry.value;
      }
    }
    return byId.values.toList();
  }

  /// 유저 오류 제보 / 새 문제 제안 전송
  Future<bool> submitReport({
    required String quizId,
    required String category,
    required String type,
    required String message,
  }) async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid ?? 'anonymous';
      await _firestore.collection('quiz_reports').add({
        'quizId': quizId,
        'category': category,
        'type': type,
        'message': message.trim(),
        'uid': uid,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });
      return true;
    } catch (e) {
      debugPrint('[QuizRemoteService] submitReport failed: $e');
      return false;
    }
  }
}
