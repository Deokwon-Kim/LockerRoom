import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/data/jersey_number_data.dart';
import 'package:lockerroom/page/quiz/quiz_result_page.dart';
import 'package:lockerroom/provider/quiz_provider.dart';
import 'package:lockerroom/provider/quiz_ranking_provider.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:lockerroom/provider/user_provider.dart';
import 'package:lockerroom/services/quiz_remote_service.dart';
import 'package:lockerroom/services/rewarded_ad_service.dart';
import 'package:provider/provider.dart';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:lockerroom/widgets/liquid_glass_ui.dart';

class QuizPlayPage extends StatefulWidget {
  final String category;
  final QuizMode mode;
  final String difficulty;
  final List<WrongQuizReviewItem>? reviewItems;
  const QuizPlayPage({
    super.key,
    required this.category,
    this.mode = QuizMode.normal,
    this.difficulty = 'all',
    this.reviewItems,
  });

  @override
  State<QuizPlayPage> createState() => _QuizPlayPageState();
}

class _QuizPlayPageState extends State<QuizPlayPage> {
  final AudioPlayer _audioPlayer = AudioPlayer();
  final AudioPlayer _tickPlayer = AudioPlayer();
  int _lastTickedSecond = -1;
  bool _isPlaying = false;
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;
  bool _isQuestionVisible = true; // 가사 퀴즈용 시퀀셜 노출 제어
  bool _isFinishing = false;
  bool _autoFinishScheduled = false;
  bool _hasStartedSession = false;
  bool _showThreeOutBriefing = false;
  bool _showPlayBallOverlay = false;
  bool _dontShowBriefingAgain = false;
  int _lastShownPitcherPhase = 1;
  int? _activeBroadcastPhase;

  // 스트림 구독 저장
  StreamSubscription? _durationSubscription;
  StreamSubscription? _positionSubscription;
  StreamSubscription? _stateSubscription;
  StreamSubscription? _completeSubscription;

  @override
  void initState() {
    super.initState();

    // 오디오 플레이어 리스너 설정
    _durationSubscription = _audioPlayer.onDurationChanged.listen((duration) {
      if (mounted) setState(() => _duration = duration);
    });

    _positionSubscription = _audioPlayer.onPositionChanged.listen((position) {
      if (mounted) setState(() => _position = position);
    });

    _stateSubscription = _audioPlayer.onPlayerStateChanged.listen((state) {
      if (mounted) setState(() => _isPlaying = state == PlayerState.playing);
    });

    _completeSubscription = _audioPlayer.onPlayerComplete.listen((_) {
      if (mounted) {
        setState(() {
          _isPlaying = false;
          _position = Duration.zero;
          _isQuestionVisible = true; // 노래 끝나면 문제 노출
        });
        // 최초 자동 재생 종료 시점에만 카운트다운 시작 (재재생 시 무시됨)
        context.read<QuizProvider>().startTimerAfterAutoAudio();
      }
    });

    // 퀴즈 시작
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      if (widget.reviewItems != null && widget.reviewItems!.isNotEmpty) {
        await _beginQuizSession();
        return;
      }
      if (widget.mode == QuizMode.threeOut) {
        final prefs = await SharedPreferences.getInstance();
        final skipBriefing = prefs.getBool('skip_three_out_briefing') ?? false;
        if (!mounted) return;
        if (!skipBriefing) {
          setState(() => _showThreeOutBriefing = true);
          return;
        }
        await _triggerPlayBallAndStart();
      } else {
        await _beginQuizSession();
      }
    });
  }

  Future<void> _triggerPlayBallAndStart() async {
    if (!mounted) return;
    if (_dontShowBriefingAgain) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('skip_three_out_briefing', true);
    }
    setState(() {
      _showThreeOutBriefing = false;
      _showPlayBallOverlay = true;
    });

    try {
      await _audioPlayer.stop();
      await _audioPlayer.play(AssetSource('audio/playball.m4a'));
    } catch (e) {
      debugPrint('PLAYBALL 사운드 재생 오류: $e');
    }

    await Future.delayed(const Duration(milliseconds: 1100));
    if (!mounted) return;
    setState(() => _showPlayBallOverlay = false);
    await _beginQuizSession();
  }

  Future<void> _beginQuizSession() async {
    if (!mounted) return;
    final provider = context.read<QuizProvider>();
    if (widget.reviewItems != null && widget.reviewItems!.isNotEmpty) {
      provider.startWrongReview(widget.category, widget.reviewItems!);
      if (!mounted) return;
      setState(() => _hasStartedSession = true);
      if (provider.currentQuestion?.audioPath != null) {
        _playAudio(provider.currentQuestion!.audioPath!);
      }
      return;
    }
    if (widget.mode == QuizMode.threeOut) {
      _lastShownPitcherPhase = 1;
      _activeBroadcastPhase = null;
    }
    await provider.startQuiz(
      widget.category,
      mode: widget.mode,
      difficulty: widget.difficulty,
    );
    if (!mounted) return;
    setState(() => _hasStartedSession = true);

    // 카테고리별 팝업 및 재생 설정
    if (widget.category == '응원가(인트로)') {
      _checkAndShowCheerSongPopup();
    } else if (widget.category == '응원가(가사)') {
      setState(() => _isQuestionVisible = false); // 시작 시 숨김
      _checkAndShowLyricsQuizPopup();
    } else {
      // 기타 카테고리: 첫 문제에 오디오가 있으면 자동 재생
      if (provider.currentQuestion?.audioPath != null) {
        _playAudio(provider.currentQuestion!.audioPath!);
      }
    }
  }

  // 팝업 표시 여부 확인 및 표시
  Future<void> _checkAndShowCheerSongPopup() async {
    final prefs = await SharedPreferences.getInstance();
    final bool dontShowAgain = prefs.getBool('dontShowCheerSongPopup') ?? false;

    if (!dontShowAgain) {
      if (mounted) _showCheerSongGuidePopup();
    } else {
      // 팝업 안 띄우는 경우 바로 재생
      final provider = context.read<QuizProvider>();
      if (provider.currentQuestion?.audioPath != null) {
        _playAudio(provider.currentQuestion!.audioPath!);
      }
    }
  }

  // 응원가 퀴즈 설명 팝업
  void _showCheerSongGuidePopup() {
    final isDarkMode =
        MediaQuery.of(context).platformBrightness == Brightness.dark;
    bool isChecked = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: const Color(0x6B0F172A),
      builder: (dialogCtx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) {
          final teamColor =
              context.read<TeamProvider>().selectedTeam?.color ??
              const Color(0xFF131230);
          final cardColor = isDarkMode ? const Color(0xFF151D2E) : WHITE;
          final boxColor = isDarkMode
              ? const Color(0xFF1B253A)
              : const Color(0xFFF9FAFC);
          final borderColor = isDarkMode
              ? const Color(0xFF26324B)
              : const Color(0xFFE8ECF2);
          final inkColor = isDarkMode ? WHITE : const Color(0xFF14161A);
          final subColor = isDarkMode
              ? const Color(0xFFA3B1C6)
              : const Color(0xFF5B6472);
          final mutedColor = isDarkMode
              ? const Color(0xFF7C8BA3)
              : const Color(0xFF8A93A2);
          final tintBg = teamColor.withValues(alpha: isDarkMode ? 0.2 : 0.09);

          Widget guideRow(String emoji, String title, String desc) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: borderColor),
                  ),
                  child: Text(emoji, style: const TextStyle(fontSize: 15)),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2,
                            color: inkColor,
                            fontFamily: 'Pretendard',
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          desc,
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.38,
                            color: subColor,
                            fontFamily: 'Pretendard',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          }

          return Dialog(
            backgroundColor: Colors.transparent,
            insetPadding: const EdgeInsets.symmetric(horizontal: 22),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 26, 20, 20),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(26),
                border: Border.all(color: borderColor),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(
                      alpha: isDarkMode ? 0.42 : 0.14,
                    ),
                    blurRadius: 40,
                    offset: const Offset(0, 16),
                  ),
                ],
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 58,
                      height: 58,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: tintBg,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isDarkMode
                              ? Colors.white.withValues(alpha: 0.12)
                              : teamColor.withValues(alpha: 0.08),
                        ),
                      ),
                      child: Icon(
                        Icons.music_note_rounded,
                        size: 28,
                        color: isDarkMode ? WHITE : teamColor,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: tintBg,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'CHEER SONG QUIZ',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.6,
                          color: isDarkMode
                              ? const Color(0xFFE2E8F0)
                              : teamColor,
                          fontFamily: 'Pretendard',
                        ),
                      ),
                    ),
                    const SizedBox(height: 9),
                    Text(
                      '응원가 들을 준비 되셨나요?',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.5,
                        color: inkColor,
                        fontFamily: 'Pretendard',
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '소리 켜고 가볍게 즐겨보세요!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.45,
                        color: subColor,
                        fontFamily: 'Pretendard',
                      ),
                    ),
                    const SizedBox(height: 18),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: boxColor,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: borderColor),
                      ),
                      child: Column(
                        children: [
                          guideRow('🎵', '자동 재생', '문제가 열리면 응원가가 바로 흘러나와요'),
                          const SizedBox(height: 12),
                          guideRow(
                            '🔁',
                            '여러 번 다시 듣기',
                            '1~5초로 짧지만 언제든 다시 들을 수 있어요',
                          ),
                          const SizedBox(height: 12),
                          guideRow(
                            '🎧',
                            '이어폰 · 볼륨 체크',
                            '이어폰으로 들으면 전주가 훨씬 선명해요',
                          ),
                          const SizedBox(height: 12),
                          guideRow('⚾', '선수 · 가사 맞히기', '주인공이나 빈칸 가사를 골라주세요'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 15),
                    GestureDetector(
                      onTap: () => setDialogState(() => isChecked = !isChecked),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 140),
                              width: 20,
                              height: 20,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: isChecked ? teamColor : cardColor,
                                borderRadius: BorderRadius.circular(7),
                                border: Border.all(
                                  color: isChecked
                                      ? teamColor
                                      : const Color(0xFFCBD5E1),
                                  width: 1.5,
                                ),
                              ),
                              child: isChecked
                                  ? const Icon(
                                      Icons.check_rounded,
                                      size: 13,
                                      color: WHITE,
                                    )
                                  : null,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '다시 보지 않기',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: isChecked ? inkColor : mutedColor,
                                fontFamily: 'Pretendard',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: () async {
                          if (isChecked) {
                            final prefs = await SharedPreferences.getInstance();
                            await prefs.setBool('dontShowCheerSongPopup', true);
                          }
                          if (!dialogCtx.mounted) return;
                          Navigator.pop(dialogCtx);
                          final provider = context.read<QuizProvider>();
                          if (provider.currentQuestion?.audioPath != null) {
                            _playAudio(provider.currentQuestion!.audioPath!);
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: teamColor,
                          foregroundColor: WHITE,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: const Text(
                          '좋아요, 시작하기',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.2,
                            fontFamily: 'Pretendard',
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // 가사 퀴즈 팝업 확인
  Future<void> _checkAndShowLyricsQuizPopup() async {
    final prefs = await SharedPreferences.getInstance();
    final bool dontShowAgain =
        prefs.getBool('dontShowLyricsQuizPopup') ?? false;

    if (!dontShowAgain) {
      if (mounted) _showLyricsQuizGuidePopup();
    } else {
      // 팝업 안 띄우는 경우 바로 재생
      final provider = context.read<QuizProvider>();
      if (provider.currentQuestion?.audioPath != null) {
        _playAudio(provider.currentQuestion!.audioPath!);
      }
    }
  }

  // 가사 퀴즈 설명 팝업 (인트로 퀴즈 팝업과 동일한 클린 화이트 톤으로 통일)
  void _showLyricsQuizGuidePopup() {
    final isDarkMode =
        MediaQuery.of(context).platformBrightness == Brightness.dark;
    final teamColor =
        context.read<TeamProvider>().selectedTeam?.color ??
        const Color(0xFF131230);
    final surface = isDarkMode ? const Color(0xFF162138) : WHITE;
    final groupBg = isDarkMode
        ? const Color(0xFF0F172A)
        : const Color(0xFFF8FAFC);
    final pillBg = isDarkMode
        ? const Color(0xFF24324F)
        : const Color(0xFFECEDF1);
    final line = isDarkMode ? const Color(0xFF24324F) : const Color(0xFFE2E8F0);
    final ink = isDarkMode ? WHITE : const Color(0xFF14161A);
    final muted = isDarkMode
        ? const Color(0xFF94A3B8)
        : const Color(0xFF64748B);
    bool isChecked = false;

    Widget buildRuleRow({
      required IconData icon,
      required String title,
      required String desc,
    }) {
      return Row(
        children: [
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: line),
            ),
            child: Icon(icon, color: isDarkMode ? WHITE : teamColor, size: 19),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: ink,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 1.5),
                Text(
                  desc,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: const Color(0x880F172A),
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          return Dialog(
            backgroundColor: Colors.transparent,
            elevation: 0,
            insetPadding: const EdgeInsets.symmetric(horizontal: 22),
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 26, 20, 20),
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(28),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 상단 중앙 라운드 사각 아이콘
                  Container(
                    width: 62,
                    height: 62,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: pillBg,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Icon(
                      Icons.lyrics_rounded,
                      color: isDarkMode ? WHITE : teamColor,
                      size: 30,
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 아이브로우 캡슐 배지
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: pillBg,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'CHEER SONG QUIZ',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.6,
                        color: ink,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // 타이틀 & 서브타이틀
                  Text(
                    '가사 맞힐 준비 되셨나요?',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.5,
                      color: ink,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '소리 켜고 가볍게 즐겨보세요!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: muted,
                    ),
                  ),
                  const SizedBox(height: 18),

                  // 단일 그룹 안내 카드 (인트로 팝업과 동일 구조)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 15,
                    ),
                    decoration: BoxDecoration(
                      color: groupBg,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: line),
                    ),
                    child: Column(
                      children: [
                        buildRuleRow(
                          icon: Icons.music_note_rounded,
                          title: '자동 재생',
                          desc: '문제가 열리면 응원가가 바로 흘러나와요',
                        ),
                        const SizedBox(height: 13),
                        buildRuleRow(
                          icon: Icons.hearing_rounded,
                          title: '빈칸 맞히기',
                          desc: '가사를 잘 듣고 빈칸에 들어갈 말을 골라요',
                        ),
                        const SizedBox(height: 13),
                        buildRuleRow(
                          icon: Icons.checklist_rounded,
                          title: '객관식 진행',
                          desc: '직접 입력 없이 보기에서 편하게 선택해요',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 중앙 정렬 다시 보지 않기
                  GestureDetector(
                    onTap: () => setState(() => isChecked = !isChecked),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 20,
                          height: 20,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: isChecked ? teamColor : Colors.transparent,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: isChecked
                                  ? teamColor
                                  : const Color(0xFFCBD5E1),
                              width: 1.5,
                            ),
                          ),
                          child: isChecked
                              ? const Icon(
                                  Icons.check_rounded,
                                  size: 14,
                                  color: WHITE,
                                )
                              : null,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '다시 보지 않기',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 하단 솔리드 CTA 버튼
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: () async {
                        if (isChecked) {
                          final prefs = await SharedPreferences.getInstance();
                          await prefs.setBool('dontShowLyricsQuizPopup', true);
                        }
                        if (!context.mounted) return;
                        Navigator.pop(context);
                        final provider = context.read<QuizProvider>();
                        if (provider.currentQuestion?.audioPath != null) {
                          _playAudio(provider.currentQuestion!.audioPath!);
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: teamColor,
                        foregroundColor: WHITE,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Text(
                        '좋아요, 시작하기',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // 가이드 아이템 빌더
  Widget _buildGuideItem(String emoji, String text) {
    final isDarkMode =
        MediaQuery.of(context).platformBrightness == Brightness.dark;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(emoji, style: const TextStyle(fontSize: 20)),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 14,
              height: 1.4,
              color: isDarkMode ? Colors.white70 : GRAYSCALE_LABEL_800,
            ),
          ),
        ),
      ],
    );
  }

  @override
  void didUpdateWidget(QuizPlayPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 카테고리가 변경되면 오디오 정지
    if (oldWidget.category != widget.category) {
      _audioPlayer.stop();
    }
  }

  // 오디오 재생 헬퍼 메서드 (원격 음원은 로컬 캐시 우선 재생 + 다음 문제 프리페치)
  Future<void> _playAudio(String audioPath) async {
    final upcoming = context
        .read<QuizProvider>()
        .currentQuestions
        .map((q) => q.audioPath)
        .whereType<String>()
        .where((p) => p.startsWith('http'))
        .toList();
    if (upcoming.isNotEmpty) {
      QuizRemoteService.instance.prefetchAudioPaths(upcoming);
    }
    try {
      await _audioPlayer.stop(); // 기존 재생 중지
      final source = await QuizRemoteService.instance.resolvePlayableSource(
        audioPath,
      );
      await _audioPlayer.play(source);
    } catch (e) {
      debugPrint('오디오 재생 실패 (카운트 즉시 시작): $e');
      if (mounted) {
        context.read<QuizProvider>().startTimerAfterAutoAudio();
      }
    }
  }

  @override
  void dispose() {
    // 스트림 구독 취소
    _durationSubscription?.cancel();
    _positionSubscription?.cancel();
    _stateSubscription?.cancel();
    _completeSubscription?.cancel();

    _audioPlayer.dispose(); // 메모리 누수 방지
    _tickPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode =
        MediaQuery.of(context).platformBrightness == Brightness.dark;
    final teamProvider = context.read<TeamProvider>();
    final selectedTeamColor = teamProvider.selectedTeam?.color;
    if (_showPlayBallOverlay) {
      return _buildPlayBallOverlay(selectedTeamColor ?? BUTTON);
    }
    if (_showThreeOutBriefing) {
      return _buildThreeOutBriefingScreen(
        selectedTeamColor ?? BUTTON,
        isDarkMode,
      );
    }
    return Consumer<QuizProvider>(
      builder: (context, quizProvider, child) {
        if (!_hasStartedSession || quizProvider.isLoading) {
          return Scaffold(
            backgroundColor: isDarkMode
                ? const Color(0xFF0F172A)
                : BACKGROUND_COLOR,
            body: Center(child: CircularProgressIndicator(color: BUTTON)),
          );
        }

        final question = quizProvider.currentQuestion;
        if (question == null) {
          return Scaffold(
            backgroundColor: isDarkMode
                ? const Color(0xFF0F172A)
                : BACKGROUND_COLOR,
            body: const Center(child: Text('문제를 불러올 수 없습니다.')),
          );
        }

        if (_hasStartedSession && quizProvider.isThreeOutMode) {
          if (quizProvider.isShutout && _lastShownPitcherPhase < 99) {
            _lastShownPitcherPhase = 99;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              HapticFeedback.vibrate();
              setState(() => _activeBroadcastPhase = 99);
            });
          } else if (!quizProvider.isGameOver &&
              quizProvider.inning >= 7 &&
              _lastShownPitcherPhase < 7) {
            _lastShownPitcherPhase = 7;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              HapticFeedback.heavyImpact();
              setState(() => _activeBroadcastPhase = 7);
              Future.delayed(const Duration(milliseconds: 3100), () {
                if (mounted && _activeBroadcastPhase == 7) {
                  setState(() => _activeBroadcastPhase = null);
                }
              });
            });
          } else if (!quizProvider.isGameOver &&
              quizProvider.inning >= 4 &&
              _lastShownPitcherPhase < 4) {
            _lastShownPitcherPhase = 4;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              HapticFeedback.mediumImpact();
              setState(() => _activeBroadcastPhase = 4);
              Future.delayed(const Duration(milliseconds: 2400), () {
                if (mounted && _activeBroadcastPhase == 4) {
                  setState(() => _activeBroadcastPhase = null);
                }
              });
            });
          }

          // 5초 이하 카운트다운 째깍째깍 효과음 + 가벼운 햅틱
          if (!quizProvider.showExplanation &&
              !quizProvider.isGameOver &&
              !quizProvider.isWaitingForAudio) {
            final rem = quizProvider.remainingSeconds;
            if (rem > 5) {
              _lastTickedSecond = -1;
            } else if (rem >= 1 && rem <= 5 && rem != _lastTickedSecond) {
              _lastTickedSecond = rem;
              final asset = rem.isOdd
                  ? 'audio/timer_tick.wav'
                  : 'audio/timer_tock.wav';
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!mounted) return;
                HapticFeedback.selectionClick();
                _tickPlayer
                    .stop()
                    .then((_) {
                      if (!mounted) return;
                      _tickPlayer.play(AssetSource(asset), volume: 0.78);
                    })
                    .catchError((_) {});
              });
            }
          } else if (_lastTickedSecond != -1) {
            _lastTickedSecond = -1;
          }
        }

        if (_hasStartedSession &&
            quizProvider.isGameOver &&
            !_isFinishing &&
            !_autoFinishScheduled) {
          _autoFinishScheduled = true;
          final delayMs = quizProvider.isShutout ? 2300 : 800;
          Future.delayed(Duration(milliseconds: delayMs), () {
            if (mounted &&
                !_isFinishing &&
                _hasStartedSession &&
                quizProvider.isGameOver) {
              _finishQuiz(this.context, quizProvider);
            }
          });
        }

        return Stack(
          children: [
            Scaffold(
              backgroundColor: isDarkMode
                  ? const Color(0xFF090D16)
                  : BACKGROUND_COLOR,
              appBar: AppBar(
                toolbarHeight: 46,
                backgroundColor: isDarkMode
                    ? const Color(0xFF090D16)
                    : BACKGROUND_COLOR,
                elevation: 0,
                scrolledUnderElevation: 0,
                title: Text(
                  quizProvider.isPracticeMode
                      ? '${widget.category} · 연습 타석'
                      : widget.category,
                  style: TextStyle(
                    fontSize: 17,
                    fontFamily: 'Pretendard',
                    fontWeight: FontWeight.bold,
                    color: isDarkMode ? WHITE : BLACK,
                  ),
                ),
                leading: IconButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  icon: Icon(
                    Icons.arrow_back_ios,
                    size: 19,
                    color: isDarkMode ? WHITE : BLACK,
                  ),
                ),
                actions: [
                  Padding(
                    padding: const EdgeInsets.only(right: 16.0),
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: isDarkMode
                              ? Colors.white.withValues(alpha: 0.06)
                              : GRAYSCALE_LABEL_100,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          quizProvider.isWrongReviewMode
                              ? '오답 복습 ${quizProvider.currentQuestionsIndex + 1}/${quizProvider.totalQuestions}'
                              : quizProvider.isThreeOutMode
                              ? '${quizProvider.inning}회 · ${quizProvider.score}P'
                              : '${quizProvider.currentQuestionsIndex + 1}/${quizProvider.totalQuestions}',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            fontFamily: 'Pretendard',
                            color: isDarkMode ? const Color(0xFFF5C451) : BLACK,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              body: Column(
                children: [
                  // 진행도 바
                  LinearProgressIndicator(
                    value: quizProvider.isThreeOutMode
                        ? (quizProvider.remainingSeconds /
                                  QuizProvider.defaultQuestionSeconds)
                              .clamp(0.0, 1.0)
                        : quizProvider.progress,
                    backgroundColor: isDarkMode
                        ? Colors.white10
                        : GRAYSCALE_LABEL_200,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      quizProvider.isThreeOutMode &&
                              quizProvider.remainingSeconds <= 5
                          ? RED_DANGER_TEXT_50
                          : (selectedTeamColor ?? BLUE_SECONDARY_600),
                    ),
                    minHeight: 4,
                  ),
                  _buildBaseballHud(quizProvider, isDarkMode),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final needsScroll =
                            constraints.maxHeight < 410 ||
                            question.imageUrl != null ||
                            quizProvider.showExplanation;

                        final content = Padding(
                          padding: const EdgeInsets.fromLTRB(14, 6, 14, 4),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // 난이도 배지 + 문제 번호
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _getDifficultyColor(
                                        question.difficulty,
                                      ),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      _getDifficultyText(question.difficulty),
                                      style: const TextStyle(
                                        color: WHITE,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  if (quizProvider.isWrongReviewMode) ...[
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 9,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFEF2F2),
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                        border: Border.all(
                                          color: const Color(0xFFFECDD3),
                                        ),
                                      ),
                                      child: Text(
                                        quizProvider.currentPreviousWrongSelection ==
                                                    null ||
                                                quizProvider
                                                        .currentPreviousWrongSelection! <
                                                    0
                                            ? '이전: 시간 초과'
                                            : '이전 선택: ${quizProvider.currentPreviousWrongSelection! + 1}번',
                                        style: const TextStyle(
                                          color: Color(0xFFDC2626),
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                  ],
                                  Text(
                                    '타석 #${quizProvider.currentQuestionsIndex + 1}',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: isDarkMode
                                          ? Colors.white54
                                          : GRAYSCALE_LABEL_500,
                                    ),
                                  ),
                                  const Spacer(),
                                  Builder(
                                    builder: (_) {
                                      final d = question.difficulty;
                                      final (
                                        String lbl,
                                        Color col,
                                      ) = switch (d) {
                                        'easy' => (
                                          '쉬움',
                                          const Color(0xFF16A34A),
                                        ),
                                        'medium' => (
                                          '보통',
                                          const Color(0xFFD97706),
                                        ),
                                        'hard' => (
                                          '어려움',
                                          const Color(0xFFE11D48),
                                        ),
                                        _ => ('보통', const Color(0xFF64748B)),
                                      };
                                      return Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: col.withValues(alpha: 0.12),
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                          border: Border.all(
                                            color: col.withValues(alpha: 0.3),
                                          ),
                                        ),
                                        child: Text(
                                          lbl,
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w800,
                                            fontFamily: 'Pretendard',
                                            color: col,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),

                              if (_isQuestionVisible ||
                                  quizProvider.showExplanation) ...[
                                Builder(
                                  builder: (context) {
                                    String questionDisplay = question.question;
                                    final isLyricType =
                                        widget.category == '응원가(가사)';

                                    if (isLyricType &&
                                        quizProvider.showExplanation) {
                                      final correctOption = question
                                          .options[question.correctIndex];
                                      if (questionDisplay.contains('(')) {
                                        questionDisplay = questionDisplay
                                            .replaceAll(
                                              RegExp(r'\(.*?\)'),
                                              '[$correctOption]',
                                            );
                                      } else {
                                        questionDisplay =
                                            '$questionDisplay\n👉 정답: $correctOption';
                                      }
                                    }

                                    return Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 11,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isDarkMode
                                            ? const Color(0xFF131B2E)
                                            : WHITE,
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: isDarkMode
                                              ? Colors.white10
                                              : GRAYSCALE_LABEL_200,
                                        ),
                                      ),
                                      child: Text(
                                        questionDisplay,
                                        maxLines: needsScroll ? null : 4,
                                        overflow: needsScroll
                                            ? TextOverflow.visible
                                            : TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: isLyricType ? 16.5 : 17.5,
                                          fontWeight: FontWeight.bold,
                                          fontFamily: 'Pretendard',
                                          height: 1.35,
                                          color: isDarkMode ? WHITE : BLACK,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                                const SizedBox(height: 10),

                                if (question.category == '등번호') ...[
                                  IluJerseyNumberBadge(
                                    question: question,
                                    revealAnswer: quizProvider.showExplanation,
                                  ),
                                  const SizedBox(height: 10),
                                ],

                                if (question.imageUrl != null) ...[
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: Image.network(
                                      question.imageUrl!,
                                      width: double.infinity,
                                      height: 140,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                ],
                              ],

                              if (question.audioPath != null) ...[
                                _buildAudioPlayer(question.audioPath!),
                                const SizedBox(height: 8),
                              ],

                              if (_isQuestionVisible ||
                                  quizProvider.showExplanation) ...[
                                if (needsScroll)
                                  Column(
                                    children: List.generate(
                                      question.options.length,
                                      (index) => _buildOptionButton(
                                        context,
                                        quizProvider,
                                        index,
                                        question.options[index],
                                      ),
                                    ),
                                  )
                                else
                                  Expanded(
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: List.generate(
                                        question.options.length,
                                        (index) => Expanded(
                                          child: _buildOptionButton(
                                            context,
                                            quizProvider,
                                            index,
                                            question.options[index],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),

                                // 야구 찬스 카드 3종 (비디오 판독, 대타 기용, 작전 타임)
                                _buildChanceCardsRow(quizProvider, isDarkMode),

                                if (quizProvider.showExplanation) ...[
                                  const SizedBox(height: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          quizProvider.isCurrentAnswerCorrect ==
                                              true
                                          ? GREEN_SUCCESS_SURFACE_5
                                          : RED_DANGER_SURFACE_5,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color:
                                            quizProvider
                                                    .isCurrentAnswerCorrect ==
                                                true
                                            ? GREEN_SUCCESS_BORDER_10
                                            : RED_DANGER_BORDER_10,
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Icon(
                                              quizProvider.isCurrentAnswerCorrect ==
                                                      true
                                                  ? Icons.check_circle
                                                  : Icons.cancel,
                                              size: 17,
                                              color:
                                                  quizProvider
                                                          .isCurrentAnswerCorrect ==
                                                      true
                                                  ? GREEN_SUCCESS_TEXT_50
                                                  : RED_DANGER_TEXT_50,
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              quizProvider.isCurrentAnswerCorrect ==
                                                      true
                                                  ? '정답입니다!'
                                                  : '오답입니다',
                                              style: TextStyle(
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.bold,
                                                fontFamily: 'Pretendard',
                                                color:
                                                    quizProvider
                                                            .isCurrentAnswerCorrect ==
                                                        true
                                                    ? GREEN_SUCCESS_TEXT_50
                                                    : RED_DANGER_TEXT_50,
                                              ),
                                            ),
                                            const Spacer(),
                                            GestureDetector(
                                              onTap: () => _showQuizReportSheet(
                                                context,
                                                question.quizId,
                                                question.category,
                                              ),
                                              child: const Text(
                                                '오류 제보',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w700,
                                                  color: GRAYSCALE_LABEL_600,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          question.explanation,
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            height: 1.4,
                                            color: GRAYSCALE_LABEL_900,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                ],
                              ],
                            ],
                          ),
                        );

                        if (needsScroll) {
                          return SingleChildScrollView(child: content);
                        }
                        return content;
                      },
                    ),
                  ),

                  // 하단 버튼
                  SafeArea(
                    top: false,
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
                      decoration: BoxDecoration(
                        color: isDarkMode ? const Color(0xFF090D16) : WHITE,
                        border: Border(
                          top: BorderSide(
                            color: isDarkMode
                                ? Colors.white10
                                : GRAYSCALE_LABEL_100,
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          // 이전 버튼 (3아웃 서바이벌 모드에서는 숨김)
                          if (!quizProvider.isThreeOutMode &&
                              quizProvider.currentQuestionsIndex > 0)
                            Expanded(
                              child: GestureDetector(
                                onTap: () {
                                  quizProvider.previousQuestion();
                                  if (widget.category == '응원가(가사)') {
                                    setState(() => _isQuestionVisible = true);
                                  }
                                },
                                child: Container(
                                  alignment: Alignment.center,
                                  width: double.infinity,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: isDarkMode
                                        ? const Color(0xFF151E32)
                                        : WHITE,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: isDarkMode
                                          ? Colors.white12
                                          : GRAYSCALE_LABEL_300,
                                    ),
                                  ),
                                  child: Text(
                                    '이전',
                                    style: TextStyle(
                                      fontFamily: 'Pretendard',
                                      fontWeight: FontWeight.bold,
                                      color: isDarkMode
                                          ? Colors.white
                                          : Colors.black,
                                    ),
                                  ),
                                ),
                              ),
                            ),

                          if (!quizProvider.isThreeOutMode &&
                              quizProvider.currentQuestionsIndex > 0)
                            const SizedBox(width: 10),

                          // 다음 또는 완료 버튼
                          Expanded(
                            flex:
                                (!quizProvider.isThreeOutMode &&
                                    quizProvider.currentQuestionsIndex > 0)
                                ? 1
                                : 2,
                            child: GestureDetector(
                              onTap: quizProvider.showExplanation
                                  ? () => _handleNextOrFinish(
                                      context,
                                      quizProvider,
                                    )
                                  : null,
                              child: Container(
                                alignment: Alignment.center,
                                width: double.infinity,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: quizProvider.showExplanation
                                      ? selectedTeamColor
                                      : (isDarkMode
                                            ? Colors.white10
                                            : GRAYSCALE_LABEL_200),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Text(
                                  (quizProvider.isGameOver ||
                                          (!quizProvider.isThreeOutMode &&
                                              quizProvider
                                                      .currentQuestionsIndex ==
                                                  quizProvider.totalQuestions -
                                                      1))
                                      ? (quizProvider.isWrongReviewMode
                                            ? '복습 완료'
                                            : quizProvider.isGameOver
                                            ? '경기 종료 · 기록지 보기'
                                            : '완료')
                                      : '다음 타석',
                                  style: TextStyle(
                                    color: quizProvider.showExplanation
                                        ? WHITE
                                        : (isDarkMode
                                              ? Colors.white38
                                              : GRAYSCALE_LABEL_500),
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    fontFamily: 'Pretendard',
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (_activeBroadcastPhase != null)
              Positioned.fill(
                child: _buildPitcherEntranceOverlay(
                  _activeBroadcastPhase!,
                  quizProvider.formattedBattingAverage,
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildPitcherEntranceOverlay(int phase, String battingAverageText) {
    return _PitcherEntranceOverlay(
      key: ValueKey('pitcher_overlay_$phase'),
      phase: phase,
      battingAverageText: battingAverageText,
      onDismiss: () {
        if (phase != 99 && mounted) {
          setState(() => _activeBroadcastPhase = null);
        }
      },
    );
  }

  Widget _buildPlayBallOverlay(Color teamColor) {
    final teamGradEnd =
        Color.lerp(teamColor, const Color(0xFF070B14), 0.72) ??
        const Color(0xFF070B14);

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -0.15),
            radius: 0.95,
            colors: [
              teamColor.withValues(alpha: 0.9),
              teamGradEnd,
              const Color(0xFF070B14),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.22),
                  ),
                ),
                child: const Text(
                  '1회초 · 3아웃 서바이벌',
                  style: TextStyle(
                    color: Color(0xFFE2E8F0),
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.75, end: 1.0),
                duration: const Duration(milliseconds: 550),
                curve: Curves.elasticOut,
                builder: (context, scale, child) {
                  return Transform.scale(scale: scale, child: child);
                },
                child: Container(
                  width: 82,
                  height: 82,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.08),
                    border: Border.all(
                      color: const Color(0xFFF5C451).withValues(alpha: 0.55),
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFF5C451).withValues(alpha: 0.3),
                        blurRadius: 28,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.sports_baseball_rounded,
                    color: Color(0xFFFFD875),
                    size: 40,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Container(
                width: 140,
                height: 3,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  gradient: const LinearGradient(
                    colors: [
                      Colors.transparent,
                      Color(0xFFF5C451),
                      Color(0xFFFF5B37),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'PLAY BALL!',
                style: TextStyle(
                  fontSize: 44,
                  fontWeight: FontWeight.w900,
                  fontStyle: FontStyle.italic,
                  fontFamily: 'Pretendard',
                  color: Color(0xFFFFD875),
                  letterSpacing: 1.5,
                  shadows: [
                    Shadow(
                      color: Colors.black54,
                      blurRadius: 18,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Container(
                width: 140,
                height: 3,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  gradient: const LinearGradient(
                    colors: [
                      Colors.transparent,
                      Color(0xFFF5C451),
                      Color(0xFFFF5B37),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildThreeOutBriefingScreen(Color teamColor, bool isDarkMode) {
    final teamGradEnd =
        Color.lerp(teamColor, const Color(0xFF242C5E), 0.45) ?? teamColor;

    return Scaffold(
      backgroundColor: isDarkMode ? const Color(0xFF0F172A) : BACKGROUND_COLOR,
      appBar: AppBar(
        backgroundColor: isDarkMode
            ? const Color(0xFF0F172A)
            : BACKGROUND_COLOR,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 19,
            color: isDarkMode ? WHITE : BUTTON,
          ),
        ),
        title: Text(
          widget.category,
          style: TextStyle(
            fontFamily: 'Pretendard',
            fontWeight: FontWeight.w800,
            fontSize: 17,
            color: isDarkMode ? WHITE : BUTTON,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [teamColor, teamGradEnd],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: teamColor.withValues(alpha: 0.25),
                            blurRadius: 18,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: const Text(
                                  '⚾ 3아웃 서바이벌',
                                  style: TextStyle(
                                    color: WHITE,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.24),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Text(
                                  '경기 전 규칙 안내',
                                  style: TextStyle(
                                    color: Color(0xFFFFD875),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            '타석 입장 전 규칙 브리핑',
                            style: TextStyle(
                              color: WHITE,
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              fontFamily: 'Pretendard',
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '‘경기 시작하기’를 누르면 1회초 15초 타이머가 시작됩니다.',
                            style: TextStyle(
                              color: WHITE.withValues(alpha: 0.84),
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildBriefingRuleCard(
                      emoji: '⚾',
                      title: '3아웃 종료 · 9이닝 완봉승',
                      desc:
                          '오답·시간 초과 시 1 OUT! 3아웃이면 종료되며, 노아웃으로 27문제를 돌파하면 9이닝 완봉승이 됩니다.',
                      isDarkMode: isDarkMode,
                    ),
                    const SizedBox(height: 9),
                    _buildBriefingRuleCard(
                      emoji: '🔥',
                      title: '이닝마다 강해지는 마운드',
                      desc:
                          '4회 필승조(12초), 7회 마무리 BOSS(9초)가 등판합니다! 연속 안타·어려움 정답으로 장타와 홈런을 노리세요.',
                      isDarkMode: isDarkMode,
                    ),
                    const SizedBox(height: 9),
                    _buildBriefingRuleCard(
                      emoji: '🃏',
                      title: '찬스 카드 3종 (경기당 1회)',
                      desc:
                          '비디오 판독(50:50), 대타 기용(패스), 작전 타임(+5초)을 활용하세요. 5연속 안타 시 1장이 재충전됩니다.',
                      isDarkMode: isDarkMode,
                    ),
                    const SizedBox(height: 10),
                    GestureDetector(
                      onTap: () => setState(
                        () => _dontShowBriefingAgain = !_dontShowBriefingAgain,
                      ),
                      child: Row(
                        children: [
                          Checkbox(
                            value: _dontShowBriefingAgain,
                            activeColor: teamColor,
                            onChanged: (val) => setState(
                              () => _dontShowBriefingAgain = val ?? false,
                            ),
                          ),
                          Text(
                            '다음부터 이 안내 보지 않기',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: isDarkMode
                                  ? Colors.white70
                                  : GRAYSCALE_LABEL_600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _triggerPlayBallAndStart,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: teamColor,
                    foregroundColor: WHITE,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  child: const Text(
                    '경기 시작하기 · PLAY BALL ⚾',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      fontFamily: 'Pretendard',
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBriefingRuleCard({
    required String emoji,
    required String title,
    required String desc,
    required bool isDarkMode,
  }) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF151E32) : WHITE,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDarkMode ? Colors.white10 : GRAYSCALE_LABEL_100,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: isDarkMode ? Colors.white10 : BACKGROUND_COLOR,
              borderRadius: BorderRadius.circular(11),
            ),
            alignment: Alignment.center,
            child: Text(emoji, style: const TextStyle(fontSize: 17)),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    fontFamily: 'Pretendard',
                    color: isDarkMode ? WHITE : BUTTON,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  desc,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.4,
                    color: isDarkMode ? Colors.white60 : GRAYSCALE_LABEL_600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // 옵션 버튼 빌더
  Widget _buildOptionButton(
    BuildContext context,
    QuizProvider quizProvider,
    int index,
    String option,
  ) {
    final isDarkMode =
        MediaQuery.of(context).platformBrightness == Brightness.dark;
    final isSelected = quizProvider.currentAnswer == index;
    final isCorrect = quizProvider.currentQuestion!.correctIndex == index;
    final showResult = quizProvider.showExplanation;
    final isEliminated = quizProvider.eliminatedOptions.contains(index);

    Color backgroundColor = isDarkMode ? const Color(0xFF1E293B) : WHITE;
    Color borderColor = isDarkMode ? Colors.white12 : GRAYSCALE_LABEL_300;
    Color textColor = isDarkMode ? WHITE : GRAYSCALE_LABEL_900;

    if (showResult) {
      if (isCorrect) {
        backgroundColor = GREEN_SUCCESS_SURFACE_5;
        borderColor = GREEN_SUCCESS_BORDER_10;
        textColor = GREEN_SUCCESS_TEXT_50;
      } else if (isSelected && !isCorrect) {
        backgroundColor = RED_DANGER_SURFACE_5;
        borderColor = RED_DANGER_BORDER_10;
        textColor = RED_DANGER_TEXT_50;
      }
    } else if (isEliminated) {
      backgroundColor = isDarkMode
          ? Colors.white.withOpacity(0.03)
          : GRAYSCALE_LABEL_100;
      borderColor = isDarkMode ? Colors.white10 : GRAYSCALE_LABEL_200;
      textColor = GRAYSCALE_LABEL_400;
    } else if (isSelected) {
      backgroundColor = BLUE_SECONDARY_200;
      borderColor = BLUE_SECONDARY_600;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 7.0),
      child: Opacity(
        opacity: isEliminated && !showResult ? 0.45 : 1.0,
        child: GestureDetector(
          onTap: (showResult || isEliminated)
              ? null
              : () {
                  quizProvider.selectAnswer(index);
                  if (quizProvider.isCurrentAnswerCorrect == true) {
                    if (quizProvider.lastHitType == HitType.homeRun ||
                        quizProvider.lastHitType == HitType.triple) {
                      HapticFeedback.mediumImpact();
                    } else {
                      HapticFeedback.lightImpact();
                    }
                  } else {
                    HapticFeedback.heavyImpact();
                  }
                },
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: backgroundColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: borderColor, width: 1.5),
            ),
            child: Row(
              children: [
                // 문제 번호
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: showResult && isCorrect
                        ? GREEN_SUCCESS_TEXT_50
                        : showResult && isSelected
                        ? RED_DANGER_TEXT_50
                        : isSelected
                        ? BLUE_SECONDARY_600
                        : (isDarkMode
                              ? GRAYSCALE_LABEL_500
                              : GRAYSCALE_LABEL_300),
                  ),
                  child: Center(
                    child: Text(
                      String.fromCharCode(65 + index),
                      style: TextStyle(
                        fontSize: 12.5,
                        color: isDarkMode ? BLACK : WHITE,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Pretendard',
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),

                // 옵션 텍스트
                Expanded(
                  child: Text(
                    option,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: isSelected
                          ? FontWeight.bold
                          : FontWeight.w500,
                      color: textColor,
                    ),
                  ),
                ),

                // 정답/오답 아이콘
                if (showResult && (isCorrect || isSelected))
                  Icon(
                    isCorrect ? Icons.check_circle : Icons.cancel,
                    size: 19,
                    color: isCorrect
                        ? GREEN_SUCCESS_TEXT_50
                        : RED_DANGER_TEXT_50,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showQuizReportSheet(
    BuildContext context,
    String quizId,
    String category,
  ) async {
    const types = ['문구·오타', '정답 오류', '해설 보완', '새 문제 제안'];
    String selectedType = types.first;
    final ctrl = TextEditingController();
    bool sending = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                14,
                20,
                MediaQuery.of(sheetCtx).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFD1D5DB),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    '오류 제보 · 새 문제 제안',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: types.map((t) {
                      final active = selectedType == t;
                      return ChoiceChip(
                        label: Text(
                          t,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: active
                                ? Colors.white
                                : const Color(0xFF475569),
                          ),
                        ),
                        selected: active,
                        selectedColor: const Color(0xFF131D36),
                        onSelected: (_) =>
                            setSheetState(() => selectedType = t),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: ctrl,
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText: '수정할 내용이나 제안할 문제를 적어주세요',
                      hintStyle: const TextStyle(fontSize: 12.5),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: sending
                          ? null
                          : () async {
                              if (ctrl.text.trim().isEmpty) return;
                              setSheetState(() => sending = true);
                              final ok = await QuizRemoteService.instance
                                  .submitReport(
                                    quizId: quizId,
                                    category: category,
                                    type: selectedType,
                                    message: ctrl.text,
                                  );
                              if (sheetCtx.mounted) {
                                Navigator.pop(sheetCtx);
                              }
                              if (context.mounted) {
                                LiquidGlassToast.show(
                                  context,
                                  ok
                                      ? '제보가 접수되었어요! 검토 후 반영됩니다'
                                      : '제보 전송에 실패했어요',
                                );
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF131D36),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        '제보 보내기',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    ctrl.dispose();
  }

  Future<void> _finishQuiz(BuildContext _, QuizProvider quizProvider) async {
    if (_isFinishing) return;
    _isFinishing = true;
    final stateContext = this.context;
    final userNickName = stateContext.read<UserProvider>().nickname;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final preQuizScore = uid != null
        ? stateContext.read<QuizRankingProvider>().getOverallScore(uid)
        : null;
    final result = await quizProvider.completeQuiz(userNickName);
    if (mounted) {
      if (quizProvider.isPracticeMode) {
        await showDialog<void>(
          context: stateContext,
          barrierDismissible: false,
          builder: (dialogCtx) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: const Text(
              '🧢 연습 타석 완료!',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
            ),
            content: Text(
              '${result.totalQuestions}문제 중 ${result.correctAnswers}문제를 맞혔습니다.\n'
              '연습 타석은 공식 포인트·팀 점수에 반영되지 않습니다.\n\n'
              '이제 공식 10문제에 도전해 볼까요?',
              style: const TextStyle(fontSize: 13.5, height: 1.5),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(dialogCtx);
                  Navigator.pop(stateContext, true);
                },
                child: const Text('로비로 돌아가기'),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(dialogCtx);
                  Navigator.pushReplacement(
                    stateContext,
                    MaterialPageRoute(
                      settings: const RouteSettings(name: '퀴즈_플레이'),
                      builder: (context) => QuizPlayPage(
                        category: widget.category,
                        mode: QuizMode.normal,
                        difficulty: widget.difficulty,
                      ),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: BUTTON,
                  foregroundColor: WHITE,
                ),
                child: const Text('공식 10문제 도전'),
              ),
            ],
          ),
        );
        return;
      }
      Navigator.pushReplacement(
        stateContext,
        MaterialPageRoute(
          settings: const RouteSettings(name: '퀴즈_결과'),
          builder: (context) => QuizResultPage(
            result: result,
            wrongReviewItems: quizProvider.wrongReviewItems,
            preQuizScore: preQuizScore,
          ),
        ),
      );
    }
  }

  // 다음 또는 완료 처리
  void _handleNextOrFinish(
    BuildContext context,
    QuizProvider quizProvider,
  ) async {
    final isFinished =
        quizProvider.isGameOver ||
        (!quizProvider.isThreeOutMode &&
            quizProvider.currentQuestionsIndex ==
                quizProvider.totalQuestions - 1);
    if (isFinished) {
      if (quizProvider.isWrongReviewMode) {
        await _audioPlayer.stop();
        if (context.mounted) Navigator.pop(context);
        return;
      }
      await _finishQuiz(context, quizProvider);
    } else {
      // 다음 문제
      quizProvider.nextQuestion();

      // 가사 퀴즈인 경우 다음 문제 시작 시 다시 숨김
      if (widget.category == '응원가(가사)') {
        setState(() => _isQuestionVisible = false);
      }

      // 다음 문제에 오디오가 있으면 자동 재생
      if (quizProvider.currentQuestion?.audioPath != null) {
        _playAudio(quizProvider.currentQuestion!.audioPath!);
      }
    }
  }

  Widget _buildBaseballHud(QuizProvider quizProvider, bool isDarkMode) {
    final cardBg = isDarkMode ? const Color(0xFF151E32) : WHITE;
    final borderCol = isDarkMode ? Colors.white12 : GRAYSCALE_LABEL_200;
    final bases = quizProvider.bases;

    String hitBadgeText = '타석 대기 중';
    Color hitBadgeColor = isDarkMode ? Colors.white60 : GRAYSCALE_LABEL_600;
    if (quizProvider.showExplanation) {
      switch (quizProvider.lastHitType) {
        case HitType.homeRun:
          hitBadgeText = '🚀 홈런! (+${quizProvider.lastRunsScored}득점)';
          hitBadgeColor = const Color(0xFF34D399);
          break;
        case HitType.double:
          hitBadgeText = quizProvider.lastRunsScored > 0
              ? '💥 2루타! (+${quizProvider.lastRunsScored}득점)'
              : '💥 2루타! 장타 진루';
          hitBadgeColor = const Color(0xFFF5C451);
          break;
        case HitType.triple:
          hitBadgeText = quizProvider.lastRunsScored > 0
              ? '⚡ 3루타! (+${quizProvider.lastRunsScored}득점)'
              : '⚡ 3루타! 3루 진루';
          hitBadgeColor = const Color(0xFFF5C451);
          break;
        case HitType.single:
          hitBadgeText = quizProvider.lastRunsScored > 0
              ? '⚾ 1루타! (+${quizProvider.lastRunsScored}득점)'
              : '⚾ 1루타! 진루';
          hitBadgeColor = const Color(0xFF38BDF8);
          break;
        case HitType.out:
          hitBadgeText = quizProvider.isTimedOut ? '⏱ 시간 초과 아웃!' : '❌ 아웃!';
          hitBadgeColor = RED_DANGER_TEXT_50;
          break;
        case HitType.none:
          break;
      }
      if (quizProvider.lastWasClutch) {
        hitBadgeText = '$hitBadgeText · 2X';
      }
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 2),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: borderCol),
            ),
            child: Row(
              children: [
                // 미니 다이아몬드 (1루, 2루, 3루)
                SizedBox(
                  width: 44,
                  height: 38,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned(
                        top: 2,
                        child: _buildBasePad(bases[1], isDarkMode),
                      ),
                      Positioned(
                        right: 4,
                        top: 13,
                        child: _buildBasePad(bases[0], isDarkMode),
                      ),
                      Positioned(
                        left: 4,
                        top: 13,
                        child: _buildBasePad(bases[2], isDarkMode),
                      ),
                      Positioned(
                        bottom: 2,
                        child: Container(
                          width: 7,
                          height: 7,
                          decoration: const BoxDecoration(
                            color: Color(0xFFF5C451),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                // 타격/콤보 상태
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        hitBadgeText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          fontFamily: 'Pretendard',
                          color: hitBadgeColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${quizProvider.runs}득점 · ${quizProvider.currentCombo}연속 안타',
                        style: TextStyle(
                          fontSize: 11,
                          color: isDarkMode
                              ? Colors.white60
                              : GRAYSCALE_LABEL_600,
                        ),
                      ),
                    ],
                  ),
                ),
                // 3아웃 LED + 타이머
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'OUT ',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: isDarkMode
                                ? Colors.white60
                                : GRAYSCALE_LABEL_600,
                          ),
                        ),
                        ...List.generate(3, (i) {
                          final active = i < quizProvider.outs;
                          return Container(
                            width: 10,
                            height: 10,
                            margin: const EdgeInsets.only(left: 4),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: active
                                  ? const Color(0xFFFF5B37)
                                  : (isDarkMode
                                        ? Colors.white12
                                        : GRAYSCALE_LABEL_300),
                            ),
                          );
                        }),
                      ],
                    ),
                    if (quizProvider.isThreeOutMode) ...[
                      const SizedBox(height: 4),
                      Text(
                        '⏱ ${quizProvider.remainingSeconds}s',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: quizProvider.remainingSeconds <= 5
                              ? RED_DANGER_TEXT_50
                              : const Color(0xFFF5C451),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          if (quizProvider.lastRechargedChanceName != null) ...[
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFFF5B37).withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: const Color(0xFFFF5B37).withValues(alpha: 0.55),
                ),
              ),
              child: Text(
                '🔥 5연속 안타! [${quizProvider.lastRechargedChanceName}] 찬스 충전!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: isDarkMode
                      ? const Color(0xFFFFD875)
                      : const Color(0xFFBE123C),
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  fontFamily: 'Pretendard',
                ),
              ),
            ),
          ],
          if (quizProvider.isClutchTime) ...[
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFF5C451), Color(0xFFFF5B37)],
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '🔥 9회말 2사 만루 · CLUTCH TIME',
                    style: TextStyle(
                      color: Color(0xFF090D16),
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      fontFamily: 'Pretendard',
                    ),
                  ),
                  Text(
                    '2X SCORE',
                    style: TextStyle(
                      color: Color(0xFF090D16),
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBasePad(bool occupied, bool isDarkMode) {
    return Transform.rotate(
      angle: 0.785398,
      child: Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(
          color: occupied
              ? const Color(0xFFF5C451)
              : (isDarkMode ? Colors.white12 : GRAYSCALE_LABEL_200),
          border: Border.all(
            color: occupied
                ? const Color(0xFFF5C451)
                : (isDarkMode ? Colors.white24 : GRAYSCALE_LABEL_400),
            width: 1,
          ),
        ),
      ),
    );
  }

  Widget _buildChanceCardsRow(QuizProvider quizProvider, bool isDarkMode) {
    final canUse = !quizProvider.showExplanation;
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 2),
      child: Row(
        children: [
          Expanded(
            child: _buildChanceCardButton(
              icon:
                  quizProvider.usedVideoReview &&
                      !quizProvider.usedAdVideoRefill
                  ? '🎬'
                  : '📺',
              label:
                  quizProvider.usedVideoReview &&
                      !quizProvider.usedAdVideoRefill
                  ? '찬스 리필'
                  : '비디오 판독',
              subLabel:
                  quizProvider.usedVideoReview &&
                      !quizProvider.usedAdVideoRefill
                  ? '광고 1편'
                  : '50:50',
              enabled:
                  canUse &&
                  (!quizProvider.usedVideoReview ||
                      !quizProvider.usedAdVideoRefill),
              isDarkMode: isDarkMode,
              onTap: () async {
                if (!quizProvider.usedVideoReview) {
                  quizProvider.useVideoReview();
                  return;
                }
                quizProvider.pauseTimerForAd();
                final rewarded = await RewardedAdService.instance
                    .showRewardedAd();
                if (!mounted) return;
                if (rewarded) {
                  quizProvider.refillVideoReviewByAd();
                  LiquidGlassToast.show(
                    context,
                    '🎬 비디오 판독 찬스 1회가 충전되었습니다!',
                    duration: Duration(seconds: 2),
                  );
                } else {
                  LiquidGlassToast.show(
                    context,
                    '광고를 불러오지 못했습니다. 잠시 후 다시 시도해주세요.',
                    duration: Duration(seconds: 2),
                  );
                }
                quizProvider.resumeTimerAfterAd();
              },
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _buildChanceCardButton(
              icon: '🔄',
              label: '대타 기용',
              subLabel: '패스',
              enabled: canUse && !quizProvider.usedPinchHitter,
              isDarkMode: isDarkMode,
              onTap: () async {
                await _audioPlayer.stop();
                if (!mounted) return;
                setState(() {
                  _isPlaying = false;
                  _position = Duration.zero;
                });
                final replaced = await quizProvider.usePinchHitter();
                if (!replaced || !mounted) return;
                if (widget.category == '응원가(가사)') {
                  setState(() => _isQuestionVisible = false);
                }
                final nextAudio = quizProvider.currentQuestion?.audioPath;
                if (nextAudio != null) {
                  await _playAudio(nextAudio);
                }
              },
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _buildChanceCardButton(
              icon: '⏱',
              label: '작전 타임',
              subLabel: '+5초',
              enabled:
                  canUse &&
                  quizProvider.isThreeOutMode &&
                  !quizProvider.usedTimeout,
              isDarkMode: isDarkMode,
              onTap: () => quizProvider.useTimeout(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChanceCardButton({
    required String icon,
    required String label,
    required String subLabel,
    required bool enabled,
    required bool isDarkMode,
    required VoidCallback onTap,
  }) {
    return Opacity(
      opacity: enabled ? 1.0 : 0.38,
      child: GestureDetector(
        onTap: enabled ? onTap : null,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
          decoration: BoxDecoration(
            color: isDarkMode ? const Color(0xFF151E32) : GRAYSCALE_LABEL_50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: enabled
                  ? const Color(0xFFF5C451).withOpacity(0.55)
                  : (isDarkMode ? Colors.white12 : GRAYSCALE_LABEL_200),
            ),
          ),
          child: Column(
            children: [
              Text(
                '$icon $label',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: isDarkMode ? WHITE : GRAYSCALE_LABEL_900,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subLabel,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFFF5C451),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // 난이도 색상
  Color _getDifficultyColor(String difficulty) {
    switch (difficulty) {
      case 'easy':
        return Colors.green;
      case 'medium':
        return ORANGE_PRIMARY_500;
      case 'hard':
        return RED_DANGER_TEXT_50;
      default:
        return GRAYSCALE_LABEL_500;
    }
  }

  // 난이도 텍스트
  String _getDifficultyText(String difficulty) {
    switch (difficulty) {
      case 'easy':
        return '쉬움';
      case 'medium':
        return '중간';
      case 'hard':
        return '어려움';
      default:
        return difficulty;
    }
  }

  // 오디오 플레이어 UI
  Widget _buildAudioPlayer(String audioPath) {
    final isDarkMode =
        MediaQuery.of(context).platformBrightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1E293B) : WHITE,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDarkMode ? Colors.white10 : GRAYSCALE_LABEL_300,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // 제목
          Row(
            children: [
              Icon(
                Icons.music_note,
                color: context.watch<TeamProvider>().selectedTeam?.color,
                size: 20,
              ),
              SizedBox(width: 8),
              Text(
                '응원가 힌트',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Pretendard',
                  color: isDarkMode ? Colors.white : Colors.black,
                ),
              ),
            ],
          ),
          SizedBox(height: 12),

          // 재생 컨트롤
          Row(
            children: [
              // 재생/일시정지 버튼
              GestureDetector(
                onTap: () async {
                  if (_isPlaying) {
                    await _audioPlayer.pause();
                  } else {
                    final source = await QuizRemoteService.instance
                        .resolvePlayableSource(audioPath);
                    await _audioPlayer.play(source);
                  }
                },
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: context.watch<TeamProvider>().selectedTeam?.color,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _isPlaying ? Icons.pause : Icons.play_arrow,
                    color: WHITE,
                    size: 28,
                  ),
                ),
              ),
              SizedBox(width: 12),

              // 진행바와 시간
              Expanded(
                child: Column(
                  children: [
                    // 진행바
                    SliderTheme(
                      data: SliderThemeData(
                        trackHeight: 4,
                        thumbShape: RoundSliderThumbShape(
                          enabledThumbRadius: 6,
                        ),
                        overlayShape: RoundSliderOverlayShape(
                          overlayRadius: 12,
                        ),
                      ),
                      child: Slider(
                        value: _position.inMilliseconds.toDouble().clamp(
                          0.0,
                          _duration.inMilliseconds.toDouble(),
                        ),
                        max: _duration.inMilliseconds.toDouble() > 0
                            ? _duration.inMilliseconds.toDouble()
                            : 1.0,
                        activeColor: context
                            .watch<TeamProvider>()
                            .selectedTeam
                            ?.color,
                        inactiveColor: GRAYSCALE_LABEL_200,
                        onChanged: (value) async {
                          await _audioPlayer.seek(
                            Duration(milliseconds: value.toInt()),
                          );
                        },
                      ),
                    ),

                    // 시간 표시
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _formatDuration(_position),
                            style: TextStyle(
                              fontSize: 12,
                              color: GRAYSCALE_LABEL_600,
                            ),
                          ),
                          Text(
                            _formatDuration(_duration),
                            style: TextStyle(
                              fontSize: 12,
                              color: GRAYSCALE_LABEL_600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // 시간 포맷팅 (0:05 형식)
  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds.remainder(60);
    return '$minutes:${twoDigits(seconds)}';
  }
}

class _PitcherEntranceOverlay extends StatefulWidget {
  final int phase;
  final String battingAverageText;
  final VoidCallback onDismiss;

  const _PitcherEntranceOverlay({
    super.key,
    required this.phase,
    required this.battingAverageText,
    required this.onDismiss,
  });

  @override
  State<_PitcherEntranceOverlay> createState() =>
      _PitcherEntranceOverlayState();
}

class _PitcherEntranceOverlayState extends State<_PitcherEntranceOverlay>
    with TickerProviderStateMixin {
  late final AnimationController _mainCtrl;
  late final AnimationController _auraCtrl;

  @override
  void initState() {
    super.initState();
    _mainCtrl = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: widget.phase == 7 ? 2200 : 1450),
    )..forward();
    _auraCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5200),
    )..repeat();
    _playEntranceHaptic();
  }

  /// 필승조(4회) · 마무리(7회) · 완봉승(99) 등판 시 묵직한 햅틱 연출
  void _playEntranceHaptic() {
    if (widget.phase == 7) {
      // 마무리 보스 등판: 3연타 긴장감 진동
      HapticFeedback.heavyImpact();
      Future.delayed(const Duration(milliseconds: 180), () {
        if (mounted) HapticFeedback.heavyImpact();
      });
      Future.delayed(const Duration(milliseconds: 360), () {
        if (mounted) HapticFeedback.heavyImpact();
      });
    } else if (widget.phase == 4) {
      // 필승조 등판: 2연타 진동
      HapticFeedback.mediumImpact();
      Future.delayed(const Duration(milliseconds: 140), () {
        if (mounted) HapticFeedback.heavyImpact();
      });
    } else if (widget.phase == 99) {
      HapticFeedback.heavyImpact();
    }
  }

  @override
  void dispose() {
    _mainCtrl.dispose();
    _auraCtrl.dispose();
    super.dispose();
  }

  double _seg(
    double t,
    double start,
    double end, [
    Curve curve = Curves.easeOutCubic,
  ]) {
    if (end <= start) return t >= end ? 1.0 : 0.0;
    final raw = ((t - start) / (end - start)).clamp(0.0, 1.0);
    return curve.transform(raw);
  }

  int _parseAvgThousandths(String avgText) {
    final digits = avgText.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return 931;
    final parsed = int.tryParse(digits) ?? 931;
    return parsed.clamp(0, 1000);
  }

  Offset _cameraShake(double t, double start, double end, double intensity) {
    if (t < start || t > end) return Offset.zero;
    final p = (t - start) / (end - start);
    final decay = 1.0 - p;
    final wave = ((p * 12) % 2 - 1).abs() * 2 - 1;
    final waveY = (((p * 12 + 0.5) % 2) - 1).abs() * 2 - 1;
    return Offset(wave * intensity * decay, waveY * (intensity * 0.7) * decay);
  }

  @override
  Widget build(BuildContext context) {
    final bool isCompleteGame = widget.phase == 99;
    final bool isCloser = widget.phase == 7;

    final Color accent = isCompleteGame
        ? const Color(0xFFFBBF24)
        : isCloser
        ? const Color(0xFFFB7185)
        : const Color(0xFF38BDF8);
    final Color secondaryAccent = isCompleteGame
        ? const Color(0xFFF59E0B)
        : isCloser
        ? const Color(0xFFE11D48)
        : const Color(0xFF818CF8);

    return GestureDetector(
      onTap: widget.onDismiss,
      child: Material(
        color: Colors.transparent,
        child: AnimatedBuilder(
          animation: Listenable.merge([_mainCtrl, _auraCtrl]),
          builder: (context, _) {
            final t = _mainCtrl.value;
            final bgOpacity = _seg(t, 0.0, 0.18, Curves.easeOut);
            final shake = isCloser
                ? _cameraShake(t, 0.68, 0.90, 6.5)
                : _cameraShake(t, 0.12, 0.34, 3.5);

            return Transform.translate(
              offset: shake,
              child: Container(
                width: double.infinity,
                height: double.infinity,
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0, -0.12),
                    radius: 1.08,
                    colors: [
                      Color.lerp(
                        isCloser
                            ? const Color(0xFF140308)
                            : const Color(0xFF090E1A),
                        accent,
                        isCloser ? 0.30 : 0.24,
                      )!.withValues(alpha: 0.96 * bgOpacity),
                      (isCloser
                              ? const Color(0xFF040103)
                              : const Color(0xFF060A12))
                          .withValues(alpha: 0.98 * bgOpacity),
                    ],
                  ),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    ..._buildSearchlights(t, accent, secondaryAccent),
                    _buildWatermark(
                      t,
                      isCompleteGame
                          ? 'LEGEND'
                          : isCloser
                          ? 'BOSS'
                          : 'SETUP',
                    ),
                    ..._buildRisingSparks(accent),
                    if (isCloser)
                      _buildBossWalkoutPhase(t, accent, secondaryAccent)
                    else
                      _buildBroadcastPhase(
                        t,
                        isCompleteGame: isCompleteGame,
                        accent: accent,
                        secondaryAccent: secondaryAccent,
                      ),
                    if (isCloser) _buildBossStrobe(t),
                    _buildLetterbox(
                      t: t,
                      isTop: true,
                      accent: accent,
                      leftLabel: 'ILU BASEBALL BROADCAST',
                      rightLabel: 'ON THE MOUND',
                    ),
                    _buildLetterbox(
                      t: t,
                      isTop: false,
                      accent: accent,
                      leftLabel: '3 OUT SURVIVAL · 9 INNINGS',
                      rightLabel: isCompleteGame
                          ? 'SHUTOUT'
                          : isCloser
                          ? 'BOSS PHASE'
                          : 'PHASE 02 · SETUP',
                    ),
                    if (isCloser) _buildHazardTapes(t),
                    Positioned(
                      bottom: isCloser ? 60 : 42,
                      child: Opacity(
                        opacity: _seg(t, 0.55, 0.85) * 0.55,
                        child: const Text(
                          '화면을 탭하면 바로 경기로 돌아갑니다',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  List<Widget> _buildSearchlights(
    double t,
    Color accent,
    Color secondaryAccent,
  ) {
    final beamT = _seg(t, 0.04, 0.48);
    return [
      Positioned(
        top: -120,
        left: -60,
        child: IgnorePointer(
          child: Transform.rotate(
            angle: -0.45 + (1 - beamT) * 0.22,
            child: Container(
              width: 210,
              height: 640,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    accent.withValues(alpha: 0.30 * beamT),
                    accent.withValues(alpha: 0.04 * beamT),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      Positioned(
        top: -120,
        right: -60,
        child: IgnorePointer(
          child: Transform.rotate(
            angle: 0.45 - (1 - beamT) * 0.22,
            child: Container(
              width: 210,
              height: 640,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    secondaryAccent.withValues(alpha: 0.28 * beamT),
                    secondaryAccent.withValues(alpha: 0.04 * beamT),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ];
  }

  Widget _buildWatermark(double t, String label) {
    final slamT = _seg(t, 0.08, 0.36);
    final scale = 2.1 - 1.1 * slamT;
    return Positioned(
      top: 130,
      child: IgnorePointer(
        child: Opacity(
          opacity: slamT * 0.07,
          child: Transform.scale(
            scale: scale,
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 88,
                fontWeight: FontWeight.w900,
                fontStyle: FontStyle.italic,
                letterSpacing: -3,
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildRisingSparks(Color accent) {
    final loop = _auraCtrl.value;
    return List.generate(12, (i) {
      final phase = (loop * 2.2 + i * 0.13) % 1.0;
      final leftFactor = ((i * 37 + 13) % 90) / 100.0 + 0.05;
      final yOffset = 340 - phase * 680;
      final opacity = phase < 0.2 ? phase / 0.2 : (1.0 - phase);
      return Positioned(
        left: MediaQuery.of(context).size.width * leftFactor,
        child: IgnorePointer(
          child: Transform.translate(
            offset: Offset(0, yOffset),
            child: Opacity(
              opacity: (opacity * 0.85).clamp(0.0, 1.0),
              child: Container(
                width: 3.5,
                height: 14,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(99),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.white, accent, Colors.transparent],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    });
  }

  Widget _buildLetterbox({
    required double t,
    required bool isTop,
    required Color accent,
    required String leftLabel,
    required String rightLabel,
  }) {
    final slideT = _seg(t, 0.0, 0.25);
    final dy = isTop ? -36 * (1 - slideT) : 36 * (1 - slideT);
    return Positioned(
      top: isTop ? 0 : null,
      bottom: isTop ? null : 0,
      left: 0,
      right: 0,
      child: Transform.translate(
        offset: Offset(0, dy),
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          decoration: BoxDecoration(
            color: const Color(0xFF020408),
            border: Border(
              bottom: isTop
                  ? BorderSide(color: Colors.white.withValues(alpha: 0.08))
                  : BorderSide.none,
              top: !isTop
                  ? BorderSide(color: Colors.white.withValues(alpha: 0.08))
                  : BorderSide.none,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                leftLabel,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.45),
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.4,
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isTop)
                    Container(
                      width: 6,
                      height: 6,
                      margin: const EdgeInsets.only(right: 5),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: accent,
                        boxShadow: [BoxShadow(color: accent, blurRadius: 8)],
                      ),
                    ),
                  Text(
                    rightLabel,
                    style: TextStyle(
                      color: isTop
                          ? accent
                          : Colors.white.withValues(alpha: 0.45),
                      fontSize: 9.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.2,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBossStrobe(double t) {
    double opacity = 0.0;
    if (t < 0.35) {
      final p = (t / 0.35);
      opacity = (p < 0.45 ? p / 0.45 : (1 - p) / 0.55) * 0.55;
    } else if (t >= 0.68 && t < 0.90) {
      final p = ((t - 0.68) / 0.22);
      opacity = (1 - p) * 0.45;
    }
    if (opacity <= 0.01) return const SizedBox.shrink();
    return Positioned.fill(
      child: IgnorePointer(
        child: Container(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              radius: 0.95,
              colors: [
                Colors.transparent,
                const Color(0xFFE11D48).withValues(alpha: opacity),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHazardTapes(double t) {
    final tapeT = _seg(t, 0.04, 0.22);
    return Stack(
      children: [
        _buildSingleHazardTape(
          top: 36,
          tapeT: tapeT,
          text: '⚠ WARNING · FINAL BOSS CHALLENGE · HIGH THREAT ⚠',
        ),
        _buildSingleHazardTape(
          bottom: 36,
          tapeT: tapeT,
          text: 'SURVIVE 7TH~9TH INNINGS FOR SHUTOUT VICTORY',
        ),
      ],
    );
  }

  Widget _buildSingleHazardTape({
    double? top,
    double? bottom,
    required double tapeT,
    required String text,
  }) {
    return Positioned(
      top: top,
      bottom: bottom,
      left: 0,
      right: 0,
      child: Opacity(
        opacity: tapeT,
        child: SizedBox(
          height: 18,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: CustomPaint(painter: _HazardStripePainter()),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 1,
                ),
                color: const Color(0xB8090205),
                child: Text(
                  text,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.8,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBossWalkoutPhase(double t, Color accent, Color secondaryAccent) {
    final gateT = _seg(t, 0.05, 0.45);
    final headerT = _seg(t, 0.16, 0.38);
    final walkT = _seg(t, 0.10, 0.74, Curves.easeOutCubic);
    final hudT = _seg(t, 0.70, 0.92);
    final speedT = _seg(t, 0.74, 0.98);
    final currentSpeed = (148 + (160 - 148) * speedT).round();

    // 4걸음 리듬 바운스 및 좌우 기울기
    final stepCycle = (walkT * 4.0);
    final stepFrac = stepCycle - stepCycle.floor();
    final stepBounce = walkT < 0.96
        ? (1.0 - (stepFrac * 2 - 1).abs()) * -6.0
        : 0.0;
    final stepTilt = walkT < 0.96
        ? ((stepCycle.floor().isEven ? 1 : -1) *
              (1.0 - (stepFrac * 2 - 1).abs()) *
              0.025)
        : 0.0;
    final walkerScale = 0.34 + 0.70 * walkT;
    final walkerY = 44.0 * (1.0 - walkT) + stepBounce;
    final silhouetteReveal = _seg(walkT, 0.25, 0.90, Curves.easeIn);
    final screenWidth = MediaQuery.of(context).size.width;

    return Stack(
      alignment: Alignment.center,
      children: [
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 58, 22, 68),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // 상단 보스 타이틀
                Transform.translate(
                  offset: Offset(0, (1 - headerT) * 14),
                  child: Opacity(
                    opacity: headerT,
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE11D48),
                            borderRadius: BorderRadius.circular(999),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(
                                  0xFFE11D48,
                                ).withValues(alpha: 0.75),
                                blurRadius: 18,
                              ),
                            ],
                          ),
                          child: const Text(
                            '⚠ INNING 7 · FINAL BOSS CHALLENGE',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.5,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '마무리 투수 등판!',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 34,
                            fontWeight: FontWeight.w900,
                            fontStyle: FontStyle.italic,
                            letterSpacing: -0.8,
                            shadows: [
                              Shadow(
                                color: accent.withValues(alpha: 0.85),
                                blurRadius: 24,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '불펜 게이트 오픈 · 한계 구속 승부가 시작됩니다',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.75),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // 중앙 원형 테두리 없는 보스 투수 워킹 스테이지
                Expanded(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Transform.scale(
                        scale: 0.4 + 0.75 * walkT,
                        child: Opacity(
                          opacity: _seg(walkT, 0.1, 0.9),
                          child: Container(
                            width: 260,
                            height: 260,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  const Color(
                                    0xFFF43F5E,
                                  ).withValues(alpha: 0.62),
                                  const Color(
                                    0xFFE11D48,
                                  ).withValues(alpha: 0.18),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      Transform.translate(
                        offset: Offset(0, walkerY),
                        child: Transform.rotate(
                          angle: stepTilt,
                          child: Transform.scale(
                            scale: walkerScale,
                            child: Opacity(
                              opacity: _seg(t, 0.10, 0.25),
                              child: Image.asset(
                                'assets/images/characters/pitcher_boss.png',
                                width: 255,
                                height: 255,
                                fit: BoxFit.contain,
                                color: Color.lerp(
                                  const Color(0xFF070204),
                                  Colors.transparent,
                                  silhouetteReveal,
                                ),
                                colorBlendMode: BlendMode.srcATop,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // 하단 BOSS THREAT HUD 카드
                Transform.translate(
                  offset: Offset(0, (1 - hudT) * 20),
                  child: Opacity(
                    opacity: hudT,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xEB18060C), Color(0xE02D0A14)],
                        ),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: accent.withValues(alpha: 0.48),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.6),
                            blurRadius: 24,
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'FINAL BOSS VELOCITY',
                                    style: TextStyle(
                                      color: Color(0xFFFDA4AF),
                                      fontSize: 10,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 1.2,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '어려움 60% · 보통 40% 결정구 승부',
                                    style: TextStyle(
                                      color: Colors.white.withValues(
                                        alpha: 0.72,
                                      ),
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.baseline,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  Text(
                                    '$currentSpeed',
                                    style: TextStyle(
                                      color: accent,
                                      fontSize: 28,
                                      fontWeight: FontWeight.w900,
                                      fontStyle: FontStyle.italic,
                                      height: 1.0,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  const Text(
                                    'km/h',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(99),
                            child: Container(
                              height: 8,
                              color: Colors.white.withValues(alpha: 0.1),
                              child: FractionallySizedBox(
                                alignment: Alignment.centerLeft,
                                widthFactor: speedT.clamp(0.05, 1.0),
                                child: Container(
                                  decoration: const BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        Color(0xFFF43F5E),
                                        Color(0xFFFB7185),
                                        Color(0xFFFBBF24),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              _buildHudChip(
                                '💀 THREAT LV. MAX',
                                bg: const Color(0x38E11D48),
                                border: accent.withValues(alpha: 0.45),
                              ),
                              _buildHudChip('7~9회 돌파 시 9이닝 완주'),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        // 좌·우 불펜 철문 (슬라이딩 오픈)
        if (gateT < 0.99) ...[
          Positioned(
            top: 54,
            bottom: 54,
            left: 0,
            width: screenWidth * 0.5,
            child: Transform.translate(
              offset: Offset(-screenWidth * 0.55 * gateT, 0),
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xFF111827),
                      Color(0xFF090D16),
                      Color(0xFF111827),
                    ],
                  ),
                  border: Border(
                    right: BorderSide(color: Color(0xFFE11D48), width: 3),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 54,
            bottom: 54,
            right: 0,
            width: screenWidth * 0.5,
            child: Transform.translate(
              offset: Offset(screenWidth * 0.55 * gateT, 0),
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xFF111827),
                      Color(0xFF090D16),
                      Color(0xFF111827),
                    ],
                  ),
                  border: Border(
                    left: BorderSide(color: Color(0xFFE11D48), width: 3),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildBroadcastPhase(
    double t, {
    required bool isCompleteGame,
    required Color accent,
    required Color secondaryAccent,
  }) {
    final ring1T = _seg(t, 0.10, 0.72);
    final ring2T = _seg(t, 0.22, 0.84);
    final emblemT = _seg(t, 0.08, 0.48, Curves.elasticOut);
    final bandT = _seg(t, 0.18, 0.52);
    final sheenT = _seg(t, 0.46, 0.88, Curves.easeInOut);
    final hudT = _seg(t, 0.36, 0.72);
    final speedT = _seg(t, 0.30, 0.80);

    final String statValue = isCompleteGame
        ? '+${(500 * speedT).round()}'
        : '${(138 + (149 - 138) * speedT).round()}';

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 22),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // 3중 쇼크웨이브 + 회전 아우라 + 마운드 엠블럼
            SizedBox(
              width: 170,
              height: 170,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Transform.scale(
                    scale: 0.55 + ring1T * 2.1,
                    child: Container(
                      width: 144,
                      height: 144,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: accent.withValues(alpha: (1 - ring1T) * 0.7),
                          width: 2.5,
                        ),
                      ),
                    ),
                  ),
                  if (ring2T > 0)
                    Transform.scale(
                      scale: 0.55 + ring2T * 2.4,
                      child: Container(
                        width: 144,
                        height: 144,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: secondaryAccent.withValues(
                              alpha: (1 - ring2T) * 0.5,
                            ),
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                  Transform.scale(
                    scale: emblemT.clamp(0.0, 1.25),
                    child: SizedBox(
                      width: 156,
                      height: 156,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          RotationTransition(
                            turns: _auraCtrl,
                            child: Container(
                              width: 156,
                              height: 156,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: SweepGradient(
                                  colors: [
                                    accent.withValues(alpha: 0.92),
                                    accent.withValues(alpha: 0.05),
                                    secondaryAccent.withValues(alpha: 0.88),
                                    accent.withValues(alpha: 0.05),
                                    accent.withValues(alpha: 0.92),
                                  ],
                                ),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(3),
                                child: Container(
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Color(0xFF080D18),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Container(
                            width: 136,
                            height: 136,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  accent.withValues(alpha: 0.34),
                                  const Color(0xFF0F172A),
                                ],
                              ),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.22),
                                width: 1.8,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: accent.withValues(alpha: 0.45),
                                  blurRadius: 34,
                                  spreadRadius: 2,
                                ),
                              ],
                            ),
                            child: ClipOval(
                              child: isCompleteGame
                                  ? Icon(
                                      Icons.emoji_events_rounded,
                                      color: accent,
                                      size: 66,
                                    )
                                  : Padding(
                                      padding: const EdgeInsets.all(14),
                                      child: Image.asset(
                                        'assets/images/characters/pitcher.png',
                                        fit: BoxFit.contain,
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // 풀와이드 사선 브로드캐스트 배너
            Transform(
              alignment: Alignment.center,
              transform: Matrix4.skewY(-0.035)
                ..translateByDouble(-360.0 * (1 - bandT), 0.0, 0.0, 1.0),
              child: Opacity(
                opacity: bandT,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xEB0F172A),
                        Color(0xF51E293B),
                        Color(0xEB0F172A),
                      ],
                    ),
                    border: Border(
                      top: BorderSide(color: accent, width: 2),
                      bottom: BorderSide(color: secondaryAccent, width: 2),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: accent.withValues(alpha: 0.32),
                        blurRadius: 26,
                      ),
                    ],
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      if (sheenT > 0 && sheenT < 1)
                        Positioned.fill(
                          child: FractionallySizedBox(
                            alignment: Alignment(-1.5 + sheenT * 3.0, 0),
                            widthFactor: 0.35,
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    Colors.transparent,
                                    Colors.white.withValues(alpha: 0.22),
                                    Colors.transparent,
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      Column(
                        children: [
                          Text(
                            isCompleteGame
                                ? '9 INNINGS · PERFECT SHUTOUT'
                                : 'INNING 4 · SETUP MAN',
                            style: TextStyle(
                              color: accent,
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.8,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            isCompleteGame ? '9이닝 완봉승!' : '필승조 등판!',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 32,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.6,
                              shadows: [
                                Shadow(
                                  color: accent.withValues(alpha: 0.55),
                                  blurRadius: 22,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            isCompleteGame
                                ? '단 하나의 오답도 없이 전 이닝을 틀어막았습니다'
                                : '4~6회 중계투수 가동 · 난이도가 올라갑니다',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.78),
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // 하단 디지털 전광판 HUD 카드
            Transform.translate(
              offset: Offset(0, (1 - hudT) * 18),
              child: Opacity(
                opacity: hudT,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.07),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.14),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isCompleteGame
                                    ? 'SHUTOUT BONUS'
                                    : 'FASTBALL VELOCITY',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.58),
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.2,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                isCompleteGame
                                    ? '노아웃 27문제 9이닝 완봉 달성 · 보너스'
                                    : '보통·어려움 혼합 볼배합 가동',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.65),
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                statValue,
                                style: TextStyle(
                                  color: accent,
                                  fontSize: 28,
                                  fontWeight: FontWeight.w900,
                                  fontStyle: FontStyle.italic,
                                  height: 1.0,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                isCompleteGame ? 'PTS' : 'km/h',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.85),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: SizedBox(
                          height: 7,
                          child: Row(
                            children: isCompleteGame
                                ? [
                                    Expanded(
                                      child: Container(
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            colors: [accent, secondaryAccent],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ]
                                : [
                                    Expanded(
                                      flex: 3,
                                      child: Container(color: accent),
                                    ),
                                    Expanded(
                                      flex: 1,
                                      child: Container(color: secondaryAccent),
                                    ),
                                  ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children:
                            (isCompleteGame
                                    ? const ['노아웃 27문제 완봉', 'PERFECT SHUTOUT']
                                    : const ['보통 75% · 어려움 25%', '4~6회 필승조 구간'])
                                .map((chip) => _buildHudChip(chip))
                                .toList(),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHudChip(String label, {Color? bg, Color? border}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg ?? Colors.white.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: border ?? Colors.white.withValues(alpha: 0.15),
        ),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _HazardStripePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()..color = const Color(0xFF090205);
    canvas.drawRect(Offset.zero & size, bgPaint);

    final stripePaint = Paint()..color = const Color(0xFFF43F5E);
    const double step = 20;
    for (double x = -size.height; x < size.width + size.height; x += step) {
      final path = Path()
        ..moveTo(x, size.height)
        ..lineTo(x + 10, size.height)
        ..lineTo(x + 10 + size.height, 0)
        ..lineTo(x + size.height, 0)
        ..close();
      canvas.drawPath(path, stripePaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
