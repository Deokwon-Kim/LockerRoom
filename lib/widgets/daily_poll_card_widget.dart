import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/page/home/daily_vote_talk_page.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:lockerroom/services/daily_routine_service.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DailyPollTopic {
  final String pollId;
  final String question;
  final String optA;
  final String optB;

  const DailyPollTopic({
    required this.pollId,
    required this.question,
    required this.optA,
    required this.optB,
  });

  static const List<({String q, String a, String b})> _topics = [
    (
      q: '직관 갈 때 가장 먼저 챙기는 건?',
      a: '유니폼 & 응원도구',
      b: '티켓 & 보조배터리',
    ),
    (
      q: '야구장 먹거리 최강 조합은?',
      a: '치킨 + 맥주/콜라',
      b: '떡볶이 + 순대/어묵',
    ),
    (
      q: '내가 더 선호하는 직관 좌석은?',
      a: '응원 열기 가득 내야 응원석',
      b: '편하게 관람하는 테이블·외야석',
    ),
    (
      q: '더 짜릿한 승리 순간은?',
      a: '9회말 끝내기 역전승',
      b: '선발 투수 완봉승 압승',
    ),
    (
      q: '올 시즌 가장 기대되는 포인트는?',
      a: '가을야구 포스트시즌 진출',
      b: '신인·유망주 포텐 폭발',
    ),
    (
      q: '직관 전 루틴, 나는 어느 쪽?',
      a: '구장 일찍 가서 굿즈·포토존 투어',
      b: '경기 시작 딱 맞춰 입장하기',
    ),
    (
      q: '유니폼 마킹 고를 때 기준은?',
      a: '팀을 대표하는 간판 스타',
      b: '나만의 숨은 최애·루키',
    ),
    (
      q: '비 오는 날 우천취소 예감될 땐?',
      a: '그래도 혹시 몰라 구장 근처 대기',
      b: '미리 집에서 집관 준비하기',
    ),
    (
      q: '더 좋아하는 경기 스타일은?',
      a: '홈런 펑펑 터지는 화끈한 타격전',
      b: '숨 막히는 1점 차 투수전',
    ),
    (
      q: '직관 기록 남길 때 나는?',
      a: '라인업·스코어 꼼꼼히 다이어리',
      b: '야구네컷·포토북 사진 위주',
    ),
    (
      q: '선호하는 경기 시간대는?',
      a: '노을 지는 주말 낮·오후 경기',
      b: '시원한 평일 저녁 야간 경기',
    ),
    (
      q: '원정 직관 갈 때 가장 설레는 건?',
      a: '타 구장 맛집·시그니처 메뉴 탐방',
      b: '원정석 우리 팬들 떼창 응원',
    ),
    (
      q: '야구 입문 친구에게 추천하고 싶은 건?',
      a: '응원가 따라 부르기 쉬운 응원석',
      b: '경기 흐름 한눈에 보는 중앙석',
    ),
    (
      q: '경기 중 가장 소름 돋는 순간은?',
      a: '만루 찬스 대타 적시타',
      b: '9회 2사 만루 삼진 마무리',
    ),
  ];

  static DailyPollTopic today([DateTime? now]) {
    final dt = now ?? DateTime.now();
    final localMidnight = DateTime(dt.year, dt.month, dt.day);
    final dayIndex = localMidnight.difference(DateTime(2026, 1, 1)).inDays.abs();
    final item = _topics[dayIndex % _topics.length];
    final yyyy = dt.year.toString();
    final mm = dt.month.toString().padLeft(2, '0');
    final dd = dt.day.toString().padLeft(2, '0');
    return DailyPollTopic(
      pollId: 'daily_$yyyy-$mm-$dd',
      question: item.q,
      optA: item.a,
      optB: item.b,
    );
  }
}

/// 라운지 피드 상단 '오늘의 떡밥 투표' 카드
class DailyPollCardWidget extends StatefulWidget {
  const DailyPollCardWidget({super.key});

  @override
  State<DailyPollCardWidget> createState() => _DailyPollCardWidgetState();
}

class _DailyPollCardWidgetState extends State<DailyPollCardWidget> {
  late DailyPollTopic _topic;
  late String _question;
  late String _optA;
  late String _optB;
  int _countA = 0;
  int _countB = 0;
  int? _votedIdx;
  bool _submitting = false;
  StreamSubscription<User?>? _authSub;
  String? _loadedUid;

  String get _prefKey {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? 'guest';
    return 'ilu_daily_poll_vote_${uid}_${_topic.pollId}';
  }

  DocumentReference<Map<String, dynamic>> get _pollDoc =>
      FirebaseFirestore.instance.collection('daily_polls').doc(_topic.pollId);

  @override
  void initState() {
    super.initState();
    _topic = DailyPollTopic.today();
    _question = _topic.question;
    _optA = _topic.optA;
    _optB = _topic.optB;
    _loadedUid = FirebaseAuth.instance.currentUser?.uid;
    _loadPoll();
    _authSub = FirebaseAuth.instance.authStateChanges().listen((user) {
      if (user?.uid != _loadedUid) {
        _loadedUid = user?.uid;
        _loadPoll();
      }
    });
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  Future<void> _loadPoll() async {
    final prefs = await SharedPreferences.getInstance();
    final savedVote = prefs.getInt(_prefKey);
    try {
      final snap = await _pollDoc.get();
      if (snap.exists && snap.data() != null) {
        final d = snap.data()!;
        if (!mounted) return;
        setState(() {
          _question = d['question']?.toString() ?? _question;
          _optA = d['optA']?.toString() ?? _optA;
          _optB = d['optB']?.toString() ?? _optB;
          _countA = (d['countA'] as num?)?.toInt() ?? _countA;
          _countB = (d['countB'] as num?)?.toInt() ?? _countB;
          _votedIdx = savedVote;
        });
        return;
      }
    } catch (_) {}
    if (mounted) {
      setState(() => _votedIdx = savedVote);
    }
  }

  Future<void> _vote(int idx) async {
    if (_submitting || _votedIdx != null) return;
    setState(() {
      _submitting = true;
      _votedIdx = idx;
      if (idx == 0) {
        _countA++;
      } else {
        _countB++;
      }
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_prefKey, idx);
      await _pollDoc.set({
        'question': _question,
        'optA': _optA,
        'optB': _optB,
        'countA': FieldValue.increment(idx == 0 ? 1 : 0),
        'countB': FieldValue.increment(idx == 1 ? 1 : 0),
      }, SetOptions(merge: true));
      await DailyRoutineService.instance.markLoungeDone();
    } catch (_) {
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  String _stripEmoji(String raw) {
    final cleaned = raw.replaceAll(
      RegExp(
        r'[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}\u{FE0F}\u{200D}]',
        unicode: true,
      ),
      '',
    );
    return cleaned.replaceAll(RegExp(r'\s{2,}'), ' ').trim();
  }

  @override
  Widget build(BuildContext context) {
    final teamColor =
        context.watch<TeamProvider>().selectedTeam?.color ?? BUTTON;
    final readableTeam = context.readableColor(teamColor);
    final isDark = context.isDarkMode;
    final totalVotes = _countA + _countB;
    final total = totalVotes.clamp(1, 999999);

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: context.borderColor),
        boxShadow: [
          BoxShadow(
            color: BLACK.withValues(alpha: isDark ? 0.22 : 0.04),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: teamColor.withValues(alpha: isDark ? 0.26 : 0.09),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(
                      Icons.chat_bubble_outline_rounded,
                      size: 14,
                      color: readableTeam,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '오늘의 투표',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: context.textPrimary,
                      letterSpacing: -0.2,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: teamColor.withValues(alpha: isDark ? 0.24 : 0.09),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  totalVotes < 10 ? '방금 열린 투표 · 먼저 한 표!' : '$totalVotes명 참여',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: readableTeam,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          Text(
            _stripEmoji(_question),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: context.textPrimary,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 10),
          _optionTile(
            0,
            _stripEmoji(_optA),
            _countA,
            total,
            teamColor,
            readableTeam,
          ),
          const SizedBox(height: 7),
          _optionTile(
            1,
            _stripEmoji(_optB),
            _countB,
            total,
            teamColor,
            readableTeam,
          ),
          const SizedBox(height: 10),
          Divider(
            height: 1,
            thickness: 1,
            color: context.borderColor.withValues(alpha: 0.7),
          ),
          const SizedBox(height: 8),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  settings: const RouteSettings(name: '오늘의투표_토크'),
                  builder: (_) => DailyVoteTalkPage(
                    pollId: _topic.pollId,
                    question: _question,
                    optA: _optA,
                    optB: _optB,
                    initialCountA: _countA,
                    initialCountB: _countB,
                    initialVotedIdx: _votedIdx,
                  ),
                ),
              );
              if (mounted) _loadPoll();
            },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.forum_outlined,
                      size: 14,
                      color: readableTeam,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '대화 보기',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: readableTeam,
                      ),
                    ),
                  ],
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 17,
                  color: readableTeam,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _optionTile(
    int idx,
    String label,
    int count,
    int total,
    Color teamColor,
    Color readableTeam,
  ) {
    final voted = _votedIdx != null;
    final isMine = _votedIdx == idx;
    final isDark = context.isDarkMode;
    final pct = ((count / total) * 100).round();
    final barFill = isMine
        ? teamColor.withValues(alpha: isDark ? 0.30 : 0.12)
        : (isDark
              ? WHITE.withValues(alpha: 0.08)
              : const Color(0xFFE5E9F0).withValues(alpha: 0.85));

    return GestureDetector(
      onTap: () => _vote(idx),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(13),
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: isDark ? context.surfaceAltColor : const Color(0xFFF6F8FB),
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: isMine ? readableTeam : Colors.transparent,
              width: isMine ? 1.3 : 1.0,
            ),
          ),
          child: Stack(
            children: [
              if (voted)
                Positioned.fill(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: AnimatedFractionallySizedBox(
                      duration: const Duration(milliseconds: 420),
                      curve: Curves.easeOutCubic,
                      widthFactor: (count / total).clamp(0.0, 1.0),
                      child: IgnorePointer(child: Container(color: barFill)),
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 11,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: isMine
                              ? FontWeight.w800
                              : FontWeight.w700,
                          color: isMine ? readableTeam : context.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      voted ? '$pct%' : '선택',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: isMine
                            ? readableTeam
                            : (voted
                                  ? context.textPrimary
                                  : context.textMuted),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
