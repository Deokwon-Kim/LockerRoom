import 'package:flutter/material.dart';
import 'package:lockerroom/model/schedule_model.dart';
import 'package:lockerroom/model/team_model.dart';
import 'package:lockerroom/provider/schdule_Provider.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:provider/provider.dart';

/// 다이어리 스튜디오·에디터·직관 네컷 스튜디오에서 공통으로 사용하는
/// 경기일정 불러오기 바텀시트.
Future<ScheduleModel?> showGameSchedulePickerSheet(
  BuildContext context, {
  required Color accentColor,
  String subtitle = '어느 날의 직관을 기록할까요?',
  TeamModel? overrideTeam,
}) async {
  final scheduleProvider = context.read<ScheduleProvider>();
  if (!scheduleProvider.loaded) {
    await scheduleProvider.load();
  }
  if (!context.mounted) return null;

  return showModalBottomSheet<ScheduleModel>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _GameSchedulePickerSheet(
      accentColor: accentColor,
      subtitle: subtitle,
      overrideTeam: overrideTeam,
    ),
  );
}

enum _ScheduleStatusFilter { all, finalOnly, scheduledOnly }

class _GameSchedulePickerSheet extends StatefulWidget {
  final Color accentColor;
  final String subtitle;
  final TeamModel? overrideTeam;

  const _GameSchedulePickerSheet({
    required this.accentColor,
    required this.subtitle,
    this.overrideTeam,
  });

  @override
  State<_GameSchedulePickerSheet> createState() =>
      _GameSchedulePickerSheetState();
}

class _GameSchedulePickerSheetState extends State<_GameSchedulePickerSheet> {
  final TextEditingController _searchCtrl = TextEditingController();
  late bool _onlyMyTeam;
  _ScheduleStatusFilter _statusFilter = _ScheduleStatusFilter.all;
  int? _selectedMonth; // null = 전체 월

  @override
  void initState() {
    super.initState();
    final teamProvider = context.read<TeamProvider>();
    final myTeam = widget.overrideTeam ?? teamProvider.selectedTeam;
    _onlyMyTeam =
        myTeam != null &&
        (myTeam.symplename.isNotEmpty || myTeam.name.isNotEmpty);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  bool _matchesTeam(ScheduleModel g, TeamModel? team) {
    if (team == null) return false;
    final sym = team.symplename;
    final full = team.name;
    if (sym.isNotEmpty && (g.homeTeam.contains(sym) || g.awayTeam.contains(sym))) {
      return true;
    }
    if (full.isNotEmpty &&
        (full.contains(g.homeTeam) || full.contains(g.awayTeam))) {
      return true;
    }
    return false;
  }

  String _formatDate(DateTime dt) {
    final y = dt.year;
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y.$m.$d';
  }

  String _weekdayLabel(ScheduleModel g) {
    if (g.weekday != null && g.weekday!.trim().isNotEmpty) {
      return g.weekday!.trim();
    }
    const days = ['월', '화', '수', '목', '금', '토', '일'];
    return days[(g.dateTimeKst.weekday - 1).clamp(0, 6)];
  }

  void _resetFilters(TeamModel? myTeam) {
    setState(() {
      _searchCtrl.clear();
      _onlyMyTeam = false;
      _statusFilter = _ScheduleStatusFilter.all;
      _selectedMonth = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheduleProvider = context.read<ScheduleProvider>();
    final teamProvider = context.read<TeamProvider>();
    final myTeam = widget.overrideTeam ?? teamProvider.selectedTeam;
    final hasMyTeam =
        myTeam != null &&
        (myTeam.symplename.isNotEmpty || myTeam.name.isNotEmpty);

    final all = [...scheduleProvider.allSchedules]
      ..sort((a, b) => b.dateTimeKst.compareTo(a.dateTimeKst));

    final availableMonths =
        all.map((g) => g.dateTimeKst.month).toSet().toList()
          ..sort((a, b) => b.compareTo(a));

    final q = _searchCtrl.text.trim().toLowerCase();
    final filtered = all
        .where((g) {
          if (_onlyMyTeam && hasMyTeam && !_matchesTeam(g, myTeam)) {
            return false;
          }
          if (_statusFilter == _ScheduleStatusFilter.finalOnly &&
              g.status != 'FINAL') {
            return false;
          }
          if (_statusFilter == _ScheduleStatusFilter.scheduledOnly &&
              g.status != 'SCHEDULED') {
            return false;
          }
          if (_selectedMonth != null &&
              g.dateTimeKst.month != _selectedMonth) {
            return false;
          }
          if (q.isNotEmpty) {
            final dateStr = _formatDate(g.dateTimeKst);
            final target =
                '${g.awayTeam} ${g.homeTeam} ${g.stadium} $dateStr'.toLowerCase();
            if (!target.contains(q)) return false;
          }
          return true;
        })
        .take(80)
        .toList();

    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Material(
        color: const Color(0xFFF9FAFC),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        clipBehavior: Clip.antiAlias,
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: MediaQuery.of(context).size.height * 0.78,
            child: Column(
              children: [
                // 그랩 핸들
                Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(top: 10, bottom: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),

                // 헤더
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 6, 16, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              '경기 일정 불러오기',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.3,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              widget.subtitle,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (hasMyTeam)
                        GestureDetector(
                          onTap: () =>
                              setState(() => _onlyMyTeam = !_onlyMyTeam),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: _onlyMyTeam
                                  ? widget.accentColor.withValues(alpha: 0.12)
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: _onlyMyTeam
                                    ? widget.accentColor
                                    : const Color(0xFFE2E8F0),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (myTeam.logoPath.isNotEmpty)
                                  Image.asset(
                                    myTeam.logoPath,
                                    width: 16,
                                    height: 16,
                                    fit: BoxFit.contain,
                                    errorBuilder: (_, _, _) => Container(
                                      width: 8,
                                      height: 8,
                                      decoration: BoxDecoration(
                                        color: widget.accentColor,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  )
                                else
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: widget.accentColor,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                const SizedBox(width: 6),
                                Text(
                                  '${myTeam.symplename.isNotEmpty ? myTeam.symplename : myTeam.name}만',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: _onlyMyTeam
                                        ? widget.accentColor
                                        : const Color(0xFF475569),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                // 검색창
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: TextField(
                      controller: _searchCtrl,
                      onChanged: (_) => setState(() {}),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF0F172A),
                      ),
                      decoration: InputDecoration(
                        hintText: '팀명, 구장, 날짜 검색 (예: 잠실, 두산, 10.06)',
                        hintStyle: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF94A3B8),
                        ),
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          size: 19,
                          color: Color(0xFF64748B),
                        ),
                        suffixIcon: _searchCtrl.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(
                                  Icons.cancel_rounded,
                                  size: 18,
                                  color: Color(0xFF94A3B8),
                                ),
                                onPressed: () =>
                                    setState(() => _searchCtrl.clear()),
                              )
                            : null,
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 11,
                        ),
                      ),
                    ),
                  ),
                ),

                // 상태 + 월별 필터 칩
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  decoration: const BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: Color(0xFFEEF2F6)),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _buildStatusChip(
                              label: '전체',
                              selected:
                                  _statusFilter == _ScheduleStatusFilter.all,
                              onTap: () => setState(
                                () => _statusFilter = _ScheduleStatusFilter.all,
                              ),
                            ),
                            const SizedBox(width: 6),
                            _buildStatusChip(
                              label: '종료 경기',
                              selected:
                                  _statusFilter ==
                                  _ScheduleStatusFilter.finalOnly,
                              onTap: () => setState(
                                () => _statusFilter =
                                    _ScheduleStatusFilter.finalOnly,
                              ),
                            ),
                            const SizedBox(width: 6),
                            _buildStatusChip(
                              label: '예정 경기',
                              selected:
                                  _statusFilter ==
                                  _ScheduleStatusFilter.scheduledOnly,
                              onTap: () => setState(
                                () => _statusFilter =
                                    _ScheduleStatusFilter.scheduledOnly,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (availableMonths.isNotEmpty) ...[
                        const SizedBox(height: 7),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _buildMonthChip(
                                label: '전체 월',
                                selected: _selectedMonth == null,
                                onTap: () =>
                                    setState(() => _selectedMonth = null),
                              ),
                              for (final m in availableMonths) ...[
                                const SizedBox(width: 6),
                                _buildMonthChip(
                                  label: '$m월',
                                  selected: _selectedMonth == m,
                                  onTap: () =>
                                      setState(() => _selectedMonth = m),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                // 경기 리스트
                Expanded(
                  child: filtered.isEmpty
                      ? _buildEmptyState(myTeam)
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                          itemCount: filtered.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (_, idx) =>
                              _buildMatchCard(filtered[idx], myTeam, teamProvider),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5.5),
        decoration: BoxDecoration(
          color: selected ? widget.accentColor : Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? widget.accentColor : const Color(0xFFE2E8F0),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : const Color(0xFF475569),
          ),
        ),
      ),
    );
  }

  Widget _buildMonthChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected
              ? widget.accentColor.withValues(alpha: 0.12)
              : const Color(0xFFEEF2F6),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            color: selected ? widget.accentColor : const Color(0xFF64748B),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(TeamModel? myTeam) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: const Color(0xFFEEF2F6),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(
                Icons.sports_baseball_outlined,
                size: 26,
                color: Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              '조건에 맞는 경기가 없어요',
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
                color: Color(0xFF334155),
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              '검색어나 월·상태 필터를 초기화해 보세요',
              style: TextStyle(
                fontSize: 12,
                color: Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => _resetFilters(myTeam),
              style: TextButton.styleFrom(
                backgroundColor: widget.accentColor.withValues(alpha: 0.1),
                foregroundColor: widget.accentColor,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              child: const Text(
                '필터 초기화',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMatchCard(
    ScheduleModel g,
    TeamModel? myTeam,
    TeamProvider teamProvider,
  ) {
    final dt = g.dateTimeKst;
    final dateStr = _formatDate(dt);
    final timeStr =
        '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    final weekday = _weekdayLabel(g);

    final badge = _resolveStatusBadge(g, myTeam);
    final awayModel = teamProvider.findTeamByName(g.awayTeam);
    final homeModel = teamProvider.findTeamByName(g.homeTeam);
    final awayColor = awayModel?.color ?? const Color(0xFF475569);
    final homeColor = homeModel?.color ?? const Color(0xFF475569);
    final awayLogoPath =
        (awayModel?.logoPath.isNotEmpty ?? false)
            ? awayModel!.logoPath
            : g.awayLogoPath;
    final homeLogoPath =
        (homeModel?.logoPath.isNotEmpty ?? false)
            ? homeModel!.logoPath
            : g.homeLogoPath;

    final awayIsMy =
        myTeam != null &&
        (g.awayTeam.contains(myTeam.symplename) ||
            (myTeam.name.isNotEmpty && myTeam.name.contains(g.awayTeam)));
    final homeIsMy =
        myTeam != null &&
        (g.homeTeam.contains(myTeam.symplename) ||
            (myTeam.name.isNotEmpty && myTeam.name.contains(g.homeTeam)));

    final showScore = g.status == 'FINAL' || g.status == 'LIVE';

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => Navigator.pop(context, g),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE2E8F0)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0F172A).withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: [
              // 상단 메타 라인
              Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Flexible(
                          child: Text(
                            '$dateStr ($weekday) · $timeStr',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            g.stadium,
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF334155),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: badge.bg,
                      borderRadius: BorderRadius.circular(999),
                      border: badge.border != null
                          ? Border.all(color: badge.border!)
                          : null,
                    ),
                    child: Text(
                      badge.label,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: badge.fg,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 11),

              // 중앙 매치업
              Row(
                children: [
                  // AWAY
                  Expanded(
                    child: Row(
                      children: [
                        _TeamLogoBadge(
                          name: g.awayTeam,
                          color: awayColor,
                          logoPath: awayLogoPath,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'AWAY',
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF94A3B8),
                                  letterSpacing: 0.4,
                                ),
                              ),
                              Text(
                                g.awayTeam,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: awayIsMy
                                      ? FontWeight.w900
                                      : FontWeight.w700,
                                  color: awayIsMy
                                      ? const Color(0xFF0F172A)
                                      : const Color(0xFF334155),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // SCORE / VS
                  Container(
                    constraints: const BoxConstraints(minWidth: 62),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: showScore
                          ? const Color(0xFFF8FAFC)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                      border: showScore
                          ? Border.all(color: const Color(0xFFEEF2F6))
                          : null,
                    ),
                    child: Text(
                      showScore ? '${g.awayScore} : ${g.homeScore}' : 'VS',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: showScore ? 15 : 11.5,
                        fontWeight: FontWeight.w900,
                        color: showScore
                            ? const Color(0xFF0F172A)
                            : const Color(0xFF94A3B8),
                      ),
                    ),
                  ),

                  // HOME
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              const Text(
                                'HOME',
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF94A3B8),
                                  letterSpacing: 0.4,
                                ),
                              ),
                              Text(
                                g.homeTeam,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.right,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: homeIsMy
                                      ? FontWeight.w900
                                      : FontWeight.w700,
                                  color: homeIsMy
                                      ? const Color(0xFF0F172A)
                                      : const Color(0xFF334155),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        _TeamLogoBadge(
                          name: g.homeTeam,
                          color: homeColor,
                          logoPath: homeLogoPath,
                        ),
                      ],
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

  _StatusBadgeStyle _resolveStatusBadge(ScheduleModel g, TeamModel? myTeam) {
    if (g.status == 'PPD') {
      return const _StatusBadgeStyle(
        label: '우천취소',
        bg: Color(0xFFF8FAFC),
        fg: Color(0xFF94A3B8),
        border: Color(0xFFE2E8F0),
      );
    }
    if (g.status == 'LIVE') {
      return const _StatusBadgeStyle(
        label: 'LIVE',
        bg: Color(0xFFFFF1F2),
        fg: Color(0xFFE11D48),
      );
    }
    if (g.status == 'SCHEDULED') {
      return const _StatusBadgeStyle(
        label: '예정',
        bg: Color(0xFFEFF6FF),
        fg: Color(0xFF2563EB),
      );
    }

    if (myTeam != null && _matchesTeam(g, myTeam)) {
      final isHome =
          g.homeTeam.contains(myTeam.symplename) ||
          (myTeam.name.isNotEmpty && myTeam.name.contains(g.homeTeam));
      final myScore = isHome ? g.homeScore : g.awayScore;
      final oppScore = isHome ? g.awayScore : g.homeScore;
      if (myScore > oppScore) {
        return const _StatusBadgeStyle(
          label: 'WIN',
          bg: Color(0xFFECFDF5),
          fg: Color(0xFF059669),
        );
      }
      if (myScore < oppScore) {
        return const _StatusBadgeStyle(
          label: 'LOSE',
          bg: Color(0xFFFFF1F2),
          fg: Color(0xFFE11D48),
        );
      }
      return const _StatusBadgeStyle(
        label: 'DRAW',
        bg: Color(0xFFF1F5F9),
        fg: Color(0xFF475569),
      );
    }

    return const _StatusBadgeStyle(
      label: '종료',
      bg: Color(0xFFF1F5F9),
      fg: Color(0xFF475569),
    );
  }
}

class _TeamLogoBadge extends StatelessWidget {
  final String name;
  final Color color;
  final String? logoPath;

  const _TeamLogoBadge({
    required this.name,
    required this.color,
    this.logoPath,
  });

  @override
  Widget build(BuildContext context) {
    final short = name.length > 2 ? name.substring(0, 2) : name;
    final hasLogo = logoPath != null && logoPath!.isNotEmpty;

    if (!hasLogo) {
      return _buildFallback(short);
    }

    return Container(
      width: 34,
      height: 34,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: color.withValues(alpha: 0.14)),
      ),
      child: Image.asset(
        logoPath!,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => _buildFallback(short),
      ),
    );
  }

  Widget _buildFallback(String short) {
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(11),
      ),
      alignment: Alignment.center,
      child: Text(
        short,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w900,
          color: Colors.white,
        ),
      ),
    );
  }
}

class _StatusBadgeStyle {
  final String label;
  final Color bg;
  final Color fg;
  final Color? border;

  const _StatusBadgeStyle({
    required this.label,
    required this.bg,
    required this.fg,
    this.border,
  });
}
