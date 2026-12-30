import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lockerroom/page/feed/daily_cheer_board_page.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:lockerroom/widgets/liquid_glass_ui.dart';
import 'package:provider/provider.dart';

/// 소규모(DAU 10명 미만)에서도 라운지 첫 화면이 살아 보이게 만드는
/// `오늘의 한 줄 응원` 마이크로 보드 + `inning film` 솔로 숏컷 카드
///
/// - Firestore 경로: `daily_cheers/{yyyy-MM-dd}/items/{id}`
/// - 기존 피드(`posts`)와 완전 분리된 경량 카드 (그라데이션 0%)
class DailyCheerCard extends StatefulWidget {
  final String teamName;
  final Color teamColor;
  final VoidCallback? onOpenInningFilm;

  const DailyCheerCard({
    super.key,
    required this.teamName,
    required this.teamColor,
    this.onOpenInningFilm,
  });

  @override
  State<DailyCheerCard> createState() => _DailyCheerCardState();
}

class _DailyCheerCardState extends State<DailyCheerCard> {
  final TextEditingController _ctrl = TextEditingController();
  bool _submitting = false;

  List<String> get _presets {
    final m = DateTime.now().month;
    final isOffSeason = m >= 11 || m <= 2;
    return isOffSeason
        ? const ['야구 보고 싶다', '개막 언제 와', '스토브리그 기대돼']
        : const ['오늘 승요 예감', '야구 보고 싶다', '유니폼 뭐 입지'];
  }

  String get _todayKey => DateFormat('yyyy-MM-dd').format(DateTime.now());

  CollectionReference<Map<String, dynamic>> get _col => FirebaseFirestore
      .instance
      .collection('daily_cheers')
      .doc(_todayKey)
      .collection('items');

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _submitCheer(String raw) async {
    final text = raw.trim();
    if (text.isEmpty || _submitting) return;
    setState(() => _submitting = true);
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid ?? 'guest';
      await _col.add({
        'uid': uid,
        'team': widget.teamName,
        'text': text,
        'createdAt': FieldValue.serverTimestamp(),
      });
      _ctrl.clear();
      if (mounted) {
        FocusScope.of(context).unfocus();
        LiquidGlassToast.show(context, '오늘의 한 줄 응원을 남겼어요');
      }
    } catch (_) {
      if (mounted) {
        LiquidGlassToast.show(context, '응원을 등록하지 못했어요');
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: double.infinity,
          margin: const EdgeInsets.fromLTRB(16, 8, 16, 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFE6EAF0)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text(
                    '오늘의 한 줄 응원',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.4,
                      color: Color(0xFF6E7685),
                    ),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          settings: const RouteSettings(name: '오늘의_응원보드'),
                          builder: (_) => DailyCheerBoardPage(
                            teamName: widget.teamName,
                            teamColor: widget.teamColor,
                          ),
                        ),
                      );
                    },
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '전체 보기',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF64748B),
                          ),
                        ),
                        SizedBox(width: 1),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 14,
                          color: Color(0xFF64748B),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _col
                    .orderBy('createdAt', descending: true)
                    .limit(4)
                    .snapshots(),
                builder: (context, snap) {
                  final docs = snap.data?.docs ?? const [];
                  if (docs.isEmpty) {
                    return Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 9,
                      ),
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF6F8FB),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        '오늘의 첫 한마디를 남겨보세요',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    );
                  }
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Column(
                      children: docs.map((doc) {
                        final data = doc.data();
                        final team = (data['team'] as String?) ?? 'ILU';
                        final text = (data['text'] as String?) ?? '';
                        final authorTeamColor =
                            context
                                .read<TeamProvider>()
                                .findTeamByName(team)
                                ?.color ??
                            widget.teamColor;
                        return Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 6),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF6F8FB),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFEAEFF5)),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: authorTeamColor,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  team,
                                  style: const TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  text,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF171A21),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  );
                },
              ),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _ctrl,
                      maxLength: 40,
                      decoration: InputDecoration(
                        counterText: '',
                        hintText: '가볍게 한마디 남기기...',
                        hintStyle: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF94A3B8),
                        ),
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 9,
                        ),
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(
                            color: Color(0xFFE6EAF0),
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(
                            color: Color(0xFFE6EAF0),
                          ),
                        ),
                      ),
                      onSubmitted: _submitCheer,
                    ),
                  ),
                  const SizedBox(width: 6),
                  ElevatedButton(
                    onPressed: _submitting
                        ? null
                        : () => _submitCheer(_ctrl.text),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: widget.teamColor,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 9,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      '등록',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _presets.map((label) {
                  return GestureDetector(
                    onTap: () => _submitCheer(label),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: const Color(0xFFE6EAF0)),
                      ),
                      child: Text(
                        label,
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF475569),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
        if (widget.onOpenInningFilm != null)
          GestureDetector(
            onTap: widget.onOpenInningFilm,
            child: Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              decoration: BoxDecoration(
                color: widget.teamColor,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'inning film',
                          style: TextStyle(
                            fontStyle: FontStyle.italic,
                            fontWeight: FontWeight.w900,
                            fontSize: 14,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          '혼자서도 1분 만에 오늘의 네컷 만들기',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '열기',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: widget.teamColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
