import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:lockerroom/widgets/liquid_glass_ui.dart';
import 'package:provider/provider.dart';

enum _CheerScope { all, mine, other }

class DailyCheerBoardPage extends StatefulWidget {
  final String teamName;
  final Color teamColor;

  const DailyCheerBoardPage({
    super.key,
    required this.teamName,
    required this.teamColor,
  });

  @override
  State<DailyCheerBoardPage> createState() => _DailyCheerBoardPageState();
}

class _DailyCheerBoardPageState extends State<DailyCheerBoardPage> {
  static const List<String> _teamFilters = [
    '전체',
    '두산',
    'LG',
    '삼성',
    'KIA',
    '한화',
    '롯데',
    'SSG',
    'KT',
    'NC',
    '키움',
  ];

  final TextEditingController _ctrl = TextEditingController();
  _CheerScope _scope = _CheerScope.all;
  String _selectedTeam = '전체';
  int _limit = 50;
  bool _submitting = false;

  String get _todayKey => DateFormat('yyyy-MM-dd').format(DateTime.now());
  String get _todayLabel => DateFormat('M월 d일 (E)', 'ko_KR').format(DateTime.now());
  String get _currentUid => FirebaseAuth.instance.currentUser?.uid ?? '';

  CollectionReference<Map<String, dynamic>> get _col => FirebaseFirestore
      .instance
      .collection('daily_cheers')
      .doc(_todayKey)
      .collection('items');

  List<String> get _presets {
    final m = DateTime.now().month;
    final isOffSeason = m >= 11 || m <= 2;
    return isOffSeason
        ? const ['야구 보고 싶다', '개막 언제 와', '스토브리그 기대돼', '유니폼 꺼내두기']
        : const ['오늘 승요 예감', '야구 보고 싶다', '유니폼 뭐 입지', '직관 가고 싶다'];
  }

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
      final uid = _currentUid.isNotEmpty ? _currentUid : 'guest';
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

  String _formatRelativeTime(Timestamp? ts) {
    if (ts == null) return '방금';
    final dt = ts.toDate();
    final diff = DateTime.now().difference(dt);
    if (diff.inSeconds < 60) return '방금';
    if (diff.inMinutes < 60) return '${diff.inMinutes}분 전';
    if (diff.inHours < 24) return '${diff.inHours}시간 전';
    return DateFormat('HH:mm').format(dt);
  }

  Color _resolveTeamColor(BuildContext context, String team) {
    final matched = context.read<TeamProvider>().findTeamByName(team)?.color;
    return matched ?? const Color(0xFF475569);
  }

  bool _matchesTeamFilter(String docTeam) {
    if (_selectedTeam == '전체') return true;
    final normalized = docTeam.toLowerCase();
    final filter = _selectedTeam.toLowerCase();
    return normalized == filter || normalized.contains(filter);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF111622) : const Color(0xFFF9FAFC);
    final surface = isDark ? const Color(0xFF1B2232) : Colors.white;
    final subtle = isDark ? const Color(0xFF252E42) : const Color(0xFFF4F6FA);
    final border = isDark ? const Color(0xFF2A3347) : const Color(0xFFE6EAF0);
    final textPrimary = isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
    final textSecondary =
        isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569);
    final textMuted = isDark ? const Color(0xFF7C8AA5) : const Color(0xFF94A3B8);

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _col
          .orderBy('createdAt', descending: true)
          .limit(_limit)
          .snapshots(),
      builder: (context, snap) {
        final docs = snap.data?.docs ?? const [];
        final hasMore = docs.length >= _limit;
        final filtered = docs.where((doc) {
          final data = doc.data();
          final uid = (data['uid'] as String?) ?? '';
          final team = (data['team'] as String?) ?? '';
          final isMine = _currentUid.isNotEmpty && uid == _currentUid;
          if (_scope == _CheerScope.mine && !isMine) return false;
          if (_scope == _CheerScope.other && isMine) return false;
          return _matchesTeamFilter(team);
        }).toList();

        return Scaffold(
          backgroundColor: bgColor,
          body: SafeArea(
            child: Column(
              children: [
                // 상단 헤더
                Container(
                  padding: const EdgeInsets.fromLTRB(14, 10, 16, 12),
                  decoration: BoxDecoration(
                    color: surface,
                    border: Border(bottom: BorderSide(color: border)),
                  ),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: subtle,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.chevron_left_rounded,
                            size: 22,
                            color: textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '오늘의 한 줄 응원',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.3,
                                color: textPrimary,
                              ),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              '$_todayLabel · 실시간 응원 보드',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: subtle,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: border),
                        ),
                        child: Text(
                          '${docs.length}${hasMore ? '+' : ''}건',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // 전체 / 내 응원 / 다른 팬 세그먼트
                Container(
                  color: surface,
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: subtle,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: border),
                    ),
                    child: Row(
                      children: [
                        _buildScopeTab(
                          label: '전체',
                          scope: _CheerScope.all,
                          surface: surface,
                          textPrimary: textPrimary,
                          textSecondary: textSecondary,
                        ),
                        _buildScopeTab(
                          label: '내 응원',
                          scope: _CheerScope.mine,
                          surface: surface,
                          textPrimary: textPrimary,
                          textSecondary: textSecondary,
                        ),
                        _buildScopeTab(
                          label: '다른 팬',
                          scope: _CheerScope.other,
                          surface: surface,
                          textPrimary: textPrimary,
                          textSecondary: textSecondary,
                        ),
                      ],
                    ),
                  ),
                ),

                // 구단 필터 칩
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
                  decoration: BoxDecoration(
                    color: surface,
                    border: Border(bottom: BorderSide(color: border)),
                  ),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _teamFilters.map((team) {
                        final isActive = _selectedTeam == team;
                        final activeColor = team == '전체'
                            ? widget.teamColor
                            : _resolveTeamColor(context, team);
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: GestureDetector(
                            onTap: () => setState(() => _selectedTeam = team),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: isActive ? activeColor : subtle,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: isActive ? activeColor : border,
                                ),
                              ),
                              child: Text(
                                team,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: isActive ? Colors.white : textSecondary,
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),

                // 응원 리스트
                Expanded(
                  child: snap.connectionState == ConnectionState.waiting &&
                          docs.isEmpty
                      ? const Center(child: CircularProgressIndicator())
                      : filtered.isEmpty
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 24,
                                ),
                                child: Text(
                                  _scope == _CheerScope.mine
                                      ? '오늘 내가 남긴 응원이 아직 없어요.\n아래에서 첫 한마디를 남겨볼까요?'
                                      : _scope == _CheerScope.other
                                          ? '아직 다른 팬이 남긴 응원이 없어요.'
                                          : '아직 $_selectedTeam 팬이 남긴\n오늘의 응원이 없어요.\n첫 한마디를 남겨볼까요?',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 13,
                                    height: 1.6,
                                    fontWeight: FontWeight.w600,
                                    color: textMuted,
                                  ),
                                ),
                              ),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.fromLTRB(
                                14,
                                12,
                                14,
                                16,
                              ),
                              itemCount: filtered.length + (hasMore ? 1 : 0),
                              itemBuilder: (context, index) {
                                if (index == filtered.length) {
                                  return Center(
                                    child: Padding(
                                      padding: const EdgeInsets.only(top: 6),
                                      child: OutlinedButton(
                                        onPressed: () =>
                                            setState(() => _limit += 50),
                                        style: OutlinedButton.styleFrom(
                                          backgroundColor: surface,
                                          foregroundColor: textSecondary,
                                          side: BorderSide(color: border),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 16,
                                            vertical: 8,
                                          ),
                                        ),
                                        child: const Text(
                                          '이전 응원 더 불러오기',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                }

                                final data = filtered[index].data();
                                final uid = (data['uid'] as String?) ?? '';
                                final team = (data['team'] as String?) ?? 'ILU';
                                final text = (data['text'] as String?) ?? '';
                                final createdAt =
                                    data['createdAt'] as Timestamp?;
                                final isMine = _currentUid.isNotEmpty &&
                                    uid == _currentUid;
                                final authorTeamColor = _resolveTeamColor(
                                  context,
                                  team,
                                );
                                final cardBg = isMine
                                    ? authorTeamColor.withValues(
                                        alpha: isDark ? 0.18 : 0.055,
                                      )
                                    : surface;
                                final cardBorder = isMine
                                    ? authorTeamColor.withValues(
                                        alpha: isDark ? 0.42 : 0.24,
                                      )
                                    : border;

                                return Container(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 13,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: cardBg,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(color: cardBorder),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha: isDark ? 0.12 : 0.025,
                                        ),
                                        blurRadius: 8,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 7,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: authorTeamColor,
                                              borderRadius:
                                                  BorderRadius.circular(999),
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
                                          if (isMine) ...[
                                            const SizedBox(width: 6),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 6,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: authorTeamColor
                                                    .withValues(
                                                  alpha: isDark ? 0.30 : 0.11,
                                                ),
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                              ),
                                              child: Text(
                                                '내 응원',
                                                style: TextStyle(
                                                  fontSize: 9.5,
                                                  fontWeight: FontWeight.w800,
                                                  color: isDark
                                                      ? Colors.white
                                                      : authorTeamColor,
                                                ),
                                              ),
                                            ),
                                          ],
                                          const Spacer(),
                                          Text(
                                            _formatRelativeTime(createdAt),
                                            style: TextStyle(
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w600,
                                              color: textMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        text,
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          height: 1.45,
                                          fontWeight: FontWeight.w600,
                                          color: textPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                ),

                // 하단 고정 입력 바
                Container(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                  decoration: BoxDecoration(
                    color: surface,
                    border: Border(top: BorderSide(color: border)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: _presets.map((label) {
                            return Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: GestureDetector(
                                onTap: () => _submitCheer(label),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: subtle,
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(color: border),
                                  ),
                                  child: Text(
                                    label,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _ctrl,
                              maxLength: 40,
                              style: TextStyle(
                                fontSize: 13,
                                color: textPrimary,
                              ),
                              decoration: InputDecoration(
                                counterText: '',
                                hintText: '가볍게 한마디 남기기...',
                                hintStyle: TextStyle(
                                  fontSize: 12.5,
                                  color: textMuted,
                                ),
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                filled: true,
                                fillColor: subtle,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: border),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: border),
                                ),
                              ),
                              onSubmitted: _submitCheer,
                            ),
                          ),
                          const SizedBox(width: 7),
                          ElevatedButton(
                            onPressed: _submitting
                                ? null
                                : () => _submitCheer(_ctrl.text),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: widget.teamColor,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text(
                              '등록',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildScopeTab({
    required String label,
    required _CheerScope scope,
    required Color surface,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    final isActive = _scope == scope;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _scope = scope),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            color: isActive ? surface : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
            boxShadow: isActive
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ]
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: isActive ? textPrimary : textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
