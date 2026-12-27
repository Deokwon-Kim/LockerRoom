import 'package:flutter/material.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:provider/provider.dart';

/// ILU 공통 커스텀 캘린더 바텀시트 (그라데이션 없음 · 6주 고정 높이 · 주말 컬러 · 오늘/내일 빠른 선택)
Future<DateTime?> showIluDatePickerSheet({
  required BuildContext context,
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
  Color? accentColor,
}) {
  final rawTeamColor =
      accentColor ?? context.read<TeamProvider>().selectedTeam?.color ?? BUTTON;
  final resolvedAccent = context.readableColor(rawTeamColor);

  return showModalBottomSheet<DateTime>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => _IluDatePickerSheet(
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
      accentColor: resolvedAccent,
    ),
  );
}

class _IluDatePickerSheet extends StatefulWidget {
  final DateTime initialDate;
  final DateTime firstDate;
  final DateTime lastDate;
  final Color accentColor;

  const _IluDatePickerSheet({
    required this.initialDate,
    required this.firstDate,
    required this.lastDate,
    required this.accentColor,
  });

  @override
  State<_IluDatePickerSheet> createState() => _IluDatePickerSheetState();
}

class _IluDatePickerSheetState extends State<_IluDatePickerSheet> {
  static const _weekdays = ['일', '월', '화', '수', '목', '금', '토'];

  late DateTime _first;
  late DateTime _last;
  late DateTime _selected;
  late DateTime _viewMonth;
  late DateTime _today;

  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  bool _inRange(DateTime d) {
    final day = _dateOnly(d);
    return !day.isBefore(_first) && !day.isAfter(_last);
  }

  @override
  void initState() {
    super.initState();
    _today = _dateOnly(DateTime.now());
    _first = _dateOnly(widget.firstDate);
    _last = _dateOnly(widget.lastDate);
    final init = _dateOnly(widget.initialDate);
    if (init.isBefore(_first)) {
      _selected = _first;
    } else if (init.isAfter(_last)) {
      _selected = _last;
    } else {
      _selected = init;
    }
    _viewMonth = DateTime(_selected.year, _selected.month);
  }

  bool get _canPrevMonth {
    final prev = DateTime(_viewMonth.year, _viewMonth.month - 1);
    final lastOfPrev = DateTime(prev.year, prev.month + 1, 0);
    return !lastOfPrev.isBefore(_first);
  }

  bool get _canNextMonth {
    final next = DateTime(_viewMonth.year, _viewMonth.month + 1, 1);
    return !next.isAfter(_last);
  }

  void _shiftMonth(int delta) {
    setState(() {
      _viewMonth = DateTime(_viewMonth.year, _viewMonth.month + delta);
    });
  }

  void _pickQuick(int offsetDays) {
    final target = _today.add(Duration(days: offsetDays));
    if (!_inRange(target)) return;
    setState(() {
      _selected = target;
      _viewMonth = DateTime(target.year, target.month);
    });
  }

  @override
  Widget build(BuildContext context) {
    final accent = widget.accentColor;
    final accentFg =
        ThemeData.estimateBrightnessForColor(accent) == Brightness.dark
        ? Colors.white
        : Colors.black;

    final firstOfMonth = DateTime(_viewMonth.year, _viewMonth.month, 1);
    final leadingBlanks = firstOfMonth.weekday % 7; // Sunday = 0
    final daysInMonth = DateTime(_viewMonth.year, _viewMonth.month + 1, 0).day;
    final tomorrow = _today.add(const Duration(days: 1));
    final canPickToday = _inRange(_today);
    final canPickTomorrow = _inRange(tomorrow);
    final wdLabel = _weekdays[_selected.weekday % 7];

    return Container(
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 상단 핸들
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: context.borderColor,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              // 선택 날짜 + 오늘/내일 빠른 선택
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${_selected.year}년',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: context.textMuted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${_selected.month}월 ${_selected.day}일 ($wdLabel)',
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                          color: context.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      if (canPickToday)
                        _buildQuickChip(
                          context,
                          '오늘',
                          _isSameDay(_selected, _today),
                          accent,
                          accentFg,
                          () => _pickQuick(0),
                        ),
                      if (canPickToday && canPickTomorrow)
                        const SizedBox(width: 6),
                      if (canPickTomorrow)
                        _buildQuickChip(
                          context,
                          '내일',
                          _isSameDay(_selected, tomorrow),
                          accent,
                          accentFg,
                          () => _pickQuick(1),
                        ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // 월 이동 바
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: context.bgColor,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: context.borderColor),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildMonthArrow(
                      context,
                      Icons.chevron_left_rounded,
                      _canPrevMonth,
                      () => _shiftMonth(-1),
                    ),
                    Text(
                      '${_viewMonth.year}년 ${_viewMonth.month}월',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: context.textPrimary,
                      ),
                    ),
                    _buildMonthArrow(
                      context,
                      Icons.chevron_right_rounded,
                      _canNextMonth,
                      () => _shiftMonth(1),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              // 요일 헤더
              Row(
                children: [
                  for (int i = 0; i < 7; i++)
                    Expanded(
                      child: Center(
                        child: Text(
                          _weekdays[i],
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: i == 0
                                ? const Color(0xFFE11D48)
                                : i == 6
                                ? const Color(0xFF2563EB)
                                : context.textSecondary,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              // 6주 고정 높이 날짜 그리드 (월 전환 시 높이 흔들림 방지)
              SizedBox(
                height: 6 * 44.0,
                child: GridView.builder(
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 7,
                    mainAxisExtent: 44,
                  ),
                  itemCount: 42,
                  itemBuilder: (_, idx) {
                    final dayNum = idx - leadingBlanks + 1;
                    if (dayNum < 1 || dayNum > daysInMonth) {
                      return const SizedBox.shrink();
                    }
                    final dt = DateTime(
                      _viewMonth.year,
                      _viewMonth.month,
                      dayNum,
                    );
                    final enabled = _inRange(dt);
                    final isSelected = _isSameDay(dt, _selected);
                    final isToday = _isSameDay(dt, _today);
                    final wd = idx % 7;

                    final textColor = !enabled
                        ? context.textMuted.withValues(alpha: 0.45)
                        : isSelected
                        ? accentFg
                        : wd == 0
                        ? const Color(0xFFE11D48)
                        : wd == 6
                        ? const Color(0xFF2563EB)
                        : context.textPrimary;

                    return Center(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: enabled
                            ? () => setState(() => _selected = dt)
                            : null,
                        child: Container(
                          width: 38,
                          height: 38,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: isSelected
                                ? accent
                                : (isToday && enabled)
                                ? accent.withValues(alpha: 0.12)
                                : Colors.transparent,
                            shape: BoxShape.circle,
                            border: (!isSelected && isToday && enabled)
                                ? Border.all(
                                    color: accent.withValues(alpha: 0.45),
                                    width: 1.2,
                                  )
                                : null,
                          ),
                          child: Text(
                            '$dayNum',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: isSelected
                                  ? FontWeight.w800
                                  : FontWeight.w700,
                              color: textColor,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 14),
              // 하단 취소 / 확인 버튼
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: context.bgColor,
                        foregroundColor: context.textSecondary,
                        side: BorderSide(color: context.borderColor),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                      ),
                      child: const Text(
                        '취소',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context, _selected),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: accent,
                        foregroundColor: accentFg,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                      ),
                      child: const Text(
                        '이 날짜로 선택',
                        style: TextStyle(
                          fontSize: 14,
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
      ),
    );
  }

  Widget _buildQuickChip(
    BuildContext context,
    String label,
    bool active,
    Color accent,
    Color accentFg,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: active ? accent : context.bgColor,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: active ? Colors.transparent : context.borderColor,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: active ? accentFg : context.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildMonthArrow(
    BuildContext context,
    IconData icon,
    bool enabled,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: context.cardColor,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: context.borderColor),
        ),
        child: Icon(
          icon,
          size: 19,
          color: enabled
              ? context.textPrimary
              : context.textMuted.withValues(alpha: 0.4),
        ),
      ),
    );
  }
}
