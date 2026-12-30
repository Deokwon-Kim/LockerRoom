import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:lockerroom/model/quiz_question_model.dart';
import 'package:lockerroom/model/quiz_result_model.dart';
import 'package:lockerroom/page/quiz/quiz_data.dart';
import 'package:lockerroom/utils/quiz_season_utils.dart';
import 'package:lockerroom/const/firestore_constants.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum QuizMode { normal, threeOut, practice }

enum HitType { none, single, double, triple, homeRun, out }

class WrongQuizReviewItem {
  final QuizQuestionModel question;
  final int? selectedOptionIndex;

  const WrongQuizReviewItem({
    required this.question,
    required this.selectedOptionIndex,
  });
}

class QuizProvider extends ChangeNotifier {
  static const int defaultQuestionSeconds = 15;

  List<QuizQuestionModel> _allQuestions = [];
  List<QuizQuestionModel> _currentQuestions = [];
  List<QuizResultModel> _myHistory = [];
  int _currentQuestionIndex = 0;
  Map<int, int> _userAnswers = {};
  Map<int, bool> _answerCorrectness = {};
  bool _isLoading = false;
  String? _selectedCategory;
  DateTime? _quizStartTime;
  DateTime? _questionStartTime;
  int _speedBonus = 0;
  bool _showExplanation = false;

  // 점수 상세
  int _currentCombo = 0;
  int _maxCombo = 0;
  int _baseScore = 0; // 맞힌 개수 * 10
  int _difficultyBonus = 0; // hard:+10, medium:+5
  int _comboBonus = 0; // 3콤보:+5, 5콤보:+10, 10콤보:+30
  int _runBonus = 0; // 홈인 득점 보너스 (+15 per run)
  int _clutchBonus = 0; // 9회말 2사 만루 2X 클러치 보너스

  // 야구 게임화 상태
  QuizMode _mode = QuizMode.normal;
  bool _isWrongReviewMode = false;
  final List<int?> _previousWrongSelections = [];
  int _outs = 0;
  List<bool> _bases = [false, false, false]; // 1루, 2루, 3루
  int _inning = 1;
  int _atBats = 0;
  int _hits = 0;
  int _doubles = 0;
  int _triples = 0;
  int _homeRuns = 0;
  int _rbi = 0;
  int _runs = 0;
  int _clutchHits = 0;
  int _twoOutSurvivalStreak = 0;
  double _totalResponseSeconds = 0.0;
  HitType _lastHitType = HitType.none;
  int _lastRunsScored = 0;
  bool _lastWasClutch = false;

  // 타이머 & 찬스 카드 (게임당 각 1회)
  Timer? _questionTimer;
  bool _waitingForAudio = false;
  bool get isWaitingForAudio => _waitingForAudio;
  int _remainingSeconds = defaultQuestionSeconds;
  int _extraTimeSeconds = 0;
  bool _isTimedOut = false;
  bool _usedTimeout = false;
  int _videoReviewUseCount = 0;
  bool _usedAdVideoRefill = false;
  bool _isDefendingBattingKing = false;
  bool _usedPinchHitter = false;
  String? _lastRechargedChanceName;
  Set<int> _eliminatedOptions = {};
  final Set<String> _sessionQuestionIds = {};
  bool _isReplenishing = false;

  // Firestroe
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // 게터
  List<QuizQuestionModel> get currentQuestions => _currentQuestions;
  List<QuizResultModel> get myHistory => _myHistory;
  int get currentQuestionsIndex => _currentQuestionIndex;
  QuizQuestionModel? get currentQuestion =>
      _currentQuestions.isNotEmpty &&
          _currentQuestionIndex < _currentQuestions.length
      ? _currentQuestions[_currentQuestionIndex]
      : null;
  int get totalQuestions => _currentQuestions.length;
  bool get isLoading => _isLoading;
  String? get selectedCategory => _selectedCategory;
  bool get showExplanation => _showExplanation;

  // 게임화 게터
  static const int completeGameHits = 27;
  static const int completeGameBonus = 500;

  QuizMode get mode => _mode;
  bool get isThreeOutMode => _mode == QuizMode.threeOut;
  bool get isPracticeMode => _mode == QuizMode.practice;
  bool get isRookieUser => _myHistory.length < 3;
  int get outs => _outs;
  List<bool> get bases => List.unmodifiable(_bases);
  int get inning => _inning;
  int get remainingSeconds => _remainingSeconds;
  bool get isTimedOut => _isTimedOut;
  bool get isCompleteGame =>
      _mode == QuizMode.threeOut && _atBats >= completeGameHits;
  bool get isShutout => isCompleteGame && _outs == 0;
  bool get isGameOver =>
      _mode == QuizMode.threeOut &&
      (_outs >= 3 || _atBats >= completeGameHits);
  int get currentQuestionSeconds {
    if (_mode != QuizMode.threeOut) return defaultQuestionSeconds;
    if (_inning >= 7) return 9;
    if (_inning >= 4) return 12;
    return defaultQuestionSeconds;
  }

  String get pitcherPhaseLabel {
    if (_inning >= 7) return '마무리';
    if (_inning >= 4) return '필승조';
    return '선발';
  }

  bool get isTwoOuts => _outs == 2;
  bool get isBasesLoaded => _bases[0] && _bases[1] && _bases[2];
  bool get isClutchTime => isTwoOuts && isBasesLoaded;
  bool get isDefendingBattingKing => _isDefendingBattingKing;
  int get maxVideoReviewUses => _isDefendingBattingKing ? 2 : 1;
  int get remainingVideoReviewUses =>
      (maxVideoReviewUses - _videoReviewUseCount).clamp(0, maxVideoReviewUses);
  bool get usedVideoReview => _videoReviewUseCount >= maxVideoReviewUses;
  bool get usedAdVideoRefill => _usedAdVideoRefill;
  bool get usedPinchHitter => _usedPinchHitter;
  bool get usedTimeout => _usedTimeout;
  String? get lastRechargedChanceName => _lastRechargedChanceName;
  Set<int> get eliminatedOptions => Set.unmodifiable(_eliminatedOptions);
  HitType get lastHitType => _lastHitType;
  int get lastRunsScored => _lastRunsScored;
  bool get lastWasClutch => _lastWasClutch;
  int get runs => _runs;
  int get rbi => _rbi;
  int get homeRuns => _homeRuns;
  int get hits => _hits;
  int get atBats => _atBats;
  int get currentAtBats => _atBats;
  int get currentHits => _hits;
  double get currentBattingAverage => _atBats > 0 ? _hits / _atBats : 0.0;
  String get formattedBattingAverage =>
      QuizResultModel.formatBattingAverage(currentBattingAverage, _atBats);

  // 점수 세부 정보 게터
  int get currentCombo => _currentCombo;
  int get maxCombo => _maxCombo;
  int get baseScore => _baseScore;
  int get difficultyBonus => _difficultyBonus;
  int get comboBonus => _comboBonus;
  int get runBonus => _runBonus;
  int get clutchBonus => _clutchBonus;
  bool get isWrongReviewMode => _isWrongReviewMode;
  int? get currentPreviousWrongSelection =>
      (_isWrongReviewMode &&
          _currentQuestionIndex < _previousWrongSelections.length)
      ? _previousWrongSelections[_currentQuestionIndex]
      : null;

  /// 틀리거나 시간 초과한 문제 목록 (오답 복습용)
  List<WrongQuizReviewItem> get wrongReviewItems {
    final items = <WrongQuizReviewItem>[];
    for (int i = 0; i < _currentQuestions.length; i++) {
      if (_answerCorrectness[i] == false) {
        items.add(
          WrongQuizReviewItem(
            question: _currentQuestions[i],
            selectedOptionIndex: _userAnswers[i],
          ),
        );
      }
    }
    return items;
  }

  // 진행도 (0.0 ~ 1.0)
  double get progress {
    if (_currentQuestions.isEmpty) return 0.0;
    return (_currentQuestionIndex + 1) / _currentQuestions.length;
  }

  // 퀴즈 완료 여부
  bool get isQuizCompleted =>
      isGameOver || _currentQuestionIndex >= _currentQuestions.length;

  // 현재 문제의 사용자 답변
  int? get currentAnswer => _userAnswers[_currentQuestionIndex];

  // 현재 문제 정답 여부
  bool? get isCurrentAnswerCorrect => _answerCorrectness[_currentQuestionIndex];

  // 정답 개수
  int get correctCount =>
      _answerCorrectness.values.where((v) => v == true).length;

  // 오답 개수
  int get incorrectCount =>
      _answerCorrectness.values.where((v) => v == false).length;

  // 최종 점수 (모든 보너스 합산)
  int get score {
    return _baseScore +
        _difficultyBonus +
        _comboBonus +
        _speedBonus +
        _runBonus +
        _clutchBonus;
  }

  void setDefendingBattingKing(bool value) {
    if (_isDefendingBattingKing == value) return;
    _isDefendingBattingKing = value;
    notifyListeners();
  }

  void _resetSessionState(QuizMode mode) {
    _stopQuestionTimer();
    _mode = mode;
    _isWrongReviewMode = false;
    _previousWrongSelections.clear();
    _currentQuestionIndex = 0;
    _userAnswers.clear();
    _answerCorrectness.clear();
    _quizStartTime = DateTime.now();
    _showExplanation = false;

    _currentCombo = 0;
    _maxCombo = 0;
    _baseScore = 0;
    _difficultyBonus = 0;
    _comboBonus = 0;
    _speedBonus = 0;
    _runBonus = 0;
    _clutchBonus = 0;
    _questionStartTime = DateTime.now();

    _outs = 0;
    _bases = [false, false, false];
    _inning = 1;
    _atBats = 0;
    _hits = 0;
    _doubles = 0;
    _triples = 0;
    _homeRuns = 0;
    _rbi = 0;
    _runs = 0;
    _clutchHits = 0;
    _twoOutSurvivalStreak = 0;
    _totalResponseSeconds = 0.0;
    _lastHitType = HitType.none;
    _lastRunsScored = 0;
    _lastWasClutch = false;

    _remainingSeconds = currentQuestionSeconds;
    _extraTimeSeconds = 0;
    _isTimedOut = false;
    _videoReviewUseCount = 0;
    _usedAdVideoRefill = false;
    _usedPinchHitter = false;
    _usedTimeout = false;
    _lastRechargedChanceName = null;
    _eliminatedOptions.clear();
  }

  void _startQuestionTimer() {
    _stopQuestionTimer();
    if (_mode != QuizMode.threeOut) {
      _waitingForAudio = false;
      return;
    }
    _remainingSeconds = currentQuestionSeconds;
    _extraTimeSeconds = 0;
    _isTimedOut = false;

    // 응원가(오디오) 문제는 최초 자동 재생이 끝난 뒤에 카운트다운 시작
    final hasAudio =
        currentQuestion?.audioPath != null &&
        currentQuestion!.audioPath!.isNotEmpty;
    if (hasAudio) {
      _waitingForAudio = true;
      notifyListeners();
      return;
    }

    _waitingForAudio = false;
    _beginCountdownTick();
  }

  void _beginCountdownTick() {
    _stopQuestionTimer();
    if (_mode != QuizMode.threeOut || _showExplanation || isGameOver) return;
    _questionTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_showExplanation || isGameOver) {
        timer.cancel();
        return;
      }
      if (_remainingSeconds > 1) {
        _remainingSeconds--;
        notifyListeners();
      } else {
        _remainingSeconds = 0;
        timer.cancel();
        _handleTimeout();
      }
    });
  }

  /// 최초 응원가 자동 재생 완료(또는 재생 실패) 시 카운트다운 시작.
  /// 이미 시작된 이후 수동으로 다시 듣기를 눌러도 카운트는 멈추거나 초기화되지 않는다.
  void startTimerAfterAutoAudio() {
    if (!_waitingForAudio) return;
    _waitingForAudio = false;
    if (_mode != QuizMode.threeOut || _showExplanation || isGameOver) {
      notifyListeners();
      return;
    }
    _remainingSeconds = currentQuestionSeconds;
    _questionStartTime = DateTime.now();
    _beginCountdownTick();
    notifyListeners();
  }

  void _stopQuestionTimer() {
    _questionTimer?.cancel();
    _questionTimer = null;
  }

  void _handleTimeout() {
    if (_showExplanation || isGameOver || currentQuestion == null) return;
    _isTimedOut = true;
    _atBats++;
    _answerCorrectness[_currentQuestionIndex] = false;
    _currentCombo = 0;
    _outs++;
    _lastHitType = HitType.out;
    _lastRunsScored = 0;
    _lastWasClutch = false;
    _updateInningAndPhaseOnAtBat();
    _showExplanation = true;
    notifyListeners();
  }

  void _updateInningAndPhaseOnAtBat() {
    if (_mode != QuizMode.threeOut) return;
    final prevInning = _inning;
    _inning = (_atBats >= completeGameHits) ? 9 : (1 + (_atBats ~/ 3));
    if (_atBats == completeGameHits && _outs < 3) {
      _clutchBonus += completeGameBonus;
    }
    if (_outs < 3 &&
        ((prevInning < 4 && _inning >= 4) ||
            (prevInning < 7 && _inning >= 7))) {
      if (_currentQuestionIndex + 1 < _currentQuestions.length) {
        final removed = _currentQuestions.sublist(_currentQuestionIndex + 1);
        for (final q in removed) {
          _sessionQuestionIds.remove(q.quizId);
        }
        _currentQuestions.removeRange(
          _currentQuestionIndex + 1,
          _currentQuestions.length,
        );
      }
      _replenishQuestionsIfNeeded(force: true);
    }
  }

  String _selectedDifficulty = 'all';
  String get selectedDifficulty => _selectedDifficulty;

  // ====== 오답 복습 모드 시작 ======
  void startWrongReview(String category, List<WrongQuizReviewItem> items) {
    _resetSessionState(QuizMode.normal);
    _isWrongReviewMode = true;
    _selectedCategory = category;
    _currentQuestions = items.map((e) => e.question).toList();
    _allQuestions = List.from(_currentQuestions);
    _previousWrongSelections
      ..clear()
      ..addAll(items.map((e) => e.selectedOptionIndex));
    _isLoading = false;
    notifyListeners();
  }

  final Random _optionRng = Random();

  /// 보기 순서(①②③④)를 무작위로 섞고 정답 인덱스도 함께 갱신한다.
  /// - 'O/X', '모두 정답', 번호를 직접 참조하는 보기('1번과 2번' 등)는 섞지 않음.
  QuizQuestionModel _shuffleQuestionOptions(QuizQuestionModel q) {
    if (q.options.length < 2 ||
        q.correctIndex < 0 ||
        q.correctIndex >= q.options.length) {
      return q;
    }
    final normalized = q.options.map((e) => e.trim()).toList();
    if (normalized.length == 2 &&
        ((normalized.contains('O') && normalized.contains('X')) ||
            (normalized.contains('○') && normalized.contains('×')))) {
      return q;
    }
    final hasPositionalRef = q.options.any(
      (opt) => RegExp(r'(모두\s*정답|위\s*모두|없다|없음|[1-4]번|[①②③④])').hasMatch(opt),
    );
    if (hasPositionalRef) return q;

    final answerText = q.options[q.correctIndex];
    final shuffled = List<String>.from(q.options)..shuffle(_optionRng);
    final newCorrectIdx = shuffled.indexOf(answerText);
    if (newCorrectIdx < 0) return q;
    return q.copyWith(options: shuffled, correctIndex: newCorrectIdx);
  }

  List<QuizQuestionModel> _pickInitialQuestions({
    required List<QuizQuestionModel> candidates,
    required List<QuizQuestionModel> allPool,
    required List<String> lastPlayedIds,
    required int targetCount,
    required QuizMode mode,
  }) {
    final shuffledCandidates = List<QuizQuestionModel>.from(candidates)
      ..shuffle();
    final excluded = allPool
        .where((q) => lastPlayedIds.contains(q.quizId))
        .toList()
      ..shuffle();

    if (mode != QuizMode.threeOut) {
      if (shuffledCandidates.length >= targetCount) {
        return shuffledCandidates
            .take(targetCount)
            .map(_shuffleQuestionOptions)
            .toList();
      }
      final result = [...shuffledCandidates];
      final needed = targetCount - result.length;
      result.addAll(excluded.take(needed));
      return result.map(_shuffleQuestionOptions).toList();
    }

    // 3아웃 서바이벌 1~3회 선발 구간(초반 6문항):
    // 선발 = easy 우선 (미출제 easy 부족 시 이미 푼 easy에서 보충),
    // 전체 풀에 easy가 모자랄 때만 medium -> hard 순으로 채운다.
    // (4~6회 필승조 = medium, 7~9회 마무리 = hard는 _replenishQuestionsIfNeeded에서 처리)
    List<QuizQuestionModel> pickAllByDifficulty(String diff, int need) {
      if (need <= 0) return const [];
      final fromCand = shuffledCandidates
          .where((q) => q.difficulty == diff)
          .toList();
      if (fromCand.length >= need) {
        return fromCand.take(need).toList();
      }
      final fromExcl = excluded.where((q) => q.difficulty == diff).toList();
      return [...fromCand, ...fromExcl.take(need - fromCand.length)];
    }

    final result = <QuizQuestionModel>[];
    for (final diff in const ['easy', 'medium', 'hard']) {
      if (result.length >= targetCount) break;
      result.addAll(pickAllByDifficulty(diff, targetCount - result.length));
    }

    return result.take(targetCount).map(_shuffleQuestionOptions).toList();
  }

  // ====== 퀴즈 시작 ======
  Future<void> startQuiz(
    String category, {
    int questionCount = 10,
    QuizMode mode = QuizMode.normal,
    String difficulty = 'all',
    bool? isDefendingBattingKing,
  }) async {
    final effectiveDifficulty = mode == QuizMode.threeOut ? 'all' : difficulty;
    _selectedDifficulty = effectiveDifficulty;
    if (isDefendingBattingKing != null) {
      _isDefendingBattingKing = isDefendingBattingKing;
    }
    if (category == '랜덤') {
      await startRandomQuiz(
        questionCount: mode == QuizMode.threeOut ? 6 : questionCount,
        mode: mode,
        difficulty: effectiveDifficulty,
        isDefendingBattingKing: _isDefendingBattingKing,
      );
      return;
    }

    _isLoading = true;
    notifyListeners();

    try {
      _selectedCategory = category;
      final targetCount = mode == QuizMode.threeOut ? 6 : questionCount;

      // 로컬 데이터에서 문제 가져오기 (난이도 필터 적용 + quizId 중복 제거)
      final rawQuestions = QuizData.getByCategoryAndDifficulty(
        category,
        difficulty: effectiveDifficulty,
        minCount: targetCount,
      );
      final seenIds = <String>{};
      _allQuestions = rawQuestions.where((q) => seenIds.add(q.quizId)).toList();

      final user = _auth.currentUser;
      List<String> lastPlayedIds = [];

      // Firestore에서 직전에 푼 문제 ID 조회
      if (user != null) {
        try {
          final doc = await _firestore
              .collection('users')
              .doc(user.uid)
              .collection('quiz_data')
              .doc('last_played')
              .get();

          if (doc.exists) {
            lastPlayedIds = List<String>.from(doc.data()?['ids'] ?? []);
          }
        } catch (e) {
          print('직전 기록 조회 실패:$e');
        }
      }

      // 직전에 푼 문제 제외히고 후보 추리기
      var candidates = _allQuestions
          .where((q) => !lastPlayedIds.contains(q.quizId))
          .toList();

      _currentQuestions = _pickInitialQuestions(
        candidates: candidates,
        allPool: _allQuestions,
        lastPlayedIds: lastPlayedIds,
        targetCount: targetCount,
        mode: mode,
      );

      _sessionQuestionIds
        ..clear()
        ..addAll(_currentQuestions.map((q) => q.quizId));

      _resetSessionState(mode);
      _startQuestionTimer();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ==== 랜덤 퀴즈 시작(오늘의 퀴즈) ====
  Future<void> startRandomQuiz({
    int questionCount = 10,
    QuizMode mode = QuizMode.normal,
    String difficulty = 'all',
    bool? isDefendingBattingKing,
  }) async {
    final effectiveDifficulty = mode == QuizMode.threeOut ? 'all' : difficulty;
    _selectedDifficulty = effectiveDifficulty;
    if (isDefendingBattingKing != null) {
      _isDefendingBattingKing = isDefendingBattingKing;
    }
    _isLoading = true;
    notifyListeners();

    try {
      _selectedCategory = '랜덤';
      final targetCount = mode == QuizMode.threeOut ? 6 : questionCount;

      final user = _auth.currentUser;
      List<String> lastPlayedIds = [];

      // Firestore에서 직전 기록 조회
      if (user != null) {
        try {
          final doc = await _firestore
              .collection('users')
              .doc(user.uid)
              .collection('quiz_data')
              .doc('last_played')
              .get();

          if (doc.exists) {
            lastPlayedIds = List<String>.from(doc.data()?['ids'] ?? []);
          }
        } catch (e) {
          debugPrint('직전 기록 조회 실패: $e');
        }
      }

      // 모든 카테고리에서 가져오기 (난이도 필터 적용 + quizId 중복 제거)
      final rawQuestions = QuizData.getByCategoryAndDifficulty(
        '랜덤',
        difficulty: effectiveDifficulty,
        minCount: targetCount,
      );
      final seenIds = <String>{};
      final allQuestions = rawQuestions
          .where((q) => seenIds.add(q.quizId))
          .toList();
      _allQuestions = allQuestions;

      // 직전에 푼 문제 제외
      final candidates = allQuestions
          .where((q) => !lastPlayedIds.contains(q.quizId))
          .toList();

      _currentQuestions = _pickInitialQuestions(
        candidates: candidates,
        allPool: allQuestions,
        lastPlayedIds: lastPlayedIds,
        targetCount: targetCount,
        mode: mode,
      );

      _sessionQuestionIds
        ..clear()
        ..addAll(_currentQuestions.map((q) => q.quizId));

      _resetSessionState(mode);
      _startQuestionTimer();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ==== 답변 선택 ====
  void selectAnswer(int optionIndex) {
    if (currentQuestion == null || _showExplanation || isGameOver) return;
    _stopQuestionTimer();
    _lastRechargedChanceName = null;

    // 답변 저장
    _userAnswers[_currentQuestionIndex] = optionIndex;
    _atBats++;

    final elapsedRaw = _questionStartTime != null
        ? DateTime.now().difference(_questionStartTime!).inMilliseconds / 1000.0
        : 10.0;
    final elapsed = (elapsedRaw - _extraTimeSeconds).clamp(0.0, 60.0);
    _totalResponseSeconds += elapsed;

    // 정답 체크
    final isCorrect = optionIndex == currentQuestion!.correctIndex;
    _answerCorrectness[_currentQuestionIndex] = isCorrect;

    // === 점수 및 진루 계산 로직 ===
    if (isCorrect) {
      final wasClutch = isClutchTime;
      final difficulty = currentQuestion!.difficulty;

      // 1. 기본 점수 (+10)
      int questionPoints = 10;
      _baseScore += 10;

      // 2. 난이도 보너스 (hard:+10, medium:+5)
      if (difficulty == 'hard') {
        _difficultyBonus += 10;
        questionPoints += 10;
      } else if (difficulty == 'medium') {
        _difficultyBonus += 5;
        questionPoints += 5;
      }

      // 3. 콤보 보너스
      _currentCombo++;
      if (_currentCombo > _maxCombo) _maxCombo = _currentCombo;

      if (_currentCombo == 3) {
        _comboBonus += 5;
      } else if (_currentCombo == 5) {
        _comboBonus += 10;
      } else if (_currentCombo == 10) {
        _comboBonus += 30;
      }

      // 4. 스피드 보너스
      if (_questionStartTime != null) {
        if (elapsed <= 5) {
          _speedBonus += 10;
          questionPoints += 10;
        } else if (elapsed <= 10) {
          _speedBonus += 5;
          questionPoints += 5;
        }
      }

      // 5. 타격 판정 및 주자 진루
      // - 홈런: 10연속 안타 또는 (hard && 2.5초 이내)
      // - 3루타: 5연속 안타 이상 또는 (hard && 4.0초 이내)
      // - 2루타: 3연속 안타 이상 또는 hard 또는 (medium && 2.5초 이내)
      // - 1루타: 그 외 일반 정답
      final HitType hitType;
      final int basesToAdvance;
      if (_currentCombo >= 10 || (difficulty == 'hard' && elapsed <= 2.5)) {
        hitType = HitType.homeRun;
        basesToAdvance = 4;
      } else if (_currentCombo >= 5 ||
          (difficulty == 'hard' && elapsed <= 4.0)) {
        hitType = HitType.triple;
        basesToAdvance = 3;
      } else if (_currentCombo >= 3 ||
          difficulty == 'hard' ||
          (difficulty == 'medium' && elapsed <= 2.5)) {
        hitType = HitType.double;
        basesToAdvance = 2;
      } else {
        hitType = HitType.single;
        basesToAdvance = 1;
      }

      // 5연속 안타 마일스톤 달성 시 소모한 찬스 카드 1장 재충전
      if (_currentCombo >= 5 && _currentCombo % 5 == 0) {
        if (_videoReviewUseCount > 0) {
          _videoReviewUseCount--;
          _lastRechargedChanceName = '비디오 판독';
        } else if (_usedPinchHitter) {
          _usedPinchHitter = false;
          _lastRechargedChanceName = '대타 기용';
        } else if (_mode == QuizMode.threeOut && _usedTimeout) {
          _usedTimeout = false;
          _lastRechargedChanceName = '작전 타임';
        }
      }

      _hits++;
      if (hitType == HitType.double) _doubles++;
      if (hitType == HitType.triple) _triples++;
      if (hitType == HitType.homeRun) _homeRuns++;

      final runsScored = _advanceRunners(basesToAdvance);
      _rbi += runsScored;
      _runs += runsScored;
      final runPts = runsScored * 15;
      _runBonus += runPts;
      questionPoints += runPts;

      // 6. 9회말 2사 만루 클러치 2X 보너스
      if (wasClutch) {
        _clutchHits++;
        _clutchBonus += questionPoints;
        _lastWasClutch = true;
      } else {
        _lastWasClutch = false;
      }

      if (_outs == 2) {
        _twoOutSurvivalStreak++;
      }

      _lastHitType = hitType;
      _lastRunsScored = runsScored;
    } else {
      // 오답 시 콤보 리셋 및 아웃 증가
      _currentCombo = 0;
      _outs++;
      _lastHitType = HitType.out;
      _lastRunsScored = 0;
      _lastWasClutch = false;
    }

    _updateInningAndPhaseOnAtBat();

    // 해설 표시
    _showExplanation = true;

    notifyListeners();
  }

  int _advanceRunners(int basesToAdvance) {
    int runsScored = 0;
    final nextBases = [false, false, false];

    for (int i = 2; i >= 0; i--) {
      if (_bases[i]) {
        final nextPos = i + basesToAdvance;
        if (nextPos >= 3) {
          runsScored++;
        } else {
          nextBases[nextPos] = true;
        }
      }
    }

    if (basesToAdvance >= 4) {
      runsScored++;
    } else {
      nextBases[basesToAdvance - 1] = true;
    }

    _bases = nextBases;
    return runsScored;
  }

  void pauseTimerForAd() {
    _stopQuestionTimer();
  }

  void resumeTimerAfterAd() {
    if (_mode != QuizMode.threeOut || _showExplanation || isGameOver) return;
    _questionTimer?.cancel();
    _questionTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_showExplanation || isGameOver) {
        timer.cancel();
        return;
      }
      if (_remainingSeconds > 1) {
        _remainingSeconds--;
        notifyListeners();
      } else {
        _remainingSeconds = 0;
        timer.cancel();
        _handleTimeout();
      }
    });
  }

  bool refillVideoReviewByAd() {
    if (_usedAdVideoRefill || _videoReviewUseCount <= 0) return false;
    _videoReviewUseCount--;
    _usedAdVideoRefill = true;
    notifyListeners();
    return true;
  }

  // ==== 야구 찬스 카드 3종 (경기당 각 1회, 디펜딩 타격왕은 비디오 판독 2회) ====
  bool useVideoReview() {
    if (isGameOver ||
        usedVideoReview ||
        _showExplanation ||
        currentQuestion == null) {
      return false;
    }
    final correctIdx = currentQuestion!.correctIndex;
    final wrongIndices = <int>[];
    for (int i = 0; i < currentQuestion!.options.length; i++) {
      if (i != correctIdx) wrongIndices.add(i);
    }
    wrongIndices.shuffle(Random());
    _eliminatedOptions = wrongIndices.take(2).toSet();
    _videoReviewUseCount++;
    notifyListeners();
    return true;
  }

  Future<bool> usePinchHitter() async {
    if (isGameOver ||
        _usedPinchHitter ||
        _showExplanation ||
        currentQuestion == null) {
      return false;
    }
    _stopQuestionTimer();
    _usedPinchHitter = true;

    // 무한 풀 또는 대체 문제 확보
    if (_currentQuestionIndex >= _currentQuestions.length - 1) {
      _replenishQuestionsIfNeeded(force: true);
    }
    if (_currentQuestionIndex < _currentQuestions.length - 1) {
      _currentQuestions.removeAt(_currentQuestionIndex);
    }
    _eliminatedOptions.clear();
    _lastRechargedChanceName = null;
    _extraTimeSeconds = 0;
    _questionStartTime = DateTime.now();
    _startQuestionTimer();
    notifyListeners();
    return true;
  }

  bool useTimeout() {
    if (isGameOver ||
        _usedTimeout ||
        _showExplanation ||
        _mode != QuizMode.threeOut) {
      return false;
    }
    _usedTimeout = true;
    _remainingSeconds += 5;
    _extraTimeSeconds += 5;
    notifyListeners();
    return true;
  }

  void _replenishQuestionsIfNeeded({bool force = false}) {
    if (_isReplenishing || _allQuestions.isEmpty) return;
    if (!force && _currentQuestions.length - _currentQuestionIndex > 2) return;

    _isReplenishing = true;
    try {
      // 이닝 에스컬레이션: 4~6회(보통/어려움 혼합), 7~9회(어려움 중심)
      final categoryPool =
          (_selectedCategory == null || _selectedCategory == '랜덤')
          ? QuizData.getAllQuestions().values.expand((e) => e).toList()
          : QuizData.getByCategory(_selectedCategory!);

      List<QuizQuestionModel> pool = [];
      if (_mode == QuizMode.threeOut) {
        if (_inning >= 7) {
          // 7~9회 마무리: hard 우선, 소진 시 medium으로 방어 (easy 직행 방지)
          pool = categoryPool
              .where(
                (q) =>
                    q.difficulty == 'hard' &&
                    !_sessionQuestionIds.contains(q.quizId),
              )
              .toList();
          if (pool.isEmpty) {
            pool = categoryPool
                .where(
                  (q) =>
                      q.difficulty == 'medium' &&
                      !_sessionQuestionIds.contains(q.quizId),
                )
                .toList();
          }
        } else if (_inning >= 4) {
          // 4~6회 필승조: medium 우선, 소진 시 hard (초반부터 hard 과소모 방지)
          pool = categoryPool
              .where(
                (q) =>
                    q.difficulty == 'medium' &&
                    !_sessionQuestionIds.contains(q.quizId),
              )
              .toList();
          if (pool.isEmpty) {
            pool = categoryPool
                .where(
                  (q) =>
                      q.difficulty == 'hard' &&
                      !_sessionQuestionIds.contains(q.quizId),
                )
                .toList();
          }
        } else {
          // 1~3회 선발: easy 우선, 소진 시 medium
          pool = categoryPool
              .where(
                (q) =>
                    q.difficulty == 'easy' &&
                    !_sessionQuestionIds.contains(q.quizId),
              )
              .toList();
          if (pool.isEmpty) {
            pool = categoryPool
                .where(
                  (q) =>
                      q.difficulty == 'medium' &&
                      !_sessionQuestionIds.contains(q.quizId),
                )
                .toList();
          }
        }
      }

      if (pool.isEmpty) {
        pool = _allQuestions
            .where((q) => !_sessionQuestionIds.contains(q.quizId))
            .toList();
      }

      if (pool.isEmpty) {
        // 선택 난이도 소진 시 같은 카테고리 전체 난이도로 확장
        pool = categoryPool
            .where((q) => !_sessionQuestionIds.contains(q.quizId))
            .toList();
      }

      if (pool.isEmpty) {
        // 카테고리 전체 소진 시 전체 퀴즈 풀로 확장 (중복 방지)
        pool = QuizData.getAllQuestions().values
            .expand((e) => e)
            .where((q) => !_sessionQuestionIds.contains(q.quizId))
            .toList();
      }

      if (pool.isEmpty) {
        _sessionQuestionIds.clear();
        pool = List<QuizQuestionModel>.from(_allQuestions);
      }
      pool.shuffle();
      final batch = pool.take(10).map(_shuffleQuestionOptions).toList();
      _currentQuestions.addAll(batch);
      _sessionQuestionIds.addAll(batch.map((q) => q.quizId));
    } finally {
      _isReplenishing = false;
    }
  }

  // ==== 다음 문제로 ====
  void nextQuestion() {
    if (isGameOver) return;
    if (_mode == QuizMode.threeOut) {
      _replenishQuestionsIfNeeded();
    }
    if (_currentQuestionIndex < _currentQuestions.length - 1) {
      _currentQuestionIndex++;
      _showExplanation = false;
      _eliminatedOptions.clear();
      _lastRechargedChanceName = null;
      _extraTimeSeconds = 0;
      _isTimedOut = false;
      _questionStartTime = DateTime.now();
      _startQuestionTimer();
      notifyListeners();
    }
  }

  // ==== 이전 문제로 ====
  void previousQuestion() {
    if (_currentQuestionIndex > 0) {
      _currentQuestionIndex--;
      _showExplanation = _userAnswers.containsKey(_currentQuestionIndex);
      notifyListeners();
    }
  }

  // ==== 특정 문제로 이동 ====
  void goToQuestion(int index) {
    if (index >= 0 && index < _currentQuestions.length) {
      _currentQuestionIndex = index;
      _showExplanation = _userAnswers.containsKey(_currentQuestionIndex);
      notifyListeners();
    }
  }

  String _computeBoxScoreTitle() {
    final avg = _atBats > 0 ? _hits / _atBats : 0.0;
    final singles = (_hits - _doubles - _triples - _homeRuns).clamp(0, _hits);
    final slg = _atBats > 0
        ? (singles + _doubles * 2 + _triples * 3 + _homeRuns * 4) / _atBats
        : 0.0;
    final avgResp = _atBats > 0 ? _totalResponseSeconds / _atBats : 99.0;

    if (_mode == QuizMode.threeOut &&
        _inning >= 9 &&
        avg >= 0.8 &&
        _homeRuns >= 3) {
      return '🏆 미스터 옥토버';
    }
    if (_homeRuns >= 3 || (_atBats >= 5 && slg >= 2.0)) {
      return '💣 거포 클린업';
    }
    if (_clutchHits > 0 || _rbi >= 3) {
      return '🔥 클러치 히터';
    }
    if (avg >= 0.7 && avgResp <= 5.0) {
      return '⚡ 테이블 세터';
    }
    if (_twoOutSurvivalStreak >= 5) {
      return '🛡️ 끈질긴 승부사';
    }
    return '⚾ 육성 선수';
  }

  QuizBoxScoreModel buildBoxScore() {
    return QuizBoxScoreModel(
      atBats: _atBats,
      hits: _hits,
      doubles: _doubles,
      triples: _triples,
      homeRuns: _homeRuns,
      rbi: _rbi,
      runs: _runs,
      maxCombo: _maxCombo,
      inningsReached: _mode == QuizMode.threeOut ? _inning : 9,
      clutchHits: _clutchHits,
      title: _computeBoxScoreTitle(),
    );
  }

  // ==== 퀴즈 완료 및 결과 저장 ====
  Future<QuizResultModel> completeQuiz(String? userNickName) async {
    if (_quizStartTime == null || _selectedCategory == null) {
      throw Exception('퀴즈가 시작되지 않았습니다');
    }
    _stopQuestionTimer();

    // 소요 시간 계산
    final timeTaken = DateTime.now().difference(_quizStartTime!);

    // 실제 푼 문제 ID 목록 (서바이벌 모드에서 미출제 잔여 문제 제외)
    final answeredQuestionIds = <String>[];
    final answerResults = <String, bool>{};
    _answerCorrectness.forEach((index, isCorrect) {
      if (index >= 0 && index < _currentQuestions.length) {
        final qId = _currentQuestions[index].quizId;
        answeredQuestionIds.add(qId);
        answerResults[qId] = isCorrect;
      }
    });
    final questionIds = answeredQuestionIds.isNotEmpty
        ? answeredQuestionIds
        : _currentQuestions.map((q) => q.quizId).toList();

    // 카테고리 매핑 (인트로/가사 모두 '응원가' 랭킹에 합산되도록)
    String finalCategory = _selectedCategory!;
    if (finalCategory.startsWith('응원가')) {
      finalCategory = '응원가';
    }

    // 유저의 현재 팀 정보 가져오기
    String? currentTeam;
    try {
      final userId = _auth.currentUser?.uid;
      if (userId != null) {
        final userDoc = await _firestore.collection('users').doc(userId).get();
        currentTeam = userDoc.data()?['team'] as String?;
      }
    } catch (e) {
      debugPrint('팀 정보 조회 실패: $e');
    }

    final boxScore = buildBoxScore();
    final effectiveTotal = _mode == QuizMode.threeOut
        ? (_atBats > 0 ? _atBats : questionIds.length)
        : totalQuestions;
    final effectiveAtBats = _atBats > 0 ? _atBats : effectiveTotal;
    final effectiveHits = (_atBats > 0 || _hits > 0) ? _hits : correctCount;

    // 결과 객체 생성 (다시하기를 위해 원본 카테고리 보존)
    final result = QuizResultModel(
      userId: _auth.currentUser?.uid ?? '',
      userNickName: userNickName ?? '',
      category: _selectedCategory!, // 원본 카테고리 (인트로/가사 등)
      totalQuestions: effectiveTotal,
      correctAnswers: correctCount,
      score: score,
      baseScore: _baseScore,
      difficultyBonus: _difficultyBonus,
      comboBonus: _comboBonus,
      speedBonus: _speedBonus,
      completedAt: DateTime.now(),
      timeTakenSeconds: timeTaken.inSeconds,
      questionIds: questionIds,
      answerResults: answerResults,
      teamName: currentTeam, // 현재 팀 저장
      seasonId: QuizSeasonUtils.getCurrentSeasonId(),
      mode: _mode == QuizMode.threeOut
          ? 'threeOut'
          : (_mode == QuizMode.practice ? 'practice' : 'normal'),
      outsCount: _outs,
      boxScore: boxScore,
      atBats: effectiveAtBats,
      hits: effectiveHits,
    );

    // 비랭킹 모드(일반 10문제 · 연습 타석)는 공식 랭킹/타율/Firestore에 저장하지 않음
    if (_mode != QuizMode.threeOut) {
      if (_mode == QuizMode.practice || _mode == QuizMode.normal) {
        try {
          final uid = _auth.currentUser?.uid ?? 'guest';
          final prefs = await SharedPreferences.getInstance();
          await prefs.setBool('rookie_practice_done_$uid', true);
        } catch (e) {
          debugPrint('연습 모드 완료 저장 실패: $e');
        }
      }
      return result;
    }

    // Firestore에 저장
    try {
      final userId = _auth.currentUser?.uid;
      if (userId != null) {
        final firestoreData = result.toJson();
        firestoreData['category'] =
            finalCategory; // Firestore에는 랭킹용 통합 카테고리로 저장

        // 1. 개별 결과 저장 (일반/3아웃 모두 quizResultsSub에 저장하되 mode 필드로 구분)
        await _firestore
            .collection(FirestoreConstants.quizResults)
            .doc(userId)
            .collection(FirestoreConstants.quizResultsSub)
            .add(firestoreData);

        // 2. 유저 총점 업데이트: 이제 Cloud Function(onQuizResultCreated)에서 트랜잭션으로 처리함
        // (동시성 문제 및 순위 역전 알림의 정확도를 위해 서버측으로 로직 이동)

        // 직전 문제 리스트 저장 (중복방지)
        final docRef = _firestore
            .collection('users')
            .doc(userId)
            .collection('quiz_data')
            .doc('last_played');

        await _firestore.runTransaction((transaction) async {
          final snapshot = await transaction.get(docRef);
          List<String> currentIds = [];
          if (snapshot.exists) {
            currentIds = List<String>.from(snapshot.data()?['ids'] ?? []);
          }

          // 중복 제거 후 이번 문제 ID들 뒤에 추가 (최신 순서 유지)
          currentIds.removeWhere((id) => questionIds.contains(id));
          currentIds.addAll(questionIds);

          // 너무 많으면 오래된 것부터 삭제 (최대 300개 추적)
          if (currentIds.length > 300) {
            currentIds = currentIds.sublist(currentIds.length - 300);
          }

          transaction.set(docRef, {'ids': currentIds});
        });
      }
    } catch (e) {
      debugPrint('퀴즈 결과 저장 실패: $e');
    }

    return result;
  }

  // ==== 사용자 퀴즈 기록 조회 ====
  Future<List<QuizResultModel>> getUserQuizHistory({int limit = 20}) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return [];

    try {
      final snapshot = await _firestore
          .collection(FirestoreConstants.quizResults)
          .doc(userId)
          .collection(FirestoreConstants.quizResultsSub)
          .orderBy('completedAt', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs
          .map((doc) => QuizResultModel.fromJson(doc.data()))
          .where((result) => result.category != '일일미션 보상')
          .toList();
    } catch (e) {
      debugPrint('퀴즈 기록 조회 실패: $e');
      return [];
    }
  }

  // ==== 카테고리별 최고 점수 조회 ====
  Future<QuizResultModel?> getBestScoreByCategory(String category) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return null;

    try {
      final snapshot = await _firestore
          .collection(FirestoreConstants.quizResults)
          .doc(userId)
          .collection(FirestoreConstants.quizResultsSub)
          .where('category', isEqualTo: category)
          .orderBy('score', descending: true)
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) return null;
      return QuizResultModel.fromJson(snapshot.docs.first.data());
    } catch (e) {
      debugPrint('최고 점수 조회 실패:$e');
      return null;
    }
  }

  // ===== 카테고리별 평균 점수 =====
  Future<double> getAverageScoreByCategory(String category) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return 0.0;

    try {
      final snapshot = await _firestore
          .collection(FirestoreConstants.quizResults)
          .doc(userId)
          .collection(FirestoreConstants.quizResultsSub)
          .where('category', isEqualTo: category)
          .get();

      if (snapshot.docs.isEmpty) return 0.0;

      final scores = snapshot.docs
          .map((doc) => (doc.data()['score'] as num).toDouble())
          .toList();

      return scores.reduce((a, b) => a + b) / scores.length;
    } catch (e) {
      debugPrint('평균 점수 조회 실패: $e');
      return 0.0;
    }
  }

  // ===== 퀴즈 리셋 =====
  void resetQuiz() {
    _currentQuestions.clear();
    _sessionQuestionIds.clear();
    _selectedCategory = null;
    _resetSessionState(QuizMode.normal);
    notifyListeners();
  }

  @override
  void dispose() {
    _stopQuestionTimer();
    super.dispose();
  }

  // ===== 해설 토글 =====
  void toggleExplanation() {
    _showExplanation = !_showExplanation;
    notifyListeners();
  }

  // 자신의 퀴즈 기록 불러오기
  Future<void> fetchMyHistory() async {
    final user = _auth.currentUser;
    if (user == null) return;

    _isLoading = true;
    notifyListeners();

    try {
      final snapshot = await _firestore
          .collection(FirestoreConstants.quizResults)
          .doc(user.uid)
          .collection(FirestoreConstants.quizResultsSub)
          .orderBy('completedAt', descending: true)
          .get();

      _myHistory = snapshot.docs
          .map((doc) {
            return QuizResultModel.fromJson(doc.data());
          })
          .where((result) => result.category != '일일미션 보상')
          .toList();
    } catch (e) {
      print('퀴즈 기록 가져오기 실패: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
