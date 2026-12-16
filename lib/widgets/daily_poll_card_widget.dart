import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:lockerroom/services/daily_routine_service.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 라운지 피드 상단 '오늘의 떡밥 투표' 카드
class DailyPollCardWidget extends StatefulWidget {
  const DailyPollCardWidget({super.key});

  @override
  State<DailyPollCardWidget> createState() => _DailyPollCardWidgetState();
}

class _DailyPollCardWidgetState extends State<DailyPollCardWidget> {
  static const _pollId = 'offseason_2026_1';
  static const _prefKey = 'ilu_daily_poll_vote_$_pollId';

  String _question = '야구 없는 비시즌, 가장 기다려지는 건?';
  String _optA = '개막전 티켓팅 & 직관 가기 🎟️';
  String _optB = '새 유니폼 & 굿즈 장만 👕';
  int _countA = 0;
  int _countB = 0;
  int? _votedIdx;
  bool _submitting = false;

  DocumentReference<Map<String, dynamic>> get _pollDoc =>
      FirebaseFirestore.instance.collection('daily_polls').doc(_pollId);

  @override
  void initState() {
    super.initState();
    _loadPoll();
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

  @override
  Widget build(BuildContext context) {
    final teamColor =
        context.watch<TeamProvider>().selectedTeam?.color ?? BUTTON;
    final totalVotes = _countA + _countB;
    final total = totalVotes.clamp(1, 999999);

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [teamColor.withValues(alpha: 0.08), Colors.white],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: teamColor.withValues(alpha: 0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                '⚾ 오늘의 떡밥 투표',
                style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: teamColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  totalVotes == 0 ? '첫 투표 참여하기' : '$totalVotes명 참여',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: teamColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            _question,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Color(0xFF334155),
            ),
          ),
          const SizedBox(height: 10),
          _optionTile(0, _optA, _countA, total, teamColor),
          const SizedBox(height: 8),
          _optionTile(1, _optB, _countB, total, teamColor),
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
  ) {
    final voted = _votedIdx != null;
    final isMine = _votedIdx == idx;
    final pct = ((count / total) * 100).round();

    return GestureDetector(
      onTap: () => _vote(idx),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isMine ? teamColor : const Color(0xFFE2E8F0),
                  width: isMine ? 1.6 : 1,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: isMine ? teamColor : const Color(0xFF1E293B),
                      ),
                    ),
                  ),
                  Text(
                    voted ? '$pct%' : '선택',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: isMine ? teamColor : const Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
            if (voted)
              Positioned.fill(
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: (count / total).clamp(0.0, 1.0),
                  child: IgnorePointer(
                    child: Container(
                      color: teamColor.withValues(alpha: isMine ? 0.14 : 0.06),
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
