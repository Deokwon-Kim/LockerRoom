import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/model/scanned_ticket_data.dart';
import 'package:lockerroom/model/schedule_model.dart';
import 'package:lockerroom/model/team_model.dart';
import 'package:lockerroom/page/intution_record/baseball_four_cut_studio_page.dart';
import 'package:lockerroom/page/intution_record/intution_record_detail_page.dart';
import 'package:lockerroom/page/intution_record/intution_record_upload_page.dart';
import 'package:lockerroom/provider/intution_record_list_provider.dart';
import 'package:lockerroom/provider/schdule_Provider.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:provider/provider.dart';

class _GameStatusMeta {
  final bool isCancelled;
  final bool isInPlay;
  final bool isCompleted;
  final bool showScore;
  final bool isHomeWin;
  final bool isAwayWin;
  final bool focusWon;
  final bool focusLost;
  final bool focusDraw;
  final String timeStr;
  final String statusText;
  final Color statusColor;

  const _GameStatusMeta({
    required this.isCancelled,
    required this.isInPlay,
    required this.isCompleted,
    required this.showScore,
    required this.isHomeWin,
    required this.isAwayWin,
    required this.focusWon,
    required this.focusLost,
    required this.focusDraw,
    required this.timeStr,
    required this.statusText,
    required this.statusColor,
  });
}

class SchedulePage extends StatefulWidget {
  final TeamModel teamModel;
  final DateTime? initialMonth;
  const SchedulePage({super.key, required this.teamModel, this.initialMonth});

  @override
  State<SchedulePage> createState() => _SchedulePageState();
}

class _SchedulePageState extends State<SchedulePage> {
  final ScrollController _scrollController = ScrollController();
  DateTime? _pendingScrollDate;
  TeamModel? _selectedFilterTeam;
  bool _isCalendarView = true;
  bool _onlyHomeGames = false;
  bool _onlyAttendedGames = false;

  late DateTime _currentMonth = widget.initialMonth != null
      ? DateTime(widget.initialMonth!.year, widget.initialMonth!.month, 1)
      : DateTime(DateTime.now().year, DateTime.now().month, 1);

  late DateTime _selectedDate = widget.initialMonth != null
      ? DateTime(widget.initialMonth!.year, widget.initialMonth!.month, 1)
      : DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final listProvider = context.read<IntutionRecordListProvider>();
      if (!listProvider.hasSubscribed) {
        listProvider.subscribe(autoSetYear: false);
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _prevMonth() {
    setState(() {
      _currentMonth = DateTime(_currentMonth.year, _currentMonth.month - 1, 1);
      _selectedDate = _defaultSelectedDateForMonth(_currentMonth);
      _pendingScrollDate = null;
    });
  }

  void _nextMonth() {
    setState(() {
      _currentMonth = DateTime(_currentMonth.year, _currentMonth.month + 1, 1);
      _selectedDate = _defaultSelectedDateForMonth(_currentMonth);
      _pendingScrollDate = null;
    });
  }

  DateTime _defaultSelectedDateForMonth(DateTime month) {
    final now = DateTime.now();
    if (now.year == month.year && now.month == month.month) {
      return DateTime(now.year, now.month, now.day);
    }
    return DateTime(month.year, month.month, 1);
  }

  void _jumpToToday() {
    final now = DateTime.now();
    setState(() {
      _currentMonth = DateTime(now.year, now.month, 1);
      _selectedDate = DateTime(now.year, now.month, now.day);
      _pendingScrollDate = _selectedDate;
    });
  }

  Future<void> _openMonthPicker(Color teamColor) async {
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: _currentMonth,
      firstDate: DateTime(2010, 1),
      lastDate: DateTime(2027, 12),
      builder: (dialogContext, child) {
        final base = Theme.of(dialogContext);
        final isDark = dialogContext.isDarkMode;
        final accent = dialogContext.readableColor(teamColor);
        return Localizations.override(
          context: dialogContext,
          locale: const Locale('ko', 'KR'),
          child: Theme(
            data: base.copyWith(
              datePickerTheme: DatePickerThemeData(
                backgroundColor: dialogContext.cardColor,
                headerBackgroundColor: dialogContext.cardColor,
              ),
              colorScheme:
                  (isDark
                          ? const ColorScheme.dark()
                          : const ColorScheme.light())
                      .copyWith(
                        primary: accent,
                        surface: dialogContext.cardColor,
                        onSurface: dialogContext.textPrimary,
                      ),
              textButtonTheme: TextButtonThemeData(
                style: TextButton.styleFrom(foregroundColor: accent),
              ),
            ),
            child: child!,
          ),
        );
      },
    );

    if (pickedDate != null) {
      setState(() {
        _currentMonth = DateTime(pickedDate.year, pickedDate.month, 1);
        _selectedDate = DateTime(
          pickedDate.year,
          pickedDate.month,
          pickedDate.day,
        );
        _pendingScrollDate = pickedDate;
      });
    }
  }

  String _dateKey(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    return Consumer<TeamProvider>(
      builder: (context, teamProvider, child) {
        final selectedTeam = teamProvider.selectedTeam ?? widget.teamModel;
        final teamName = selectedTeam.name;
        final statusBarHeight = MediaQuery.of(context).padding.top;
        const headerContentHeight = 60.0;
        const overlapHeight = 22.0;
        final totalHeaderHeight =
            statusBarHeight + headerContentHeight + overlapHeight;

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: const SystemUiOverlayStyle(
            statusBarBrightness: Brightness.dark,
            statusBarIconBrightness: Brightness.light,
            statusBarColor: Colors.transparent,
          ),
          child: Scaffold(
            backgroundColor: context.bgColor,
            body: Stack(
              children: [
                // 1. 메인 홈과 동일한 멀티-스톱 팀 컬러 그라데이션 헤더
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: totalHeaderHeight,
                  child: _buildHeroHeaderBackground(selectedTeam.color),
                ),

                // 2. 헤더 콘텐츠 (뒤로가기 + 타이틀 + 시즌 배지)
                Positioned(
                  top: statusBarHeight,
                  left: 0,
                  right: 0,
                  height: headerContentHeight,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Row(
                      children: [
                        InkWell(
                          onTap: () => Navigator.pop(context),
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: WHITE.withValues(alpha: 0.14),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.arrow_back_ios_new_rounded,
                              color: WHITE,
                              size: 17,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '$teamName 경기일정',
                            style: const TextStyle(
                              color: WHITE,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: WHITE.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: WHITE.withValues(alpha: 0.24),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _buildViewModeChip(
                                label: '달력',
                                icon: Icons.calendar_month_rounded,
                                selected: _isCalendarView,
                                onTap: () =>
                                    setState(() => _isCalendarView = true),
                              ),
                              _buildViewModeChip(
                                label: '리스트',
                                icon: Icons.view_agenda_outlined,
                                selected: !_isCalendarView,
                                onTap: () =>
                                    setState(() => _isCalendarView = false),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // 3. 라운드 시트 본문
                Positioned.fill(
                  top: statusBarHeight + headerContentHeight,
                  child: Container(
                    decoration: BoxDecoration(
                      color: context.bgColor,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(24),
                      ),
                    ),
                    child: Column(
                      children: [
                        const SizedBox(height: 14),
                        _buildMonthBar(context, selectedTeam.color),
                        const SizedBox(height: 10),
                        _buildTeamFilterStrip(teamProvider, selectedTeam),
                        const SizedBox(height: 6),
                        Expanded(
                          child: _isCalendarView
                              ? _buildCalendarView(teamProvider, selectedTeam)
                              : _buildScheduleList(teamProvider, selectedTeam),
                        ),
                      ],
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

  Widget _buildHeroHeaderBackground(Color teamColor) {
    final hsl = HSLColor.fromColor(teamColor);
    final topHighlight = hsl
        .withLightness((hsl.lightness + 0.14).clamp(0.18, 0.48))
        .withSaturation((hsl.saturation + 0.08).clamp(0.15, 0.9))
        .toColor();
    final midTone = Color.lerp(teamColor, BUTTON, 0.25) ?? teamColor;
    final deepShadow =
        Color.lerp(teamColor, const Color(0xFF0A0F1C), 0.68) ??
        const Color(0xFF0A0F1C);

    return ClipRect(
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            stops: const [0.0, 0.48, 1.0],
            colors: [topHighlight, midTone, deepShadow],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              top: -55,
              right: -30,
              child: Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      WHITE.withValues(alpha: 0.20),
                      topHighlight.withValues(alpha: 0.08),
                      WHITE.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: -60,
              left: -24,
              child: Container(
                width: 170,
                height: 170,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      topHighlight.withValues(alpha: 0.22),
                      WHITE.withValues(alpha: 0.0),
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

  Widget _buildMonthBar(BuildContext context, Color teamColor) {
    final accent = context.readableColor(teamColor);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: context.cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: context.borderColor),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            InkWell(
              onTap: _prevMonth,
              borderRadius: BorderRadius.circular(10),
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: context.surfaceAltColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.chevron_left_rounded,
                  color: context.textPrimary,
                  size: 22,
                ),
              ),
            ),
            InkWell(
              onTap: () => _openMonthPicker(teamColor),
              borderRadius: BorderRadius.circular(10),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${_currentMonth.year}년 ${_currentMonth.month.toString().padLeft(2, '0')}월',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: context.textPrimary,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(Icons.date_range_rounded, size: 17, color: accent),
                  ],
                ),
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTap: _jumpToToday,
                  child: Container(
                    margin: const EdgeInsets.only(right: 6),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '오늘',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: accent,
                      ),
                    ),
                  ),
                ),
                InkWell(
                  onTap: _nextMonth,
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: context.surfaceAltColor,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.chevron_right_rounded,
                      color: context.textPrimary,
                      size: 22,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildViewModeChip({
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? WHITE : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 13,
              color: selected ? const Color(0xFF0E1528) : WHITE,
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: selected ? const Color(0xFF0E1528) : WHITE,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTeamFilterStrip(
    TeamProvider teamProvider,
    TeamModel selectedTeam,
  ) {
    final allTeams = teamProvider.getTeam('team');
    const excludedTeamNames = <String>[
      '일본',
      '체코',
      '대만',
      '쿠바',
      '호주',
      '도미니카',
      '태국',
      '홍콩',
      '중국',
      'LAD',
      'SD',
      'SK와이번스',
      '넥센히어로즈',
      '미국',
      '이스라엘',
      '멕시코',
      '인도네시아',
      '베네수엘라',
      '파키스탄',
      '네덜란드',
      '캐나다',
    ];

    final selectableTeams = allTeams
        .where((t) => !excludedTeamNames.contains(t.name))
        .toList();

    final filterOptions = [
      TeamModel(
        name: '전체',
        symplename: '전체',
        stadium: '',
        headers: '',
        logoPath: 'assets/images/logo/kbo_logo.png',
        calenderLogo: 'assets/images/logo/kbo_logo.png',
        symbolPath: '',
        youtubeName: '',
        youtubeUrl: '',
        channelId: '',
        color: BUTTON,
      ),
      ...selectableTeams,
    ];

    return SizedBox(
      height: 76,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        scrollDirection: Axis.horizontal,
        itemCount: filterOptions.length,
        itemBuilder: (context, index) {
          final team = filterOptions[index];
          final isSelected =
              _selectedFilterTeam?.symplename == team.symplename ||
              (_selectedFilterTeam == null &&
                  team.symplename == selectedTeam.symplename);
          final ringColor = context.readableColor(
            team.symplename == '전체' ? BUTTON : team.color,
          );

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5),
            child: GestureDetector(
              onTap: () => setState(() => _selectedFilterTeam = team),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isSelected ? WHITE : context.surfaceAltColor,
                      border: Border.all(
                        color: isSelected ? ringColor : context.borderColor,
                        width: isSelected ? 2.2 : 1,
                      ),
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color: ringColor.withValues(alpha: 0.25),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ]
                          : null,
                    ),
                    child: ClipOval(
                      child: Padding(
                        padding: const EdgeInsets.all(4.5),
                        child: team.calenderLogo.isNotEmpty
                            ? Image.asset(
                                team.calenderLogo,
                                fit: BoxFit.contain,
                                errorBuilder: (_, _, _) => Icon(
                                  Icons.calendar_month,
                                  size: 20,
                                  color: context.textMuted,
                                ),
                              )
                            : Icon(
                                Icons.shield,
                                size: 20,
                                color: context.textMuted,
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    team.symplename,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: isSelected
                          ? FontWeight.w800
                          : FontWeight.w600,
                      color: isSelected ? ringColor : context.textMuted,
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

  Widget _buildCalendarView(TeamProvider teamProvider, TeamModel selectedTeam) {
    final scheduleProvider = context.watch<ScheduleProvider>();
    final recordedGameIds = context
        .watch<IntutionRecordListProvider>()
        .allRecordedGameIds;
    final accent = context.readableColor(selectedTeam.color);

    if (!scheduleProvider.loaded) {
      return Center(child: CircularProgressIndicator(color: accent));
    }

    final currentFilterTeam = _selectedFilterTeam ?? selectedTeam;
    final focusTeam = currentFilterTeam.symplename == '전체'
        ? selectedTeam.symplename
        : currentFilterTeam.symplename;
    final nameToTeam = {
      for (final t in teamProvider.getTeam('team')) t.symplename: t,
    };

    // 해당 월의 전체 경기 목록 (팀 필터 반영)
    final monthGames = scheduleProvider.allSchedules.where((s) {
      if (s.dateTimeKst.year != _currentMonth.year ||
          s.dateTimeKst.month != _currentMonth.month) {
        return false;
      }
      if (currentFilterTeam.symplename == '전체') return true;
      return s.homeTeam == focusTeam || s.awayTeam == focusTeam;
    }).toList()..sort((a, b) => a.dateTimeKst.compareTo(b.dateTimeKst));

    final Map<int, List<ScheduleModel>> gamesByDay = {};
    for (final g in monthGames) {
      gamesByDay.putIfAbsent(g.dateTimeKst.day, () => []).add(g);
    }

    // 선택된 날짜가 현재 월에 속하지 않거나 경기가 비어 있으면 첫 경기일로 보정
    DateTime activeSelectedDate = _selectedDate;
    if (activeSelectedDate.year != _currentMonth.year ||
        activeSelectedDate.month != _currentMonth.month) {
      activeSelectedDate = monthGames.isNotEmpty
          ? DateTime(
              _currentMonth.year,
              _currentMonth.month,
              monthGames.first.dateTimeKst.day,
            )
          : DateTime(_currentMonth.year, _currentMonth.month, 1);
    }

    final firstOfMonth = DateTime(_currentMonth.year, _currentMonth.month, 1);
    final leadingEmpty = firstOfMonth.weekday % 7; // 일=0, 월=1, ... 토=6
    final daysInMonth = DateTime(
      _currentMonth.year,
      _currentMonth.month + 1,
      0,
    ).day;
    final totalCells = leadingEmpty + daysInMonth;
    final rowCount = (totalCells / 7).ceil();
    final now = DateTime.now();

    final dayGamesRaw = gamesByDay[activeSelectedDate.day] ?? const [];
    final dayGames = dayGamesRaw
        .where(
          (g) => _matchesCalendarQuickFilter(g, focusTeam, recordedGameIds),
        )
        .toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 빠른 필터 칩 (전체 / 홈 경기 / 직관 기록)
          _buildQuickFilterRow(context, accent),
          const SizedBox(height: 10),

          // 7열 먼슬리 달력 카드
          Container(
            padding: const EdgeInsets.fromLTRB(8, 12, 8, 10),
            decoration: BoxDecoration(
              color: context.cardColor,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: context.borderColor),
              boxShadow: [
                BoxShadow(
                  color: BLACK.withValues(
                    alpha: context.isDarkMode ? 0.2 : 0.04,
                  ),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                Row(
                  children: const [
                    _WeekdayLabel('일', color: Color(0xFFFB7185)),
                    _WeekdayLabel('월'),
                    _WeekdayLabel('화'),
                    _WeekdayLabel('수'),
                    _WeekdayLabel('목'),
                    _WeekdayLabel('금'),
                    _WeekdayLabel('토', color: Color(0xFF3B82F6)),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRect(
                  child: AnimatedSize(
                    duration: const Duration(milliseconds: 240),
                    curve: Curves.easeOutCubic,
                    alignment: Alignment.topCenter,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 260),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      transitionBuilder: (child, anim) {
                        final slide = Tween<Offset>(
                          begin: const Offset(0.06, 0),
                          end: Offset.zero,
                        ).animate(anim);
                        return FadeTransition(
                          opacity: anim,
                          child: SlideTransition(position: slide, child: child),
                        );
                      },
                      child: Column(
                        key: ValueKey<String>(
                          '${_currentMonth.year}_${_currentMonth.month}',
                        ),
                        children: [
                          for (int r = 0; r < rowCount; r++) ...[
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: List.generate(7, (c) {
                                final cellIndex = r * 7 + c;
                                final dayNum = cellIndex - leadingEmpty + 1;
                                if (dayNum < 1 || dayNum > daysInMonth) {
                                  return const Expanded(
                                    child: SizedBox(height: 76),
                                  );
                                }
                                final date = DateTime(
                                  _currentMonth.year,
                                  _currentMonth.month,
                                  dayNum,
                                );
                                final games = gamesByDay[dayNum] ?? const [];
                                final isToday =
                                    now.year == date.year &&
                                    now.month == date.month &&
                                    now.day == date.day;
                                final isSelected =
                                    activeSelectedDate.day == dayNum &&
                                    activeSelectedDate.month == date.month &&
                                    activeSelectedDate.year == date.year;

                                return Expanded(
                                  child: _buildCalendarDayCell(
                                    context: context,
                                    date: date,
                                    weekdayCol: c,
                                    games: games,
                                    isToday: isToday,
                                    isSelected: isSelected,
                                    focusTeam: focusTeam,
                                    accent: accent,
                                    nameToTeam: nameToTeam,
                                    recordedGameIds: recordedGameIds,
                                  ),
                                );
                              }),
                            ),
                            if (r < rowCount - 1) const SizedBox(height: 4),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Divider(height: 1, color: context.dividerColor),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildLegendDot(
                      context,
                      color: Color.lerp(
                        nameToTeam[focusTeam]?.color ?? selectedTeam.color,
                        context.isDarkMode ? const Color(0xFF0F172A) : WHITE,
                        0.24,
                      )!,
                      borderColor:
                          (nameToTeam[focusTeam]?.color ?? selectedTeam.color)
                              .withValues(alpha: 0.65),
                      label: '홈 경기',
                    ),
                    const SizedBox(width: 14),
                    _buildLegendDot(
                      context,
                      color: context.surfaceAltColor,
                      borderColor: context.borderColor,
                      label: '원정 경기',
                    ),
                    const SizedBox(width: 14),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: Color(0xFF10B981),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          '직관 기록',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: context.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 선택된 날짜의 경기 상세 섹션
          _buildSelectedDaySection(
            context: context,
            selectedDate: activeSelectedDate,
            dayGames: dayGames,
            hasAnyMonthGames: monthGames.isNotEmpty,
            focusTeam: focusTeam,
            selectedTeam: selectedTeam,
            currentFilterTeam: currentFilterTeam,
            nameToTeam: nameToTeam,
            recordedGameIds: recordedGameIds,
            accent: accent,
          ),
        ],
      ),
    );
  }

  Widget _buildQuickFilterRow(BuildContext context, Color accent) {
    return Row(
      children: [
        _quickFilterChip(
          context: context,
          label: '전체 일정',
          selected: !_onlyHomeGames && !_onlyAttendedGames,
          accent: accent,
          onTap: () => setState(() {
            _onlyHomeGames = false;
            _onlyAttendedGames = false;
          }),
        ),
        const SizedBox(width: 6),
        _quickFilterChip(
          context: context,
          label: '홈 경기만',
          selected: _onlyHomeGames,
          accent: accent,
          onTap: () => setState(() {
            _onlyHomeGames = !_onlyHomeGames;
          }),
        ),
        const SizedBox(width: 6),
        _quickFilterChip(
          context: context,
          label: '직관만',
          selected: _onlyAttendedGames,
          accent: accent,
          onTap: () => setState(() {
            _onlyAttendedGames = !_onlyAttendedGames;
          }),
        ),
      ],
    );
  }

  Widget _quickFilterChip({
    required BuildContext context,
    required String label,
    required bool selected,
    required Color accent,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5.5),
        decoration: BoxDecoration(
          color: selected ? accent : context.cardColor,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: selected ? accent : context.borderColor),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: selected ? WHITE : context.textSecondary,
          ),
        ),
      ),
    );
  }

  bool _matchesCalendarQuickFilter(
    ScheduleModel g,
    String focusTeam,
    Set<String> recordedGameIds,
  ) {
    if (_onlyHomeGames && g.homeTeam != focusTeam) return false;
    if (_onlyAttendedGames && !recordedGameIds.contains(g.gameId)) return false;
    return true;
  }

  Widget _buildCalendarDayCell({
    required BuildContext context,
    required DateTime date,
    required int weekdayCol,
    required List<ScheduleModel> games,
    required bool isToday,
    required bool isSelected,
    required String focusTeam,
    required Color accent,
    required Map<String, TeamModel> nameToTeam,
    required Set<String> recordedGameIds,
  }) {
    final firstGame = games.isNotEmpty ? games.first : null;
    final hasMatchingGame = games.any(
      (g) => _matchesCalendarQuickFilter(g, focusTeam, recordedGameIds),
    );
    final isDimmed =
        (_onlyHomeGames || _onlyAttendedGames) &&
        firstGame != null &&
        !hasMatchingGame;
    final isFocusHome = firstGame != null && firstGame.homeTeam == focusTeam;
    final hasAttended = games.any((g) => recordedGameIds.contains(g.gameId));
    final focusTeamColor = nameToTeam[focusTeam]?.color ?? accent;
    final readableFocusColor = context.readableColor(focusTeamColor);
    final homeFillColor = Color.lerp(
      focusTeamColor,
      context.isDarkMode ? const Color(0xFF0F172A) : WHITE,
      0.24,
    )!;
    final isDarkHomeBg =
        isFocusHome && homeFillColor.computeLuminance() <= 0.50;
    final onHomeBg = isDarkHomeBg ? WHITE : const Color(0xFF0E1528);

    Color cellBg = Colors.transparent;
    BorderSide borderSide = BorderSide.none;
    if (isFocusHome) {
      cellBg = homeFillColor;
      borderSide = isSelected
          ? BorderSide(
              color: isDarkHomeBg ? WHITE : const Color(0xFF0E1528),
              width: 2.0,
            )
          : BorderSide(
              color: focusTeamColor.withValues(alpha: 0.65),
              width: 1.0,
            );
    } else if (isSelected) {
      cellBg = context.cardColor;
      borderSide = BorderSide(color: readableFocusColor, width: 1.8);
    } else if (firstGame != null) {
      cellBg = context.surfaceAltColor;
      borderSide = BorderSide(color: context.borderColor, width: 0.7);
    }

    Color numColor;
    if (isDarkHomeBg) {
      if (weekdayCol == 0) {
        numColor = const Color(0xFFFFD1DC);
      } else if (weekdayCol == 6) {
        numColor = const Color(0xFFBAE6FD);
      } else {
        numColor = onHomeBg;
      }
    } else {
      if (weekdayCol == 0) {
        numColor = const Color(0xFFFB7185);
      } else if (weekdayCol == 6) {
        numColor = const Color(0xFF3B82F6);
      } else {
        numColor = isFocusHome ? onHomeBg : context.textPrimary;
      }
    }

    // 상대팀 로고 및 약칭 (focusTeam 기준 반대편 팀)
    String oppLogo = '';
    String oppShortName = '';
    if (firstGame != null) {
      final isFocusAway = firstGame.awayTeam == focusTeam;
      final oppName = isFocusAway ? firstGame.homeTeam : firstGame.awayTeam;
      final oppTeam = nameToTeam[oppName];
      final oppCustom = isFocusAway
          ? firstGame.homeLogoPath
          : firstGame.awayLogoPath;
      oppLogo = (oppCustom != null && oppCustom.isNotEmpty)
          ? oppCustom
          : (oppTeam?.calenderLogo ?? '');
      oppShortName = (oppTeam?.symplename.trim().isNotEmpty ?? false)
          ? oppTeam!.symplename.trim()
          : oppName.trim();
    }

    Widget? statusPill;
    if (firstGame != null) {
      final meta = _parseGameStatus(
        context: context,
        s: firstGame,
        focusTeam: focusTeam,
        accent: accent,
      );
      String text;
      Color pillBg;
      Color pillFg;
      final focusIsTeam =
          firstGame.homeTeam == focusTeam || firstGame.awayTeam == focusTeam;
      final myScore = firstGame.homeTeam == focusTeam
          ? firstGame.homeScore
          : firstGame.awayScore;
      final oppScore = firstGame.homeTeam == focusTeam
          ? firstGame.awayScore
          : firstGame.homeScore;

      if (meta.isCancelled) {
        text = '취소';
        pillBg = const Color(0xFFEFF6FF);
        pillFg = const Color(0xFF2563EB);
      } else if (meta.isInPlay) {
        final ing = (firstGame.inning ?? '').trim();
        text = ing.isNotEmpty ? '●$ing' : 'LIVE';
        pillBg = const Color(0xFFFEE2E2);
        pillFg = const Color(0xFFDC2626);
      } else if (meta.isCompleted) {
        if (focusIsTeam) {
          final prefix = meta.focusWon ? 'W' : (meta.focusLost ? 'L' : 'D');
          text = '$prefix $myScore:$oppScore';
          pillBg = meta.focusWon
              ? const Color(0xFFECFDF5)
              : (meta.focusLost
                    ? const Color(0xFFFFF1F3)
                    : const Color(0xFFF1F5F9));
          pillFg = meta.focusWon
              ? const Color(0xFF047857)
              : (meta.focusLost
                    ? const Color(0xFFBE123C)
                    : const Color(0xFF475569));
        } else {
          text = '${firstGame.awayScore}:${firstGame.homeScore}';
          pillBg = const Color(0xFFF1F5F9);
          pillFg = const Color(0xFF475569);
        }
      } else {
        text = meta.timeStr;
        if (isDarkHomeBg) {
          pillBg = WHITE.withValues(alpha: 0.22);
          pillFg = WHITE;
        } else {
          pillBg = context.isDarkMode
              ? Colors.white.withValues(alpha: 0.08)
              : const Color(0xFFF1F5F9);
          pillFg = context.textSecondary;
        }
      }

      final hidePillContainer =
          !meta.isCancelled && !meta.isInPlay && !meta.isCompleted;
      statusPill = hidePillContainer
          ? FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                text,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 8.5,
                  fontWeight: FontWeight.w800,
                  color: pillFg,
                ),
              ),
            )
          : Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 3.5,
                vertical: 1.5,
              ),
              decoration: BoxDecoration(
                color: pillBg,
                borderRadius: BorderRadius.circular(5),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  text,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 8.5,
                    fontWeight: FontWeight.w800,
                    color: pillFg,
                  ),
                ),
              ),
            );
    }

    return GestureDetector(
      onTap: () => setState(() => _selectedDate = date),
      child: Opacity(
        opacity: isDimmed ? 0.28 : 1.0,
        child: Container(
          height: 76,
          margin: const EdgeInsets.symmetric(horizontal: 1.5),
          padding: const EdgeInsets.fromLTRB(2, 4, 2, 4),
          decoration: BoxDecoration(
            color: cellBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.fromBorderSide(borderSide),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: focusTeamColor.withValues(alpha: 0.34),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        width: 17,
                        height: 17,
                        alignment: Alignment.center,
                        decoration: isToday
                            ? BoxDecoration(
                                color: isDarkHomeBg ? WHITE : accent,
                                shape: BoxShape.circle,
                              )
                            : null,
                        child: Text(
                          '${date.day}',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: isToday
                                ? (isDarkHomeBg ? focusTeamColor : WHITE)
                                : numColor,
                          ),
                        ),
                      ),
                      if (hasAttended)
                        Container(
                          width: 6,
                          height: 6,
                          margin: const EdgeInsets.only(right: 2),
                          decoration: const BoxDecoration(
                            color: Color(0xFF10B981),
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  if (oppLogo.isNotEmpty)
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 22,
                          height: 20,
                          padding: EdgeInsets.all(isFocusHome ? 2.0 : 0.5),
                          decoration: isFocusHome
                              ? BoxDecoration(
                                  color: WHITE.withValues(alpha: 0.94),
                                  shape: BoxShape.circle,
                                )
                              : null,
                          child: Image.asset(
                            oppLogo,
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) => Icon(
                              Icons.sports_baseball_outlined,
                              size: 15,
                              color: isDarkHomeBg ? WHITE : context.textMuted,
                            ),
                          ),
                        ),
                        if (oppShortName.isNotEmpty) ...[
                          const SizedBox(height: 5),
                          Text(
                            oppShortName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 8.5,
                              fontWeight: FontWeight.w700,
                              height: 1.05,
                              color: isDarkHomeBg
                                  ? WHITE.withValues(alpha: 0.94)
                                  : context.textPrimary,
                            ),
                          ),
                        ],
                      ],
                    )
                  else
                    const SizedBox(height: 32),
                  statusPill ?? const SizedBox(height: 12),
                ],
              ),
              if (games.length > 1)
                Positioned(
                  right: 1,
                  top: 20,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 3,
                      vertical: 0.5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0E1528),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      '+${games.length - 1}',
                      style: const TextStyle(
                        fontSize: 7.5,
                        fontWeight: FontWeight.w800,
                        color: WHITE,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLegendDot(
    BuildContext context, {
    required Color color,
    required Color borderColor,
    required String label,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: borderColor),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: context.textMuted,
          ),
        ),
      ],
    );
  }

  Widget _buildSelectedDaySection({
    required BuildContext context,
    required DateTime selectedDate,
    required List<ScheduleModel> dayGames,
    required bool hasAnyMonthGames,
    required String focusTeam,
    required TeamModel selectedTeam,
    required TeamModel currentFilterTeam,
    required Map<String, TeamModel> nameToTeam,
    required Set<String> recordedGameIds,
    required Color accent,
  }) {
    const weekdays = ['월', '화', '수', '목', '금', '토', '일'];
    final wd = weekdays[selectedDate.weekday - 1];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Row(
            children: [
              Text(
                '${selectedDate.month}월 ${selectedDate.day}일 ($wd) 경기',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: context.textPrimary,
                ),
              ),
              const Spacer(),
              if (dayGames.length > 1)
                Text(
                  '더블헤더 ${dayGames.length}경기',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: accent,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        if (dayGames.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            decoration: BoxDecoration(
              color: context.cardColor,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: context.borderColor),
            ),
            child: Column(
              children: [
                Text(
                  hasAnyMonthGames
                      ? '이날은 예정된 경기가 없어요'
                      : '이번 달은 예정된 정규시즌 경기가 없어요',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: context.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'inning film 보관함에서 직관·데일리 추억을 꾸며보세요',
                  style: TextStyle(fontSize: 11.5, color: context.textMuted),
                ),
              ],
            ),
          )
        else
          ...dayGames.map((s) {
            final isAttended = recordedGameIds.contains(s.gameId);
            final meta = _parseGameStatus(
              context: context,
              s: s,
              focusTeam: focusTeam,
              accent: accent,
            );
            final isHome = s.homeTeam == focusTeam;
            final oppName = isHome ? s.awayTeam : s.homeTeam;
            final dateStr =
                '${s.dateTimeKst.year}.${s.dateTimeKst.month.toString().padLeft(2, '0')}.${s.dateTimeKst.day.toString().padLeft(2, '0')}';
            final myTeamModel = nameToTeam[focusTeam] ?? selectedTeam;
            final myS = meta.showScore
                ? '${isHome ? s.homeScore : s.awayScore}'
                : null;
            final oppS = meta.showScore
                ? '${isHome ? s.awayScore : s.homeScore}'
                : null;

            return Column(
              children: [
                _buildGameCard(
                  context: context,
                  s: s,
                  homeTeamModel: nameToTeam[s.homeTeam],
                  awayTeamModel: nameToTeam[s.awayTeam],
                  selectedTeam: selectedTeam,
                  currentFilterTeam: currentFilterTeam,
                  horizontalMargin: 0,
                  isAttended: isAttended,
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            if (isAttended) {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => IntutionRecordDetailPage(
                                    gameId: s.gameId,
                                  ),
                                ),
                              );
                            } else {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => IntutionRecordUploadPage(
                                    initialScanData: ScannedTicketData(
                                      matchedGame: s,
                                      gameDate: s.dateTimeKst,
                                    ),
                                  ),
                                ),
                              );
                            }
                          },
                          icon: Icon(
                            isAttended
                                ? Icons.check_circle_rounded
                                : Icons.edit_note_rounded,
                            size: 16,
                          ),
                          label: Text(
                            isAttended ? '직관기록 보러가기' : '이 경기 직관기록 쓰기',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isAttended
                                ? const Color(0xFFECFDF5)
                                : accent,
                            foregroundColor: isAttended
                                ? const Color(0xFF047857)
                                : WHITE,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 11),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                              side: isAttended
                                  ? const BorderSide(color: Color(0xFFA7F3D0))
                                  : BorderSide.none,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 2,
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => BaseballFourCutStudioPage(
                                  initialTeam: myTeamModel,
                                  opponentName: oppName,
                                  stadium: s.stadium,
                                  dateText: dateStr,
                                  myScore: myS,
                                  oppScore: oppS,
                                ),
                              ),
                            );
                          },
                          icon: const Icon(
                            Icons.photo_filter_outlined,
                            size: 15,
                          ),
                          label: const Text(
                            '네컷 찍기',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: context.textPrimary,
                            backgroundColor: context.cardColor,
                            side: BorderSide(color: context.borderColor),
                            padding: const EdgeInsets.symmetric(vertical: 11),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          }),
      ],
    );
  }

  _GameStatusMeta _parseGameStatus({
    required BuildContext context,
    required ScheduleModel s,
    required String focusTeam,
    required Color accent,
  }) {
    final statusUpper = s.status.toUpperCase();
    final isCancelled =
        s.status == '우천취소' ||
        statusUpper.startsWith('CANCELLED') ||
        statusUpper == 'PPD';
    final isInPlay =
        statusUpper.contains('MS-T') ||
        statusUpper.contains('SS-T') ||
        statusUpper.contains('IN_PLAY') ||
        statusUpper.contains('LIVE') ||
        statusUpper.contains('진행중');
    final isCompleted =
        s.status == '종료' ||
        statusUpper.startsWith('FINAL') ||
        statusUpper.contains('종료');
    final timeStr =
        '${s.dateTimeKst.hour.toString().padLeft(2, '0')}:${s.dateTimeKst.minute.toString().padLeft(2, '0')}';

    final isAwayWin = s.awayScore > s.homeScore;
    final isHomeWin = s.homeScore > s.awayScore;
    final focusWon =
        isCompleted &&
        ((s.homeTeam == focusTeam && isHomeWin) ||
            (s.awayTeam == focusTeam && isAwayWin));
    final focusLost =
        isCompleted &&
        ((s.homeTeam == focusTeam && isAwayWin) ||
            (s.awayTeam == focusTeam && isHomeWin));
    final focusDraw = isCompleted && s.homeScore == s.awayScore;

    late final String statusText;
    late final Color statusColor;
    if (isCancelled) {
      statusText = s.status == '우천취소' ? '우천취소' : '경기취소';
      statusColor = context.textMuted;
    } else if (isInPlay) {
      statusText = 'LIVE ${s.inning ?? ''}'.trim();
      statusColor = const Color(0xFFEF4444);
    } else if (isCompleted) {
      statusText = focusWon ? '종료 · 승' : '종료';
      statusColor = focusWon ? const Color(0xFF10B981) : context.textSecondary;
    } else {
      statusText = '경기 예정';
      statusColor = accent;
    }

    return _GameStatusMeta(
      isCancelled: isCancelled,
      isInPlay: isInPlay,
      isCompleted: isCompleted,
      showScore: isCompleted || isInPlay,
      isHomeWin: isHomeWin,
      isAwayWin: isAwayWin,
      focusWon: focusWon,
      focusLost: focusLost,
      focusDraw: focusDraw,
      timeStr: timeStr,
      statusText: statusText,
      statusColor: statusColor,
    );
  }

  Widget _buildScheduleList(TeamProvider teamProvider, TeamModel selectedTeam) {
    final nameToTeam = {
      for (final t in teamProvider.getTeam('team')) t.symplename: t,
    };
    final currentFilterTeam = _selectedFilterTeam ?? selectedTeam;
    final scheduleProvider = context.watch<ScheduleProvider>();
    final recordedGameIds = context
        .watch<IntutionRecordListProvider>()
        .allRecordedGameIds;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      scheduleProvider.updateDisplayItems(
        _currentMonth,
        currentFilterTeam.symplename == '전체'
            ? null
            : currentFilterTeam.symplename,
      );
    });

    final items = scheduleProvider.displayItems;
    final accent = context.readableColor(selectedTeam.color);

    if (!scheduleProvider.loaded) {
      return Center(child: CircularProgressIndicator(color: accent));
    }
    if (items.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.event_busy_rounded, size: 40, color: context.textMuted),
            const SizedBox(height: 8),
            Text(
              '해당 월 일정이 없습니다.',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: context.textSecondary,
              ),
            ),
          ],
        ),
      );
    }

    if (_pendingScrollDate != null) {
      final targetKey = _dateKey(_pendingScrollDate!);
      final index = scheduleProvider.getIndexForDate(targetKey);

      if (index >= 0) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          Future.delayed(const Duration(milliseconds: 100), () {
            if (_scrollController.hasClients) {
              final scrollTo = index * 200.0;
              final maxScroll = _scrollController.position.maxScrollExtent;
              _scrollController.animateTo(
                scrollTo.clamp(0.0, maxScroll),
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeInOut,
              );
              _pendingScrollDate = null;
            }
          });
        });
      } else {
        _pendingScrollDate = null;
      }
    }

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.only(bottom: 28),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];

        if (item.type == ScheduleItemType.header) {
          final dateParts = item.dateKey!.split('-');
          final year = int.parse(dateParts[0]);
          final month = int.parse(dateParts[1]);
          final day = int.parse(dateParts[2]);
          final date = DateTime(year, month, day);
          const weekdays = ['월', '화', '수', '목', '금', '토', '일'];
          final weekday = weekdays[date.weekday - 1];

          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: accent,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '$year년 $month월 $day일 ($weekday)',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: context.textPrimary,
                  ),
                ),
              ],
            ),
          );
        }

        final s = item.game!;
        return _buildGameCard(
          context: context,
          s: s,
          homeTeamModel: nameToTeam[s.homeTeam],
          awayTeamModel: nameToTeam[s.awayTeam],
          selectedTeam: selectedTeam,
          currentFilterTeam: currentFilterTeam,
          isAttended: recordedGameIds.contains(s.gameId),
        );
      },
    );
  }

  Widget _buildGameCard({
    required BuildContext context,
    required ScheduleModel s,
    required TeamModel? homeTeamModel,
    required TeamModel? awayTeamModel,
    required TeamModel selectedTeam,
    required TeamModel currentFilterTeam,
    double horizontalMargin = 16,
    bool isAttended = false,
  }) {
    final accent = context.readableColor(selectedTeam.color);
    final focusTeam = currentFilterTeam.symplename == '전체'
        ? selectedTeam.symplename
        : currentFilterTeam.symplename;
    final meta = _parseGameStatus(
      context: context,
      s: s,
      focusTeam: focusTeam,
      accent: accent,
    );
    final isCancelled = meta.isCancelled;
    final timeStr = meta.timeStr;
    final statusText = meta.statusText;
    final statusColor = meta.statusColor;
    final isAwayWin = meta.isAwayWin;
    final isHomeWin = meta.isHomeWin;
    final showScore = meta.showScore;
    final isHomeMatch = s.homeTeam == focusTeam || s.awayTeam == focusTeam;
    final isFocusHome = s.homeTeam == focusTeam;
    final focusTeamColor = isFocusHome
        ? (homeTeamModel?.color ?? selectedTeam.color)
        : (awayTeamModel?.color ?? selectedTeam.color);
    final homeBadgeFill = Color.lerp(
      focusTeamColor,
      context.isDarkMode ? const Color(0xFF0F172A) : WHITE,
      0.24,
    )!;
    final isDarkHomeChip =
        isFocusHome && homeBadgeFill.computeLuminance() <= 0.50;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: horizontalMargin, vertical: 6),
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: isFocusHome
              ? Color.alphaBlend(
                  focusTeamColor.withValues(
                    alpha: context.isDarkMode ? 0.20 : 0.08,
                  ),
                  context.cardColor,
                )
              : context.cardColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isFocusHome
                ? focusTeamColor.withValues(
                    alpha: context.isDarkMode ? 0.70 : 0.55,
                  )
                : context.borderColor,
            width: isFocusHome ? 1.4 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: BLACK.withValues(alpha: context.isDarkMode ? 0.22 : 0.05),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 상단: 시리즈명 + 상태 배지 + 경기 시간
            Row(
              children: [
                if (s.gameType.isNotEmpty) ...[
                  Text(
                    s.gameType,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: context.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 3.5,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(
                      alpha: context.isDarkMode ? 0.18 : 0.12,
                    ),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    statusText,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: statusColor,
                    ),
                  ),
                ),
                const Spacer(),
                if (isAttended)
                  Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2.5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFECFDF5),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      '직관 완료',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF047857),
                      ),
                    ),
                  ),
                Text(
                  timeStr,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: context.textMuted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // 중앙: 원정팀 - 스코어/VS - 홈팀
            Row(
              children: [
                Expanded(
                  child: _buildTeamColumn(
                    context: context,
                    teamName: s.awayTeam,
                    teamModel: awayTeamModel,
                    customLogoPath: s.awayLogoPath,
                    isWinner: showScore && isAwayWin,
                    accentColor: accent,
                  ),
                ),
                if (showScore) ...[
                  Text(
                    '${s.awayScore}',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      color: isAwayWin
                          ? context.textPrimary
                          : context.textMuted,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: context.surfaceAltColor,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'VS',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: context.textMuted,
                        ),
                      ),
                    ),
                  ),
                  Text(
                    '${s.homeScore}',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      color: isHomeWin
                          ? context.textPrimary
                          : context.textMuted,
                    ),
                  ),
                ] else
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: context.surfaceAltColor,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      isCancelled ? '취소' : 'VS',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: context.textMuted,
                      ),
                    ),
                  ),
                Expanded(
                  child: _buildTeamColumn(
                    context: context,
                    teamName: s.homeTeam,
                    teamModel: homeTeamModel,
                    customLogoPath: s.homeLogoPath,
                    isWinner: showScore && isHomeWin,
                    accentColor: accent,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // 하단: 구장 + 홈/원정 구분
            Container(
              padding: const EdgeInsets.only(top: 10),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: context.dividerColor, width: 1),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.location_on_outlined,
                    size: 14,
                    color: context.textMuted,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      s.stadium,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: context.textMuted,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (isHomeMatch)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3.5,
                      ),
                      decoration: BoxDecoration(
                        color: isFocusHome
                            ? homeBadgeFill
                            : context.surfaceAltColor,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        isFocusHome ? '홈 경기' : '원정 경기',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: isFocusHome
                              ? (isDarkHomeChip
                                    ? WHITE
                                    : const Color(0xFF0E1528))
                              : context.textSecondary,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTeamColumn({
    required BuildContext context,
    required String teamName,
    required TeamModel? teamModel,
    String? customLogoPath,
    required bool isWinner,
    required Color accentColor,
  }) {
    final effectiveLogo = (customLogoPath != null && customLogoPath.isNotEmpty)
        ? customLogoPath
        : (teamModel?.calenderLogo ?? '');
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: context.surfaceAltColor,
            border: Border.all(
              color: isWinner ? accentColor : context.borderColor,
              width: isWinner ? 2 : 1.2,
            ),
            boxShadow: isWinner
                ? [
                    BoxShadow(
                      color: accentColor.withValues(alpha: 0.22),
                      blurRadius: 8,
                    ),
                  ]
                : null,
          ),
          child: effectiveLogo.isNotEmpty
              ? Padding(
                  padding: const EdgeInsets.all(6),
                  child: Image.asset(effectiveLogo, fit: BoxFit.contain),
                )
              : Icon(Icons.sports_baseball, color: context.textMuted, size: 22),
        ),
        const SizedBox(height: 6),
        Text(
          teamName,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: isWinner ? FontWeight.w800 : FontWeight.w700,
            color: context.textPrimary,
          ),
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

class _WeekdayLabel extends StatelessWidget {
  final String text;
  final Color? color;
  const _WeekdayLabel(this.text, {this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: color ?? context.textMuted,
        ),
      ),
    );
  }
}
