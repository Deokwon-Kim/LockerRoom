import 'dart:async';
import 'dart:math';

import 'package:audioplayers/audioplayers.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/data/jersey_number_data.dart';
import 'package:lockerroom/data/mock_exam_badge_data.dart';
import 'package:lockerroom/data/team_mock_exam_data.dart';
import 'package:lockerroom/model/quiz_question_model.dart';
import 'package:lockerroom/page/quiz/quiz_data.dart';
import 'package:lockerroom/page/quiz/quiz_ranking_page.dart';
import 'package:lockerroom/page/quiz/quiz_record_page.dart';
import 'package:lockerroom/page/quiz/widgets/mock_exam_share_sheet.dart';
import 'package:lockerroom/page/quiz/mock_exam_review_page.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:lockerroom/provider/user_provider.dart';
import 'package:lockerroom/service/mock_exam_ranking_service.dart';
import 'package:lockerroom/services/dev_analytics_service.dart';
import 'package:lockerroom/services/quiz_remote_service.dart';
import 'package:lockerroom/widgets/liquid_glass_ui.dart';
import 'package:provider/provider.dart';

class TeamMockExamPage extends StatefulWidget {
  final String? initialTeamName;

  const TeamMockExamPage({super.key, this.initialTeamName});

  @override
  State<TeamMockExamPage> createState() => _TeamMockExamPageState();
}

class _TeamMockExamPageState extends State<TeamMockExamPage>
    with SingleTickerProviderStateMixin {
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
    '대한민국',
  ];

  static const Color _inkColor = Color(0xFF14161A);
  static const Color _inkSub = Color(0xFF474D59);
  static const Color _ruleColor = Color(0xFF1E2229);

  late String _selectedTeam;
  List<QuizQuestionModel> _questions = [];
  final Map<int, int> _picks = {};
  bool _showReport = false;
  bool _showGradeOnly = false;
  bool _showIntroOverlay = true;
  bool _shownAllMarkedDialog = false;
  int? _countdownValue;
  Timer? _countdownTimer;
  DateTime _examStartTime = DateTime.now();
  int _lastElapsedMs = 0;
  MockExamSubmitResult? _submitResult;
  bool _isSubmittingRank = false;
  final GlobalKey _reportCardKey = GlobalKey();
  final GlobalKey _reportSummaryCardKey = GlobalKey();
  final AudioPlayer _audioPlayer = AudioPlayer();
  final AudioPlayer _sfxPlayer = AudioPlayer();
  int? _playingQuestionIndex;
  int _currentPage = 0;
  int? _turningFromPage;
  bool _turnForward = true;
  late final AnimationController _curlController;
  late final Animation<double> _curlAnim;

  static const Map<String, List<String>> _teamAliases = {
    '두산베어스': ['두산', '베어스', 'bears', 'doosan'],
    'LG트윈스': ['lg', '트윈스', '엘지', 'twins'],
    '삼성라이온즈': ['삼성', '라이온즈', 'lions', 'samsung'],
    'KIA타이거즈': ['kia', '기아', '타이거즈', 'tigers'],
    '한화이글스': ['한화', '이글스', 'eagles', 'hanwha'],
    '롯데자이언츠': ['롯데', '자이언츠', 'giants', 'lotte'],
    'SSG랜더스': ['ssg', '랜더스', 'landers'],
    'KT위즈': ['kt', '위즈', 'wiz'],
    'NC다이노스': ['nc', '다이노스', 'dinos'],
    '키움히어로즈': ['키움', '히어로즈', 'heroes', 'kiwoom'],
  };

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _curlController.dispose();
    _audioPlayer.dispose();
    _sfxPlayer.dispose();
    super.dispose();
  }

  int get _pageCount => _questions.isEmpty ? 1 : (_questions.length / 4).ceil();

  List<int> _pageQuestionIndices(int page) {
    final start = page * 4;
    final end = (start + 4).clamp(0, _questions.length);
    return [for (int i = start; i < end; i++) i];
  }

  Future<void> _playPageFlipSound() async {
    try {
      await _sfxPlayer.stop();
      await _sfxPlayer.play(AssetSource('audio/page_flip.wav'));
    } catch (_) {}
  }

  Offset? _examPointerDown;
  bool _hasShownSwipeHintDismissed = false;
  int _stampPlaySeq = 0;

  /// 해당 페이지(4문항 기준)의 모든 문항을 선택했는지 확인
  bool _isPageComplete(int page) {
    final start = page * 4;
    final end = (start + 4).clamp(0, _questions.length);
    for (var i = start; i < end; i++) {
      if (!_picks.containsKey(i)) return false;
    }
    return end > start;
  }

  int _pageAnsweredCount(int page) {
    final start = page * 4;
    final end = (start + 4).clamp(0, _questions.length);
    var c = 0;
    for (var i = start; i < end; i++) {
      if (_picks.containsKey(i)) c++;
    }
    return c;
  }

  int _pageTotalCount(int page) {
    final start = page * 4;
    final end = (start + 4).clamp(0, _questions.length);
    return (end - start).clamp(0, 4);
  }

  void _goToExamPage(int target) {
    final clamped = target.clamp(0, _pageCount - 1);
    if (clamped == _currentPage) return;

    // 앞으로(다음 쪽 이상) 이동할 때는 현재~이전 페이지 모든 문항을 선택해야 함
    if (clamped > _currentPage) {
      for (var p = _currentPage; p < clamped; p++) {
        if (!_isPageComplete(p)) {
          final answered = _pageAnsweredCount(p);
          final total = _pageTotalCount(p);
          HapticFeedback.lightImpact();
          LiquidGlassToast.show(
            context,
            '${p + 1}쪽의 모든 문항을 먼저 선택해주세요! ($answered/$total)',
          );
          return;
        }
      }
      _hasShownSwipeHintDismissed = true;
    }

    if (_playingQuestionIndex != null) {
      _audioPlayer.stop();
      _playingQuestionIndex = null;
    }
    _playPageFlipSound();
    final from = _currentPage;
    setState(() {
      _turnForward = clamped > from;
      _turningFromPage = from;
      _currentPage = clamped;
    });
    _curlController.forward(from: 0);
  }

  static const List<String> _korea2026PlayerNames = [
    '김도영',
    '문보경',
    '노시환',
    '문현빈',
    '김주원',
    '박동원',
    '김형준',
    '신민재',
    '구자욱',
    '박해민',
    '안현민',
    '조형우',
    '김건희',
    '이재현',
    '박준순',
    '정준재',
    '김지찬',
    '윤동희',
    '박재현',
    '허인서',
    '문정빈',
    '김휘집',
    '한동희',
    '안재석',
    '김민석',
    '김혜성',
    '이정후',
  ];

  bool _matchesTeamCheerQuestion(QuizQuestionModel q, String teamName) {
    final answerText =
        (q.correctIndex >= 0 && q.correctIndex < q.options.length)
        ? q.options[q.correctIndex]
        : '';
    if (teamName == '대한민국') {
      // 인트로: 정답/해설, 가사 퀴즈: 문제 문구(예: "삼성의 김지찬~")까지 포함해 2026 국대 선수 응원가 매칭
      final target = q.category == '응원가(가사)'
          ? '${q.question} $answerText ${q.explanation}'
          : '$answerText ${q.explanation}';
      return _korea2026PlayerNames.any(target.contains);
    }
    if (q.teamName == teamName) return true;
    final aliases = _teamAliases[teamName] ?? const [];
    final haystack =
        '${q.question} ${q.explanation} $answerText ${q.audioPath ?? ''}'
            .toLowerCase();
    return aliases.any((a) => haystack.contains(a.toLowerCase()));
  }

  Future<void> _toggleCheerAudio(int index, String audioPath) async {
    try {
      if (_playingQuestionIndex == index) {
        await _audioPlayer.stop();
        if (mounted) setState(() => _playingQuestionIndex = null);
        return;
      }
      await _audioPlayer.stop();
      final source = await QuizRemoteService.instance.resolvePlayableSource(
        audioPath,
      );
      await _audioPlayer.play(source);
      if (mounted) setState(() => _playingQuestionIndex = index);
      _audioPlayer.onPlayerComplete.first.then((_) {
        if (mounted && _playingQuestionIndex == index) {
          setState(() => _playingQuestionIndex = null);
        }
      });
    } catch (_) {
      if (mounted) {
        LiquidGlassToast.show(context, '응원가 음원을 재생하지 못했어요.');
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _curlController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 680),
    );
    _curlAnim = CurvedAnimation(
      parent: _curlController,
      curve: Curves.easeInOutCubic,
    );
    _curlController.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() => _turningFromPage = null);
      }
    });
    final userTeam =
        widget.initialTeamName ??
        context.read<TeamProvider>().selectedTeam?.name ??
        '두산베어스';
    _selectedTeam = _teams.contains(userTeam) ? userTeam : '두산베어스';
    _buildExam();
    QuizRemoteService.instance.syncRemoteQuestions().then((_) {
      if (mounted && _picks.isEmpty && _showIntroOverlay) {
        _buildExam();
      }
    });
  }

  // 2026시즌에 뛰지 않은(은퇴·해외 진출·퇴출·결별) 선수는 모의고사 응원가 문항에서 제외
  static const Set<String> _non2026PlayerNames = {
    '오승환', // 2025시즌 후 은퇴 (삼성)
    '정훈', // 2025시즌 후 은퇴 (롯데)
    '송성문', // 2025시즌 후 MLB 진출 (키움)
    '케이브', // 2025시즌 후 결별 (두산)
    '에레디아', // 2025시즌 후 결별 (SSG)
    '카디네스', // 2025시즌 후 결별 (키움)
    '리베라토', // 2025시즌 후 결별 (한화)
    '위즈덤', // 2025시즌 후 결별 (KIA)
  };

  bool _isActive2026PlayerCheer(QuizQuestionModel q) {
    final answerText =
        (q.correctIndex >= 0 && q.correctIndex < q.options.length)
        ? q.options[q.correctIndex]
        : '';
    final target = '$answerText ${q.question} ${q.explanation}';
    return !_non2026PlayerNames.any(target.contains);
  }

  void _buildExam() {
    _audioPlayer.stop();
    _playingQuestionIndex = null;
    final allCheer = [
      ...QuizData.getByCategory('응원가(가사)'),
      ...QuizData.getByCategory('응원가(인트로)'),
    ];
    final cheerQuestions = allCheer
        .where((q) => _matchesTeamCheerQuestion(q, _selectedTeam))
        .where(_isActive2026PlayerCheer)
        .where((q) {
          final text = '${q.question} ${q.explanation}';
          // 단일 구단 모의고사에서는 팀 이름을 묻는 라인업송·안타송·팀 응원가 제외
          return !text.contains('어느 팀의') &&
              !text.contains('어느팀의') &&
              !text.contains('어떤 팀의') &&
              !text.contains('어떤팀의') &&
              !text.contains('라인업') &&
              !text.contains('안타 송') &&
              !text.contains('안타송');
        })
        .map((q) => q.copyWith(teamName: _selectedTeam))
        .toList();
    final selected = buildTeamOnlyMockExam(
      _selectedTeam,
      extraTeamQuestions: cheerQuestions,
    );
    QuizRemoteService.instance.prefetchAudioPaths(
      selected.map((q) => q.audioPath).whereType<String>(),
    );

    setState(() {
      _questions = selected;
      _picks.clear();
      _showReport = false;
      _showGradeOnly = false;
      _showIntroOverlay = true;
      _shownAllMarkedDialog = false;
      _countdownValue = null;
      _countdownTimer?.cancel();
      _currentPage = 0;
      _turningFromPage = null;
      _curlController.value = 0;
      _examStartTime = DateTime.now();
      _lastElapsedMs = 0;
      _submitResult = null;
      _isSubmittingRank = false;
    });
  }

  Future<void> _submitAndGrade() async {
    if (_picks.length < _questions.length) {
      LiquidGlassToast.show(
        context,
        '아직 안 푼 문항이 있어요! (${_picks.length}/${_questions.length})',
      );
      return;
    }
    final elapsed = DateTime.now().difference(_examStartTime).inMilliseconds;
    final correct = _countCorrect();
    final score = _calcScaledScore();
    final eval = _evaluate(score);
    final teamTitle = _teamDisplayTitle(_selectedTeam);
    final teamColor = _selectedTeam == '대한민국'
        ? const Color(0xFF0A2E6E)
        : (context.read<TeamProvider>().findTeamByName(_selectedTeam)?.color ??
              const Color(0xFF131230));

    setState(() {
      _lastElapsedMs = elapsed < 1000 ? 1000 : elapsed;
    });

    FirebaseAnalytics.instance.logEvent(
      name: 'mock_exam_complete',
      parameters: {'team': _selectedTeam, 'grade': eval.grade, 'score': score},
    );
    DevAnalyticsService.instance.logUsage(
      category: 'quiz_mode',
      key: 'mock_exam',
      label: '구단별 모의고사',
    );
    DevAnalyticsService.instance.logUsage(
      category: 'quiz_category',
      key: '모의고사',
      label: '모의고사',
    );
    DevAnalyticsService.instance.logUsage(
      category: 'quiz_team',
      key: _selectedTeam,
      label: teamTitle,
    );
    DevAnalyticsService.instance.logUsage(
      category: 'mock_exam_team',
      key: _selectedTeam,
      label: teamTitle,
    );
    DevAnalyticsService.instance.logUsage(
      category: 'mock_exam_grade',
      key: eval.grade,
      label: eval.grade,
    );
    // 랭킹 제출은 채점 오버레이 동안 백그라운드에서 병렬 처리
    _submitRanking(
      score: score,
      correct: correct,
      grade: eval.grade,
      elapsedMs: _lastElapsedMs,
    );

    // 빨간 펜 채점 중... 오버레이 (1.8초)
    if (!mounted) return;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: const Color(0xCC0F172A),
      builder: (_) =>
          const PopScope(canPop: false, child: _GradingOverlayDialog()),
    );

    await Future.delayed(const Duration(milliseconds: 1800));
    if (!mounted) return;

    // 오버레이 닫고 백그라운드 상태를 성적표로 전환해둔 뒤, 채점 시험지 먼저 오픈
    Navigator.of(context, rootNavigator: true).pop();
    setState(() {
      _showReport = true;
      _showGradeOnly = true;
    });

    Navigator.of(context)
        .push(
          MaterialPageRoute(
            settings: const RouteSettings(name: '모의고사_채점시험지'),
            builder: (_) => MockExamReviewPage(
              teamTitle: teamTitle,
              teamColor: teamColor,
              questions: _questions,
              picks: _picks,
              gradeLabel: eval.grade,
              rawScore: score,
              maxRawScore: 100,
              finishLabel: '성적표 보기 →',
              onGoToReport: () {
                if (mounted) {
                  setState(() {
                    _showReport = true;
                    _showGradeOnly = true;
                  });
                }
              },
            ),
          ),
        )
        .then((_) {
          // 채점 시험지를 보고 성적표로 돌아온 순간에 등급 도장 '쿵!' 애니메이션 재생
          if (mounted) {
            setState(() {
              _showReport = true;
              _showGradeOnly = true;
              _stampPlaySeq++;
            });
          }
        });
  }

  Future<void> _showAllMarkedConfirmDialog(Color teamColor) async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (dialogCtx) {
        return Dialog(
          backgroundColor: paperColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: _ruleColor, width: 1.8),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 46,
                  height: 46,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFBF6EA),
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFFEAD59E)),
                  ),
                  child: const Text('✍️', style: TextStyle(fontSize: 22)),
                ),
                const SizedBox(height: 12),
                Text(
                  _keepAll('${_questions.length}문항 모두 마킹했어요!'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: _inkColor,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _keepAll('제출 전에 답안을 한 번 더 확인해볼까요?'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.45,
                    fontWeight: FontWeight.w600,
                    color: _inkSub,
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(dialogCtx).pop(),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _inkColor,
                          side: const BorderSide(color: _ruleColor),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          '다시 확인하기',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.of(dialogCtx).pop();
                          _submitAndGrade();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: teamColor,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          '채점하기 →',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _startExamWithCountdown() {
    if (_countdownValue != null) return;
    _countdownTimer?.cancel();
    setState(() => _countdownValue = 3);
    _countdownTimer = Timer.periodic(const Duration(milliseconds: 650), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      final next = (_countdownValue ?? 1) - 1;
      if (next > 0) {
        setState(() => _countdownValue = next);
      } else if (next == 0) {
        setState(() => _countdownValue = 0); // '시작!' 잠깐 노출
      } else {
        t.cancel();
        setState(() {
          _countdownValue = null;
          _showIntroOverlay = false;
          _examStartTime = DateTime.now();
        });
      }
    });
  }

  Future<void> _submitRanking({
    required int score,
    required int correct,
    required String grade,
    required int elapsedMs,
  }) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid.isEmpty) return;
    final nickname = context.read<UserProvider>().nickname ?? 'ilu 직관러';
    setState(() => _isSubmittingRank = true);
    try {
      final res = await MockExamRankingService.submitAttempt(
        uid: uid,
        nickname: nickname,
        teamName: _selectedTeam,
        score: score,
        correct: correct,
        total: _questions.length,
        grade: grade,
        elapsedMs: elapsedMs,
      );
      if (!mounted) return;
      setState(() {
        _submitResult = res;
        _isSubmittingRank = false;
      });
      if (res.newlyUnlockedBadges.isNotEmpty) {
        final topBadgeId = res.newlyUnlockedBadges.contains('mock_top1')
            ? 'mock_top1'
            : res.newlyUnlockedBadges.contains('mock_perfect')
            ? 'mock_perfect'
            : res.newlyUnlockedBadges.contains('mock_grade1')
            ? 'mock_grade1'
            : res.newlyUnlockedBadges.first;
        final badge = findMockExamBadge(topBadgeId);
        if (badge != null && mounted) {
          _showNewBadgeDialog(
            badge,
            extraCount: res.newlyUnlockedBadges.length - 1,
          );
        }
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSubmittingRank = false);
    }
  }

  Future<void> _showNewBadgeDialog(
    MockExamBadgeDef badge, {
    int extraCount = 0,
  }) async {
    final teamColor = _selectedTeam == '대한민국'
        ? const Color(0xFF0A2E6E)
        : (context.read<TeamProvider>().findTeamByName(_selectedTeam)?.color ??
              const Color(0xFF131230));
    final teamTitle = _teamDisplayTitle(_selectedTeam);
    final teamShort = _teamShort(_selectedTeam);
    await showDialog<void>(
      context: context,
      builder: (dialogCtx) {
        return Dialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: const BorderSide(color: _ruleColor, width: 2),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFBF1D6),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: const Color(0xFFEDD69B)),
                  ),
                  child: Text(
                    extraCount > 0 ? 'NEW BADGE +$extraCount' : 'NEW BADGE',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF9A6B13),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Image.asset(
                  badge.assetPath,
                  width: 124,
                  height: 124,
                  fit: BoxFit.contain,
                ),
                const SizedBox(height: 8),
                Text(
                  '${badge.name} 획득!',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: _inkColor,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _keepAll(
                    '축하해요! $teamTitle 영역에서\n"${badge.buildTitle(teamShort)}" 칭호가 열렸어요.',
                  ),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.5,
                    fontWeight: FontWeight.w600,
                    color: _inkSub,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(dialogCtx).pop(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: teamColor,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                      ),
                    ),
                    child: const Text(
                      '멋지게 소장하기',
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
        );
      },
    );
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
      case '대한민국':
        return '대한민국 대표팀';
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

  int _calcRawScore() {
    var sum = 0;
    for (var i = 0; i < _questions.length; i++) {
      if (_picks[i] == _questions[i].correctIndex) {
        sum += mockExamQuestionPoints(_questions[i]);
      }
    }
    return sum;
  }

  int _calcMaxRawScore() {
    var sum = 0;
    for (final q in _questions) {
      sum += mockExamQuestionPoints(q);
    }
    return sum;
  }

  /// 100점 만점 기준 점수 반환 (랭킹 · 등급 컷 호환)
  int _calcScaledScore() {
    final maxRaw = _calcMaxRawScore();
    if (maxRaw <= 0) return 0;
    return ((_calcRawScore() / maxRaw) * 100).round();
  }

  ({String grade, String comment}) _evaluate(int score) {
    // 19문항 기준: 18~19(1등급), 16~17(2등급), 14~15(3등급), 11~13(4등급), 0~10(5등급)
    if (score >= 92) {
      return (
        grade: '1등급',
        comment: _selectedTeam == '대한민국'
            ? '찐팬 인증 완료! 2026 국제대회 기록부터 응원가까지\n완벽하게 기억하고 있어요.'
            : '찐팬 인증 완료! 2026시즌 기록부터 응원가까지\n완벽하게 기억하고 있어요.',
      );
    }
    if (score >= 82) {
      return (grade: '2등급', comment: '대단해요! 직관력 만점의 진성 열혈팬이에요.');
    }
    if (score >= 72) {
      return (grade: '3등급', comment: '좋아요! 구장 갈 때마다 빛나는 응원단장 후보예요.');
    }
    if (score >= 55) {
      return (grade: '4등급', comment: '잘하고 있어요! 조금만 더 익히면 금방 1등급이에요.');
    }
    return (grade: '5등급', comment: '귀여운 야린이 입문 중! 다음 직관 전에 한 번 더 도전해봐요.');
  }

  Future<void> _shareReport(int score, int correct, String grade) async {
    final teamColor = _selectedTeam == '대한민국'
        ? const Color(0xFF0A2E6E)
        : (context.read<TeamProvider>().findTeamByName(_selectedTeam)?.color ??
              const Color(0xFF131230));
    final nick = context.read<UserProvider>().nickname ?? 'ilu 직관러';
    final eval = _evaluate(score);
    final isBest =
        _submitResult == null ||
        _submitResult!.status == MockExamSubmitStatus.firstRecord ||
        _submitResult!.status == MockExamSubmitStatus.newBest;
    await showMockExamShareSheet(
      context,
      teamName: _selectedTeam,
      teamColor: teamColor,
      nickname: nick,
      score: score,
      correct: correct,
      total: _questions.length,
      grade: grade,
      elapsedMs: _lastElapsedMs,
      submittedAt: DateTime.now(),
      isBest: isBest,
      rank: _submitResult?.rank,
      totalCount: _submitResult?.totalCount,
      topPercent: _submitResult?.topPercent,
      commentOverride: eval.comment,
    );
  }

  @override
  Widget build(BuildContext context) {
    final teamColor = _selectedTeam == '대한민국'
        ? const Color(0xFF0A2E6E)
        : (context.read<TeamProvider>().findTeamByName(_selectedTeam)?.color ??
              const Color(0xFF131230));
    final teamTitle = _teamDisplayTitle(_selectedTeam);

    return Scaffold(
      backgroundColor: paperColor,
      body: Stack(
        children: [
          SafeArea(
            child: _showReport
                ? (_showGradeOnly
                      ? _buildGradeOnlyView(
                          teamColor: teamColor,
                          teamTitle: teamTitle,
                        )
                      : _buildReportView(
                          teamColor: teamColor,
                          teamTitle: teamTitle,
                        ))
                : _buildExamView(teamColor: teamColor, teamTitle: teamTitle),
          ),
          if (!_showReport && _showIntroOverlay)
            Positioned.fill(
              child: _buildIntroOverlay(
                teamColor: teamColor,
                teamTitle: teamTitle,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildIntroOverlay({
    required Color teamColor,
    required String teamTitle,
  }) {
    const inkColor = _inkColor;
    const inkSub = _inkSub;
    const ruleColor = _ruleColor;
    final nick = context.read<UserProvider>().nickname ?? 'ilu 직관러';
    final isCounting = _countdownValue != null;

    return Material(
      color: const Color(0x940F172A),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 16),
              decoration: BoxDecoration(
                color: paperColor,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: ruleColor, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.22),
                    blurRadius: 28,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: isCounting
                  ? Padding(
                      padding: const EdgeInsets.symmetric(vertical: 34),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '$teamTitle 영역',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: inkSub,
                            ),
                          ),
                          const SizedBox(height: 12),
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 200),
                            child: Text(
                              _countdownValue == 0 ? '시작!' : '$_countdownValue',
                              key: ValueKey(_countdownValue),
                              style: TextStyle(
                                fontSize: 78,
                                fontWeight: FontWeight.w900,
                                height: 1.05,
                                color: teamColor,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _countdownValue == 0
                                ? '지금부터 풀이 시간이 측정돼요!'
                                : '숨 고르고, 타석에 들어설 준비!',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: inkColor,
                            ),
                          ),
                        ],
                      ),
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Stack(
                          alignment: Alignment.center,
                          children: [
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.only(bottom: 14),
                              decoration: const BoxDecoration(
                                border: Border(
                                  bottom: BorderSide(
                                    color: ruleColor,
                                    width: 2,
                                  ),
                                ),
                              ),
                              child: Column(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF4F6FA),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: const Color(0xFFD6DAE2),
                                      ),
                                    ),
                                    child: const Text(
                                      '수험표 · 입실 안내',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.4,
                                        color: inkSub,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  const Text.rich(
                                    TextSpan(
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: inkSub,
                                      ),
                                      children: [
                                        TextSpan(text: '2026학년도 '),
                                        TextSpan(
                                          text: 'ilu',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w900,
                                            fontStyle: FontStyle.italic,
                                          ),
                                        ),
                                        TextSpan(text: ' 야구능력시험'),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '$teamTitle 영역',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 23,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: -0.6,
                                      color: inkColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Positioned(
                              right: 0,
                              top: 0,
                              child: Transform.rotate(
                                angle: 0.2,
                                child: Container(
                                  width: 46,
                                  height: 46,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFF1F2),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: const Color(0xFFE11D48),
                                      width: 2,
                                    ),
                                  ),
                                  child: const Text(
                                    '응시\n확인',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 8.5,
                                      height: 1.15,
                                      fontWeight: FontWeight.w900,
                                      color: Color(0xFFE11D48),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: ruleColor, width: 1.2),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      '수험생',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: inkSub,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      nick,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w900,
                                        color: inkColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                width: 1,
                                height: 32,
                                color: const Color(0xFFD6DAE2),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      '문항 구성',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: inkSub,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '총 ${_questions.length}문항',
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w900,
                                        color: inkColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(13),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF4F6FA),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFD6DAE2)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                '수험자 유의사항',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                  color: inkColor,
                                ),
                              ),
                              const SizedBox(height: 9),
                              _IntroRuleRow(
                                numText: '1',
                                boldText: _selectedTeam == '대한민국'
                                    ? '2026 국제대회 16문항 + 대표팀 응원가 3문항'
                                    : '2026시즌 기록 16문항 + 선수 응원가 3문항',
                                restText: '이\n랜덤으로 출제돼요.',
                              ),
                              const SizedBox(height: 7),
                              const _IntroRuleRow(
                                numText: '2',
                                boldText: '시험 시작하기',
                                restText: '를 누르는 순간부터\n풀이 시간이 측정돼요.',
                              ),
                              const SizedBox(height: 7),
                              _IntroRuleRow(
                                numText: '3',
                                boldText: '최고 점수',
                                restText: _selectedTeam == '대한민국'
                                    ? '(동점 시 최단 시간) 기준으로\n대한민국 대표팀 영역 석차에 자동 반영돼요.\n(2026년 연간 누적 · 월간 시즌제 미적용)'
                                    : '(동점 시 최단 시간) 기준으로\n우리 팀 영역 석차에 자동 반영돼요.\n(2026년 연간 누적 · 월간 시즌제 미적용)',
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFBF6EA),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFEAD59E)),
                          ),
                          child: const Text(
                            '🔊 응원가 문제가 있어요 · 볼륨을 살짝 켜두세요!',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF9A6B13),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _startExamWithCountdown,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: teamColor,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(vertical: 15),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: const Text(
                              '시험 시작하기 →',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Text(
                            '다음에 볼래요',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: inkSub,
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildExamView({required Color teamColor, required String teamTitle}) {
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
            color: paperColor,
            border: Border(bottom: BorderSide(color: ruleColor, width: 2)),
          ),
          child: Column(
            children: [
              Stack(
                alignment: Alignment.center,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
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
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text.rich(
                        TextSpan(
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.4,
                            height: 1.1,
                            color: inkSub,
                          ),
                          children: [
                            TextSpan(text: '2026시즌 '),
                            TextSpan(
                              text: 'ilu',
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                            TextSpan(text: ' 야구 모의고사'),
                          ],
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$teamTitle 영역',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.5,
                          height: 1.15,
                          color: inkColor,
                        ),
                      ),
                    ],
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      '${_currentPage + 1}',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: inkColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: teamColor,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '내 응원팀 전용 · 총 ${_questions.length}문항 · ${_calcMaxRawScore()}점 만점',
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),

        // 시험지 본문 (2열 2×2 + 수학적 사선 페이지 컬 + 좌우 스와이프 페이지 전환)
        Expanded(
          child: Listener(
            behavior: HitTestBehavior.translucent,
            onPointerDown: (e) => _examPointerDown = e.position,
            onPointerCancel: (_) => _examPointerDown = null,
            onPointerUp: (e) {
              final start = _examPointerDown;
              _examPointerDown = null;
              if (start == null) return;
              final dx = e.position.dx - start.dx;
              final dy = e.position.dy - start.dy;
              if (dx.abs() >= 48 && dx.abs() > dy.abs() * 1.35) {
                if (dx < 0) {
                  _goToExamPage(_currentPage + 1);
                } else {
                  _goToExamPage(_currentPage - 1);
                }
              }
            },
            child: Stack(
              fit: StackFit.expand,
              children: [
                Container(
                  color: const Color(0xFFE8E7E1),
                  child: AnimatedBuilder(
                    animation: _curlAnim,
                    builder: (context, _) {
                      final isTurning = _turningFromPage != null;
                      final t = isTurning
                          ? (_turnForward
                                ? _curlAnim.value
                                : (1.0 - _curlAnim.value))
                          : 0.0;
                      final basePage = isTurning && !_turnForward
                          ? _turningFromPage!
                          : _currentPage;
                      final frontPage = isTurning && _turnForward
                          ? _turningFromPage!
                          : _currentPage;

                      return Stack(
                        fit: StackFit.expand,
                        children: [
                          _buildTwoColumnSheet(
                            pageIndex: basePage,
                            teamColor: teamColor,
                          ),
                          if (isTurning) ...[
                            IgnorePointer(
                              child: ClipPath(
                                clipper: _PageCurlClipper(progress: t),
                                child: _buildTwoColumnSheet(
                                  pageIndex: frontPage,
                                  teamColor: teamColor,
                                ),
                              ),
                            ),
                            IgnorePointer(
                              child: CustomPaint(
                                painter: _PageCurlFlapPainter(progress: t),
                              ),
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                ),
                // 첫 페이지(1쪽) 문항 모두 선택 시 왼쪽 슬라이드 유도 힌트
                if (_currentPage == 0 &&
                    _isPageComplete(0) &&
                    !_hasShownSwipeHintDismissed)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 14,
                    child: IgnorePointer(
                      child: Center(
                        child: _SwipeNextHintPill(color: teamColor),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),

        // 하단 OMR 답안지 + 페이지 이동 바
        Container(
          padding: const EdgeInsets.fromLTRB(14, 9, 14, 14),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: ruleColor, width: 2)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: List.generate(_questions.length, (i) {
                  final done = _picks.containsKey(i);
                  final inCurrentPage = (i ~/ 4) == _currentPage;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => _goToExamPage(i ~/ 4),
                      child: Container(
                        height: 19,
                        margin: const EdgeInsets.symmetric(horizontal: 1.5),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: done ? inkColor : const Color(0xFFEEF1F6),
                          borderRadius: BorderRadius.circular(4),
                          border: inCurrentPage
                              ? Border.all(color: teamColor, width: 1.4)
                              : null,
                        ),
                        child: Text(
                          '${i + 1}',
                          style: TextStyle(
                            fontSize: 8.2,
                            fontWeight: FontWeight.w800,
                            color: done
                                ? Colors.white
                                : (inCurrentPage
                                      ? inkColor
                                      : const Color(0xFF64748B)),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 9),
              Row(
                children: [
                  if (_currentPage > 0) ...[
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _goToExamPage(_currentPage - 1),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: inkColor,
                          side: const BorderSide(color: ruleColor),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          '← 이전 쪽',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    flex: _currentPage > 0 ? 2 : 1,
                    child: ElevatedButton(
                      onPressed: _currentPage < _pageCount - 1
                          ? () => _goToExamPage(_currentPage + 1)
                          : _submitAndGrade,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: teamColor,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        _currentPage < _pageCount - 1
                            ? '다음 쪽 (${_currentPage + 2}/$_pageCount) →'
                            : '채점하기',
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTwoColumnSheet({
    required int pageIndex,
    required Color teamColor,
  }) {
    final indices = _pageQuestionIndices(pageIndex);
    final left = indices.take(2).toList();
    final right = indices.skip(2).toList();

    return Container(
      color: paperColor,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Column(
              children: [
                for (int k = 0; k < 2; k++) ...[
                  if (k > 0)
                    Container(
                      height: 1,
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      color: const Color(0xFFD6DAE2),
                    ),
                  Expanded(
                    child: k < left.length
                        ? _buildCompactQuestionCell(
                            qi: left[k],
                            teamColor: teamColor,
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ),
          Container(
            width: 1,
            margin: const EdgeInsets.symmetric(horizontal: 9),
            color: _ruleColor.withValues(alpha: 0.65),
          ),
          Expanded(
            child: Column(
              children: [
                for (int k = 0; k < 2; k++) ...[
                  if (k > 0)
                    Container(
                      height: 1,
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      color: const Color(0xFFD6DAE2),
                    ),
                  Expanded(
                    child: k < right.length
                        ? _buildCompactQuestionCell(
                            qi: right[k],
                            teamColor: teamColor,
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactQuestionCell({
    required int qi,
    required Color teamColor,
  }) {
    const inkColor = _inkColor;
    const ruleColor = _ruleColor;
    final q = _questions[qi];
    final isJersey = q.category == '등번호';

    return SingleChildScrollView(
      padding: const EdgeInsets.only(right: 2, bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              style: const TextStyle(
                fontSize: 11.8,
                height: 1.4,
                fontWeight: FontWeight.w800,
                color: inkColor,
              ),
              children: [
                TextSpan(
                  text: _keepAll(
                    '${qi + 1}. ${q.question.replaceAll('\n', ' ')} ',
                  ),
                ),
                TextSpan(
                  text: '[${mockExamQuestionPoints(q)}점]',
                  style: const TextStyle(
                    fontSize: 10.8,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF475569),
                  ),
                ),
              ],
            ),
          ),
          if (isJersey) ...[
            const SizedBox(height: 6),
            Transform.scale(
              scale: 0.85,
              alignment: Alignment.centerLeft,
              child: IluJerseyNumberBadge(question: q, revealAnswer: false),
            ),
          ],
          if (q.imageUrl != null && q.imageUrl!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: ruleColor, width: 1),
              ),
              clipBehavior: Clip.antiAlias,
              child: q.imageUrl!.startsWith('assets/')
                  ? Image.asset(
                      q.imageUrl!,
                      width: double.infinity,
                      height: 82,
                      fit: BoxFit.cover,
                    )
                  : Image.network(
                      q.imageUrl!,
                      width: double.infinity,
                      height: 82,
                      fit: BoxFit.cover,
                    ),
            ),
          ],
          if (q.audioPath != null && q.audioPath!.isNotEmpty) ...[
            const SizedBox(height: 6),
            GestureDetector(
              onTap: () => _toggleCheerAudio(qi, q.audioPath!),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _playingQuestionIndex == qi
                      ? teamColor
                      : const Color(0xFFF3F4F6),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: _playingQuestionIndex == qi
                        ? teamColor
                        : const Color(0xFFD6DAE2),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _playingQuestionIndex == qi
                          ? Icons.stop_rounded
                          : Icons.play_arrow_rounded,
                      size: 13,
                      color: _playingQuestionIndex == qi
                          ? Colors.white
                          : inkColor,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _playingQuestionIndex == qi ? '정지' : '응원가 듣기',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: _playingQuestionIndex == qi
                            ? Colors.white
                            : inkColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 8),
          ...List.generate(q.options.length, (oi) {
            final picked = _picks[qi] == oi;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                final wasIncomplete = _picks.length < _questions.length;
                setState(() => _picks[qi] = oi);
                if (wasIncomplete &&
                    _picks.length == _questions.length &&
                    !_shownAllMarkedDialog) {
                  _shownAllMarkedDialog = true;
                  _showAllMarkedConfirmDialog(teamColor);
                }
              },
              child: Container(
                margin: const EdgeInsets.only(bottom: 4),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                decoration: BoxDecoration(
                  color: picked ? inkColor : Colors.transparent,
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 15,
                      height: 15,
                      margin: const EdgeInsets.only(top: 1),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: picked ? Colors.white : inkColor,
                          width: 1.1,
                        ),
                      ),
                      child: Text(
                        '${oi + 1}',
                        style: TextStyle(
                          fontSize: 8.8,
                          fontWeight: FontWeight.w800,
                          color: picked ? Colors.white : inkColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        _keepAll(q.options[oi]),
                        style: TextStyle(
                          fontSize: 11,
                          height: 1.32,
                          fontWeight: FontWeight.w600,
                          color: picked ? Colors.white : inkColor,
                        ),
                      ),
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

  Widget _buildGradeOnlyView({
    required Color teamColor,
    required String teamTitle,
  }) {
    const inkColor = _inkColor;
    const inkSub = _inkSub;
    const ruleColor = _ruleColor;
    final correct = _countCorrect();
    final rawScore = _calcRawScore();
    final maxRawScore = _calcMaxRawScore();
    final score = _calcScaledScore();
    final eval = _evaluate(score);
    final nick = context.read<UserProvider>().nickname ?? 'ilu 직관러';

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(12, 8, 16, 14),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(bottom: BorderSide(color: ruleColor, width: 2)),
          ),
          child: Row(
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
                child: Column(
                  children: [
                    Text.rich(
                      TextSpan(
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: inkSub,
                        ),
                        children: [
                          TextSpan(text: '2026학년도 '),
                          TextSpan(
                            text: 'ilu',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                          TextSpan(text: ' 야구능력시험'),
                        ],
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      '등급 통지표',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: inkColor,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      settings: const RouteSettings(name: '퀴즈_기록'),
                      builder: (_) => const QuizRecordPage(initialTabIndex: 1),
                    ),
                  );
                },
                tooltip: '나의 타격 기록 · 모의고사',
                icon: const Icon(
                  Icons.history_rounded,
                  size: 22,
                  color: inkColor,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: SizedBox(
                      width: constraints.maxWidth - 40,
                      child: RepaintBoundary(
                        key: _reportCardKey,
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(color: ruleColor, width: 2),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.04),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: teamColor.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  '$teamTitle 영역',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: teamColor,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                '수험생: $nick',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: inkSub,
                                ),
                              ),
                              const SizedBox(height: 12),
                              _GradeStampSlam(
                                key: ValueKey(
                                  'grade_stamp_simple_$_stampPlaySeq',
                                ),
                                finalAngle: -0.10,
                                child: _RealisticGradeStamp(
                                  size: 108,
                                  grade: eval.grade,
                                  topLabel: 'ilu 모의고사',
                                  bottomLabel: '채점 완료',
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                '$score점',
                                style: const TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w900,
                                  color: inkColor,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '$rawScore / $maxRawScore점 · $correct/${_questions.length}문항 정답',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: inkSub,
                                ),
                              ),
                              const SizedBox(height: 10),
                              if (_isSubmittingRank)
                                const Padding(
                                  padding: EdgeInsets.only(bottom: 12),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      SizedBox(
                                        width: 14,
                                        height: 14,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      ),
                                      SizedBox(width: 8),
                                      Text(
                                        '우리 팀 석차를 집계하고 있어요...',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: inkSub,
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              else if (_submitResult != null) ...[
                                Container(
                                  width: double.infinity,
                                  margin: const EdgeInsets.only(bottom: 14),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 9,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFBF6EA),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: const Color(0xFFEAD59E),
                                    ),
                                  ),
                                  child: Text(
                                    _submitResult!.status ==
                                            MockExamSubmitStatus.newBest
                                        ? '🎉 새 최고 기록 달성! 석차가 갱신됐어요'
                                        : _submitResult!.status ==
                                              MockExamSubmitStatus.firstRecord
                                        ? '✨ 첫 기록이 우리 팀 석차에 등록됐어요!'
                                        : '📝 기존 최고 기록(${_submitResult!.bestEntry.score}점 · ${MockExamRankingService.formatElapsed(_submitResult!.bestEntry.elapsedMs)})이 유지돼요',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF9A6B13),
                                    ),
                                  ),
                                ),
                                Container(
                                  width: double.infinity,
                                  margin: const EdgeInsets.only(bottom: 16),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF4F6FA),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: const Color(0xFFE2E8F0),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          children: [
                                            const Text(
                                              '영역 석차',
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w700,
                                                color: inkSub,
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              _submitResult!.totalCount < 10
                                                  ? (_submitResult!.rank == 1
                                                        ? '초대 수석!'
                                                        : '${_submitResult!.rank}위')
                                                  : '${_submitResult!.rank}위 / ${_submitResult!.totalCount}',
                                              style: const TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w900,
                                                color: inkColor,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Container(
                                        width: 1,
                                        height: 28,
                                        color: const Color(0xFFE2E8F0),
                                      ),
                                      Expanded(
                                        child: Column(
                                          children: [
                                            const Text(
                                              '백분위',
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w700,
                                                color: inkSub,
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              _submitResult!.totalCount == 1
                                                  ? '현재 수석!'
                                                  : '상위 ${_submitResult!.topPercent}%',
                                              style: const TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w900,
                                                color: Color(0xFFE11D48),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Container(
                                        width: 1,
                                        height: 28,
                                        color: const Color(0xFFE2E8F0),
                                      ),
                                      Expanded(
                                        child: Column(
                                          children: [
                                            const Text(
                                              '풀이 시간',
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w700,
                                                color: inkSub,
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              MockExamRankingService.formatElapsed(
                                                _lastElapsedMs,
                                              ),
                                              style: const TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w900,
                                                color: inkColor,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                              const SizedBox(height: 4),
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
                              const SizedBox(height: 10),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF7F8FA),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: const Color(0xFFDFE3EA),
                                  ),
                                ),
                                child: Text(
                                  _keepAll(eval.comment),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    height: 1.45,
                                    fontWeight: FontWeight.w600,
                                    color: inkColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 16),
          child: Column(
            children: [
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        settings: const RouteSettings(name: '퀴즈_랭킹'),
                        builder: (_) => QuizRankingPage(
                          initialTabIndex: 2,
                          initialMockExamTeam: _selectedTeam,
                        ),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: teamColor,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    '우리 팀 석차표 보기 →',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            settings: const RouteSettings(name: '모의고사_채점시험지'),
                            builder: (_) => MockExamReviewPage(
                              teamTitle: _teamDisplayTitle(_selectedTeam),
                              teamColor: teamColor,
                              questions: _questions,
                              picks: _picks,
                              gradeLabel: eval.grade,
                              rawScore: score,
                              maxRawScore: 100,
                              finishLabel: '성적표로 돌아가기',
                            ),
                          ),
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: inkColor,
                        side: const BorderSide(color: ruleColor),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        correct < _questions.length
                            ? '오답노트 다시 보기'
                            : '시험지 다시 보기',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _shareReport(score, correct, eval.grade),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: teamColor,
                        side: BorderSide(color: teamColor),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Icon(CupertinoIcons.share),
                          SizedBox(width: 5),
                          const Text(
                            '공유하기',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextButton(
                    onPressed: _buildExam,
                    child: const Text(
                      '다시 풀기',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: inkSub,
                      ),
                    ),
                  ),
                  const Text(
                    '·',
                    style: TextStyle(
                      color: inkSub,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          settings: const RouteSettings(name: '퀴즈_기록'),
                          builder: (_) =>
                              const QuizRecordPage(initialTabIndex: 1),
                        ),
                      );
                    },
                    child: const Text(
                      '내 모의고사 기록 보기',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: inkColor,
                      ),
                    ),
                  ),
                ],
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
    final rawScore = _calcRawScore();
    final maxRawScore = _calcMaxRawScore();
    final score = _calcScaledScore();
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
          child: Stack(
            alignment: Alignment.center,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  onPressed: () => setState(() => _showGradeOnly = true),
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
              ),
              const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text.rich(
                    TextSpan(
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        height: 1.1,
                        color: inkSub,
                      ),
                      children: [
                        TextSpan(text: '2026학년도 '),
                        TextSpan(
                          text: 'ilu',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                        TextSpan(text: ' 야구능력시험'),
                      ],
                    ),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 2),
                  Text(
                    '채점 결과 & 해설',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      height: 1.15,
                      color: inkColor,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(18),
            children: [
              RepaintBoundary(
                key: _reportSummaryCardKey,
                child: Container(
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
                                  _Cell(
                                    text: '$rawScore/$maxRawScore\n($score점)',
                                    bold: true,
                                  ),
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
                              _keepAll(eval.comment),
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
                        child: _GradeStampSlam(
                          key: ValueKey('grade_stamp_detail_$_stampPlaySeq'),
                          finalAngle: -0.17,
                          child: _RealisticGradeStamp(
                            size: 72,
                            grade: eval.grade,
                            topLabel: 'ilu',
                            bottomLabel: '채점 완료',
                            compact: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // 실제 시험지 디자인의 전용 채점·해설 뷰로 이동
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        settings: const RouteSettings(name: '모의고사_채점시험지'),
                        builder: (_) => MockExamReviewPage(
                          teamTitle: _teamDisplayTitle(_selectedTeam),
                          teamColor: teamColor,
                          questions: _questions,
                          picks: _picks,
                          rawScore: _calcScaledScore(),
                          maxRawScore: 100,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.edit_note_rounded, size: 22),
                  label: const Text(
                    '채점 시험지 · 오답노트 보기',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.2,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF14161A),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 16),
          child: Column(
            children: [
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        settings: const RouteSettings(name: '퀴즈_랭킹'),
                        builder: (_) => QuizRankingPage(
                          initialTabIndex: 2,
                          initialMockExamTeam: _selectedTeam,
                        ),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: teamColor,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    '우리 팀 석차표 보기 →',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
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
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: OutlinedButton(
                      onPressed: () => _shareReport(score, correct, eval.grade),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: teamColor,
                        side: BorderSide(color: teamColor),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        '라운지에 공유',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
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

class _IntroRuleRow extends StatelessWidget {
  final String numText;
  final String boldText;
  final String restText;

  const _IntroRuleRow({
    required this.numText,
    required this.boldText,
    required this.restText,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 17,
          height: 17,
          margin: const EdgeInsets.only(top: 1),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: const Color(0xFF14161A),
            borderRadius: BorderRadius.circular(5),
          ),
          child: Text(
            numText,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text.rich(
            TextSpan(
              style: const TextStyle(
                fontSize: 12,
                height: 1.48,
                fontWeight: FontWeight.w600,
                color: Color(0xFF474D59),
              ),
              children: [
                TextSpan(
                  text: _keepAll(boldText),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF14161A),
                  ),
                ),
                TextSpan(text: _keepAll(restText)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// 한국어 어절(단어) 중간 줄바꿈 방지 (CSS word-break: keep-all 효과)
/// grapheme cluster(`characters`) 단위로 결합해 이모지 깨짐 방지
String _keepAll(String text) {
  return text
      .split('\n')
      .map(
        (line) => line
            .split(' ')
            .map((word) => word.characters.join('\u2060'))
            .join(' '),
      )
      .join('\n');
}

/// 사선 접힘선 왼쪽 위 영역만 남기는 앞면 종이 클리퍼
class _PageCurlClipper extends CustomClipper<Path> {
  final double progress;
  const _PageCurlClipper({required this.progress});

  @override
  Path getClip(Size size) {
    final w = size.width;
    final h = size.height;
    const slope = 1.18;
    final maxD = w + h * 1.15;
    final d = progress * maxD;
    final xBottom = w - d;
    final yRight = h - d * slope;

    final path = Path();
    if (yRight > 0 && xBottom > 0) {
      path
        ..moveTo(0, 0)
        ..lineTo(w, 0)
        ..lineTo(w, yRight)
        ..lineTo(xBottom, h)
        ..lineTo(0, h)
        ..close();
    } else if (yRight <= 0 && xBottom > 0) {
      final xTop = (w - (d - h / slope)).clamp(0.0, w);
      path
        ..moveTo(0, 0)
        ..lineTo(xTop, 0)
        ..lineTo(xBottom, h)
        ..lineTo(0, h)
        ..close();
    } else if (xBottom <= 0 && yRight > 0) {
      final yLeft = (h - (d - w) * slope).clamp(0.0, h);
      path
        ..moveTo(0, 0)
        ..lineTo(w, 0)
        ..lineTo(w, yRight)
        ..lineTo(0, yLeft)
        ..close();
    } else {
      final xTop = w - (d - h / slope);
      final yLeft = h - (d - w) * slope;
      if (xTop > 0 && yLeft > 0) {
        path
          ..moveTo(0, 0)
          ..lineTo(xTop, 0)
          ..lineTo(0, yLeft)
          ..close();
      }
    }
    return path;
  }

  @override
  bool shouldReclip(covariant _PageCurlClipper oldClipper) =>
      oldClipper.progress != progress;
}

/// 오른쪽 아래 모서리를 접힘선에 거울 반사해 뾰족한 종이 뒷면을 그리는 페인터
class _PageCurlFlapPainter extends CustomPainter {
  final double progress;
  const _PageCurlFlapPainter({required this.progress});

  Offset _reflect(Offset p, Offset a, Offset b) {
    final dx = b.dx - a.dx;
    final dy = b.dy - a.dy;
    final len2 = dx * dx + dy * dy;
    if (len2 < 1e-6) return p;
    final u = ((p.dx - a.dx) * dx + (p.dy - a.dy) * dy) / len2;
    final fx = a.dx + u * dx;
    final fy = a.dy + u * dy;
    return Offset(2 * fx - p.dx, 2 * fy - p.dy);
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0.005 || progress >= 0.995) return;
    final w = size.width;
    final h = size.height;
    const slope = 1.18;
    final maxD = w + h * 1.15;
    final d = progress * maxD;
    final xBottom = w - d;
    final yRight = h - d * slope;

    final p1 = yRight >= 0
        ? Offset(w, yRight)
        : Offset((w - (d - h / slope)).clamp(0.0, w), 0);
    final p2 = xBottom >= 0
        ? Offset(xBottom, h)
        : Offset(0, (h - (d - w) * slope).clamp(0.0, h));

    final cRef = _reflect(Offset(w, h), p1, p2);
    final flap = Path()
      ..moveTo(p1.dx, p1.dy)
      ..lineTo(cRef.dx, cRef.dy);
    if (xBottom < 0) {
      final blRef = _reflect(Offset(0, h), p1, p2);
      flap.lineTo(blRef.dx, blRef.dy);
    }
    flap
      ..lineTo(p2.dx, p2.dy)
      ..close();

    canvas.drawShadow(flap, const Color(0xFF0F172A), 10, false);
    canvas.drawPath(
      flap,
      Paint()
        ..color = const Color(0xFFF1EEE4)
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      flap,
      Paint()
        ..color = const Color(0xFFCBC7B8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
  }

  @override
  bool shouldRepaint(covariant _PageCurlFlapPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// 1페이지 모든 문항 선택 완료 시 왼쪽 스와이프(슬라이드)를 유도하는 솔리드 힌트 배지
class _SwipeNextHintPill extends StatefulWidget {
  final Color color;

  const _SwipeNextHintPill({required this.color});

  @override
  State<_SwipeNextHintPill> createState() => _SwipeNextHintPillState();
}

class _SwipeNextHintPillState extends State<_SwipeNextHintPill>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, child) {
        final dx = -6.0 * Curves.easeInOut.transform(_ctrl.value);
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: widget.color,
          borderRadius: BorderRadius.circular(999),
          boxShadow: const [
            BoxShadow(
              color: Color(0x330F172A),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.swipe_left_rounded, size: 16, color: Colors.white),
            SizedBox(width: 6),
            Text(
              '← 왼쪽으로 밀어 다음 쪽 넘기기',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 채점하기 누른 직후 1.8초간 띄우는 빨간 펜 채점 중 오버레이 (솔리드 마감)
class _GradingOverlayDialog extends StatefulWidget {
  const _GradingOverlayDialog();

  @override
  State<_GradingOverlayDialog> createState() => _GradingOverlayDialogState();
}

class _GradingOverlayDialogState extends State<_GradingOverlayDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1650),
    )..forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 44),
      child: Container(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFF1E2229), width: 2),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedBuilder(
              animation: _ctrl,
              builder: (_, _) {
                final step = (_ctrl.value * 3).floor();
                return Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(3, (i) {
                    final active = i <= step;
                    final isCircle = i != 1;
                    return Container(
                      width: 36,
                      height: 36,
                      margin: const EdgeInsets.symmetric(horizontal: 6),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: active
                              ? const Color(0xFFC81E1E)
                              : const Color(0xFFE2E8F0),
                          width: 2,
                        ),
                      ),
                      child: active
                          ? Text(
                              isCircle ? '○' : '/',
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFFC81E1E),
                                height: 1,
                              ),
                            )
                          : Text(
                              '${i + 1}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF94A3B8),
                              ),
                            ),
                    );
                  }),
                );
              },
            ),
            const SizedBox(height: 18),
            const Text(
              '빨간 펜으로 채점 중...',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.3,
                color: Color(0xFF14161A),
              ),
            ),
            const SizedBox(height: 5),
            const Text(
              '정답과 오답을 확인하고 있어요',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 16),
            AnimatedBuilder(
              animation: _ctrl,
              builder: (_, _) => ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: _ctrl.value,
                  minHeight: 5,
                  backgroundColor: const Color(0xFFE2E8F0),
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    Color(0xFFC81E1E),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 실제 붉은 고무인/확인도장 질감 위젯 (이중 원형 테두리 + 구분 실선 + 인주 스펙클)
class _RealisticGradeStamp extends StatelessWidget {
  final double size;
  final String grade;
  final String topLabel;
  final String bottomLabel;
  final bool compact;

  static const Color _inkRed = Color(0xFFB91C1C);

  const _RealisticGradeStamp({
    required this.size,
    required this.grade,
    required this.topLabel,
    required this.bottomLabel,
    this.compact = false,
  });

  Widget _buildTopStampLabel() {
    final baseStyle = TextStyle(
      fontSize: compact ? 6.5 : 8.5,
      fontWeight: FontWeight.w800,
      letterSpacing: compact ? 0.4 : 0.7,
      color: _inkRed,
    );
    if (!topLabel.contains('ilu')) {
      return Text(topLabel, maxLines: 1, style: baseStyle);
    }
    final parts = topLabel.split('ilu');
    final spans = <InlineSpan>[];
    for (var i = 0; i < parts.length; i++) {
      if (parts[i].isNotEmpty) {
        spans.add(TextSpan(text: parts[i]));
      }
      if (i < parts.length - 1) {
        spans.add(
          TextSpan(
            text: 'ilu',
            style: baseStyle.copyWith(
              fontWeight: FontWeight.w900,
              fontStyle: FontStyle.italic,
            ),
          ),
        );
      }
    }
    return Text.rich(TextSpan(style: baseStyle, children: spans), maxLines: 1);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // 바깥쪽 굵은 원형 인주 테두리
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: const Color(0xFFFDFBFB),
              shape: BoxShape.circle,
              border: Border.all(color: _inkRed, width: compact ? 2.6 : 3.4),
            ),
          ),
          // 안쪽 얇은 이중 원형 테두리
          Container(
            width: size - (compact ? 8 : 11),
            height: size - (compact ? 8 : 11),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: _inkRed.withValues(alpha: 0.78),
                width: compact ? 1.0 : 1.2,
              ),
            ),
          ),
          // 도장 중앙 텍스트 (상단 라벨 / 실선 / 등급 / 실선 / 하단 라벨)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: compact ? 9 : 13),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildTopStampLabel(),
                SizedBox(height: compact ? 1.5 : 2.5),
                Container(
                  height: compact ? 0.8 : 1.1,
                  width: size * 0.62,
                  color: _inkRed.withValues(alpha: 0.85),
                ),
                SizedBox(height: compact ? 1.5 : 2.5),
                Text(
                  grade,
                  style: TextStyle(
                    fontSize: compact ? 15.5 : 25,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.9,
                    height: 1.05,
                    color: _inkRed,
                  ),
                ),
                SizedBox(height: compact ? 1.5 : 2.5),
                Container(
                  height: compact ? 0.8 : 1.1,
                  width: size * 0.62,
                  color: _inkRed.withValues(alpha: 0.85),
                ),
                SizedBox(height: compact ? 1.5 : 2.5),
                Text(
                  bottomLabel,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: compact ? 7 : 9.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.4,
                    color: _inkRed,
                  ),
                ),
              ],
            ),
          ),
          // 미세한 고무 도장 인주 질감(종이 결에 살짝 비어 보이는 흰 점들)
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: const _StampTexturePainter()),
            ),
          ),
        ],
      ),
    );
  }
}

class _StampTexturePainter extends CustomPainter {
  const _StampTexturePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rng = Random(2026);
    final speck = Paint()
      ..color = Colors.white.withValues(alpha: 0.34)
      ..style = PaintingStyle.fill;
    final center = Offset(size.width / 2, size.height / 2);
    final maxR = size.width * 0.50;

    for (var i = 0; i < 64; i++) {
      final angle = rng.nextDouble() * pi * 2;
      final radius = sqrt(rng.nextDouble()) * maxR;
      final dx = center.dx + cos(angle) * radius;
      final dy = center.dy + sin(angle) * radius;
      final dotR = 0.45 + rng.nextDouble() * 1.15;
      canvas.drawCircle(Offset(dx, dy), dotR, speck);
    }
  }

  @override
  bool shouldRepaint(covariant _StampTexturePainter oldDelegate) => false;
}

/// 성적표 등급 도장이 멀리서 묵직하게 '쿵!' 찍히는 애니메이션 위젯 (햅틱 + 리코일 포함)
class _GradeStampSlam extends StatefulWidget {
  final Widget child;
  final double finalAngle;

  const _GradeStampSlam({
    super.key,
    required this.child,
    required this.finalAngle,
  });

  @override
  State<_GradeStampSlam> createState() => _GradeStampSlamState();
}

class _GradeStampSlamState extends State<_GradeStampSlam>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  bool _impacted = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 920),
    );
    _ctrl.addListener(() {
      if (!_impacted && _ctrl.value >= 0.62) {
        _impacted = true;
        HapticFeedback.heavyImpact();
      }
    });
    // 성적표 진입 직후 잠깐 뜸 들인 뒤 멀리서 묵직하게 떨어지도록 지연
    Future.delayed(const Duration(milliseconds: 220), () {
      if (mounted) _ctrl.forward();
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, child) {
        final t = _ctrl.value;
        double scale;
        double angle;
        double opacity;
        double offsetY;

        if (t < 0.62) {
          // 멀리(scale 4.0, 위쪽 -24px)에서 묵직하게 가속 낙하
          final p = Curves.easeInQuart.transform(t / 0.62);
          scale = 4.0 - (4.0 - 0.86) * p;
          angle = (widget.finalAngle - 0.52) + 0.52 * p;
          offsetY = -24.0 * (1.0 - p);
          opacity = (t / 0.28).clamp(0.0, 1.0);
        } else {
          // '쿵!' 닿은 순간 살짝 눌렸다가 고무 도장처럼 정착
          final p = Curves.easeOutBack.transform((t - 0.62) / 0.38);
          scale = 0.86 + (1.0 - 0.86) * p;
          angle = widget.finalAngle;
          offsetY = 0.0;
          opacity = 1.0;
        }

        return Opacity(
          opacity: opacity,
          child: Transform.translate(
            offset: Offset(0, offsetY),
            child: Transform.rotate(
              angle: angle,
              child: Transform.scale(scale: scale, child: child),
            ),
          ),
        );
      },
      child: widget.child,
    );
  }
}
