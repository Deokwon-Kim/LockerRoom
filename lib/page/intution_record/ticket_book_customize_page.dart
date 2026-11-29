import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/model/ticket_book_theme_config.dart';
import 'package:lockerroom/page/intution_record/widgets/ticket_book_stage_background.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:lockerroom/provider/ticket_book_provider.dart';
import 'package:provider/provider.dart';
import 'package:toastification/toastification.dart';

/// 네컷스튜디오 스타일 티켓북 꾸미기 화면
class TicketBookCustomizePage extends StatefulWidget {
  final int ticketCount;
  final int stadiumCount;
  final String winRateLabel;

  const TicketBookCustomizePage({
    super.key,
    required this.ticketCount,
    required this.stadiumCount,
    required this.winRateLabel,
  });

  @override
  State<TicketBookCustomizePage> createState() =>
      _TicketBookCustomizePageState();
}

class _TicketBookCustomizePageState extends State<TicketBookCustomizePage>
    with SingleTickerProviderStateMixin {
  late TicketBookThemeConfig _draft;
  late final AnimationController _previewCoverCtrl;
  bool _isPreviewOpen = false;

  static const List<int?> _coverPresets = [
    null, // 내 구단 컬러
    0xFF1E293B,
    0xFFB91C1C,
    0xFF047857,
    0xFF6D28D9,
  ];

  @override
  void initState() {
    super.initState();
    _draft = context.read<TicketBookProvider>().themeConfig;
    _previewCoverCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 620),
    );
  }

  @override
  void dispose() {
    _previewCoverCtrl.dispose();
    super.dispose();
  }

  void _togglePreviewCover() {
    setState(() => _isPreviewOpen = !_isPreviewOpen);
    if (_isPreviewOpen) {
      _previewCoverCtrl.forward();
    } else {
      _previewCoverCtrl.reverse();
    }
  }

  Future<void> _saveAndClose() async {
    await context.read<TicketBookProvider>().updateThemeConfig(_draft);
    if (!mounted) return;
    toastification.show(
      context: context,
      type: ToastificationType.success,
      title: const Text('티켓북 꾸미기가 적용되었습니다!'),
      autoCloseDuration: const Duration(seconds: 2),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final team = context.watch<TeamProvider>().selectedTeam;
    final teamColor = team?.color ?? const Color(0xFF074CA1);
    final coverColor = _draft.resolveCoverColor(teamColor);
    final darkCover = Color.lerp(coverColor, Colors.black, 0.45) ?? coverColor;

    return Scaffold(
      backgroundColor: context.bgColor,
      appBar: AppBar(
        backgroundColor: context.bgColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        title: Text(
          '티켓북 꾸미기',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: context.textPrimary,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton(
              onPressed: _saveAndClose,
              style: TextButton.styleFrom(
                backgroundColor: teamColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              child: const Text(
                '적용하기',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // 상단 실시간 프리뷰
          Expanded(
            child: TicketBookStageBackground(
              config: _draft,
              teamColor: teamColor,
              logoPath: team?.logoPath,
              child: Column(
                children: [
                  if (_draft.showSummaryBar)
                    TicketBookSummaryBar(
                      ticketCount: widget.ticketCount,
                      stadiumCount: widget.stadiumCount,
                      winRateLabel: widget.winRateLabel,
                      teamColor: teamColor,
                    ),
                  Expanded(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: AspectRatio(
                          aspectRatio: 1.15,
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              final w = constraints.maxWidth;
                              return AnimatedBuilder(
                                animation: _previewCoverCtrl,
                                builder: (context, _) {
                                  final t = Curves.easeInOutCubic.transform(
                                    _previewCoverCtrl.value,
                                  );
                                  final shiftX = -w * 0.25 * (1 - t);
                                  return Transform.translate(
                                    offset: Offset(shiftX, 0),
                                    child: Stack(
                                      clipBehavior: Clip.none,
                                      children: [
                                        Opacity(
                                          opacity: t.clamp(0.0, 1.0),
                                          child: GestureDetector(
                                            onTap: _togglePreviewCover,
                                            child: Container(
                                              padding: const EdgeInsets.all(6),
                                              decoration: BoxDecoration(
                                                color:
                                                    Theme.of(
                                                          context,
                                                        ).brightness ==
                                                        Brightness.dark
                                                    ? const Color(0xFF1E293B)
                                                    : const Color(0xFFE2E8F0),
                                                borderRadius:
                                                    BorderRadius.circular(14),
                                              ),
                                              child: Row(
                                                children: [
                                                  Expanded(
                                                    child: Container(
                                                      decoration: BoxDecoration(
                                                        color: Theme.of(
                                                          context,
                                                        ).cardColor,
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              8,
                                                            ),
                                                      ),
                                                      child: const Center(
                                                        child: Text(
                                                          'P.1\n탭해 덮기',
                                                          textAlign:
                                                              TextAlign.center,
                                                          style: TextStyle(
                                                            fontSize: 11,
                                                            fontWeight:
                                                                FontWeight.w800,
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 10),
                                                  Expanded(
                                                    child: Container(
                                                      decoration: BoxDecoration(
                                                        color: Theme.of(
                                                          context,
                                                        ).cardColor,
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              8,
                                                            ),
                                                      ),
                                                      child: const Center(
                                                        child: Text(
                                                          'P.2',
                                                          style: TextStyle(
                                                            fontSize: 11,
                                                            fontWeight:
                                                                FontWeight.w800,
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                        if (t < 0.98)
                                          Positioned(
                                            top: 0,
                                            bottom: 0,
                                            right: 0,
                                            width: w * 0.5,
                                            child: Opacity(
                                              opacity: (1 - t * 1.1).clamp(
                                                0.0,
                                                1.0,
                                              ),
                                              child: Transform(
                                                alignment: Alignment.centerLeft,
                                                transform: Matrix4.identity()
                                                  ..setEntry(3, 2, 0.0012)
                                                  ..rotateY(
                                                    -math.pi * 0.96 * t,
                                                  ),
                                                child: GestureDetector(
                                                  onTap: _togglePreviewCover,
                                                  child: Container(
                                                    padding:
                                                        const EdgeInsets.all(
                                                          14,
                                                        ),
                                                    decoration: BoxDecoration(
                                                      borderRadius:
                                                          const BorderRadius.horizontal(
                                                            left:
                                                                Radius.circular(
                                                                  6,
                                                                ),
                                                            right:
                                                                Radius.circular(
                                                                  16,
                                                                ),
                                                          ),
                                                      gradient: LinearGradient(
                                                        begin:
                                                            Alignment.topLeft,
                                                        end: Alignment
                                                            .bottomRight,
                                                        colors: [
                                                          coverColor,
                                                          darkCover,
                                                        ],
                                                      ),
                                                      boxShadow: [
                                                        BoxShadow(
                                                          color: darkCover
                                                              .withValues(
                                                                alpha: 0.4,
                                                              ),
                                                          blurRadius: 16,
                                                          offset: const Offset(
                                                            0,
                                                            8,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                    child: Column(
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .spaceBetween,
                                                      children: [
                                                        const Text(
                                                          'TICKET BINDER',
                                                          style: TextStyle(
                                                            color:
                                                                Colors.white70,
                                                            fontSize: 8.5,
                                                            fontWeight:
                                                                FontWeight.w800,
                                                          ),
                                                        ),
                                                        Container(
                                                          width: 52,
                                                          height: 52,
                                                          padding:
                                                              const EdgeInsets.all(
                                                                8,
                                                              ),
                                                          decoration: BoxDecoration(
                                                            color: Colors.white,
                                                            shape:
                                                                BoxShape.circle,
                                                            border: Border.all(
                                                              color:
                                                                  const Color(
                                                                    0xFFD4AF37,
                                                                  ),
                                                              width: 2,
                                                            ),
                                                          ),
                                                          child:
                                                              team?.logoPath !=
                                                                  null
                                                              ? Image.asset(
                                                                  team!
                                                                      .logoPath,
                                                                  fit: BoxFit
                                                                      .contain,
                                                                )
                                                              : Icon(
                                                                  Icons
                                                                      .confirmation_number_outlined,
                                                                  color:
                                                                      coverColor,
                                                                ),
                                                        ),
                                                        const Text(
                                                          '👆 탭해 미리보기',
                                                          style: TextStyle(
                                                            color: Color(
                                                              0xFFFFE49E,
                                                            ),
                                                            fontSize: 10,
                                                            fontWeight:
                                                                FontWeight.w800,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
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
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 하단 꾸미기 패널
          Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 26),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              border: Border(
                top: BorderSide(color: Colors.grey.withValues(alpha: 0.18)),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '1. 배경 테마 (택 1)',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _OptionChip(
                        label: '클린 기본',
                        selected: _draft.bgTheme == TicketBookBgTheme.clean,
                        accent: teamColor,
                        onTap: () => setState(
                          () => _draft = _draft.copyWith(
                            bgTheme: TicketBookBgTheme.clean,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _OptionChip(
                        label: '⚾ 야구장 그라운드',
                        selected: _draft.bgTheme == TicketBookBgTheme.ground,
                        accent: teamColor,
                        onTap: () => setState(
                          () => _draft = _draft.copyWith(
                            bgTheme: TicketBookBgTheme.ground,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _OptionChip(
                        label: '✨ 구단 글로우+실밥',
                        selected: _draft.bgTheme == TicketBookBgTheme.glow,
                        accent: teamColor,
                        onTap: () => setState(
                          () => _draft = _draft.copyWith(
                            bgTheme: TicketBookBgTheme.glow,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  '2. 추가 레이어 꾸미기 (복수 선택)',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _OptionChip(
                        label: '📊 수집 요약 바',
                        selected: _draft.showSummaryBar,
                        accent: teamColor,
                        onTap: () => setState(
                          () => _draft = _draft.copyWith(
                            showSummaryBar: !_draft.showSummaryBar,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _OptionChip(
                        label: '🦁 구단 워터마크',
                        selected: _draft.showWatermark,
                        accent: teamColor,
                        onTap: () => setState(
                          () => _draft = _draft.copyWith(
                            showWatermark: !_draft.showWatermark,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _OptionChip(
                        label: '🎟️ 티켓 스텁 데코',
                        selected: _draft.showStubDeco,
                        accent: teamColor,
                        onTap: () => setState(
                          () => _draft = _draft.copyWith(
                            showStubDeco: !_draft.showStubDeco,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  '3. 바인더 표지 컬러',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: _coverPresets.map((hex) {
                    final color = hex == null ? teamColor : Color(hex);
                    final isSelected = _draft.coverColorValue == hex;
                    return Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: GestureDetector(
                        onTap: () => setState(() {
                          _draft = hex == null
                              ? _draft.copyWith(clearCoverColor: true)
                              : _draft.copyWith(coverColorValue: hex);
                        }),
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                color,
                                Color.lerp(color, Colors.black, 0.45) ?? color,
                              ],
                            ),
                            border: Border.all(
                              color: isSelected
                                  ? context.textPrimary
                                  : Colors.transparent,
                              width: 2.5,
                            ),
                          ),
                          child: isSelected
                              ? const Icon(
                                  Icons.check,
                                  color: Colors.white,
                                  size: 16,
                                )
                              : null,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OptionChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  const _OptionChip({
    required this.label,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? accent.withValues(alpha: 0.14) : context.bgColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? accent : Colors.grey.withValues(alpha: 0.28),
            width: 1.4,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: selected ? accent : context.textPrimary,
          ),
        ),
      ),
    );
  }
}
