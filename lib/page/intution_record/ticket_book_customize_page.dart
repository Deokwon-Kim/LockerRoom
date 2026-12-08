import 'dart:math' as math;

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/model/ticket_book_theme_config.dart';
import 'package:lockerroom/page/intution_record/widgets/binder_cover_artwork.dart';
import 'package:lockerroom/page/intution_record/widgets/jersey_back_stage_layer.dart';
import 'package:lockerroom/page/intution_record/widgets/ticket_book_stage_background.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:lockerroom/provider/ticket_book_provider.dart';
import 'package:provider/provider.dart';
import 'package:toastification/toastification.dart';

/// 스튜디오 도크형 티켓북 꾸미기 화면 (v2)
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
  late final TextEditingController _jerseyNameCtrl;
  late final TextEditingController _jerseyNumCtrl;
  late final TextEditingController _coverTitleCtrl;
  bool _isPreviewOpen = false;
  int _selectedTab = 0; // 0: 배경 테마, 1: 데코 레이어, 2: 표지 꾸미기

  static const List<({int? hex, String label})> _coverPresets = [
    (hex: null, label: '내 구단'),
    (hex: 0xFF1E293B, label: '네이비'),
    (hex: 0xFFB91C1C, label: '크림슨'),
    (hex: 0xFF047857, label: '포레스트'),
    (hex: 0xFF6D28D9, label: '퍼플'),
    (hex: 0xFFF8FAFC, label: '화이트'),
    (hex: 0xFF18181B, label: '차콜'),
    (hex: 0xFFB45309, label: '골드'),
  ];

  @override
  void initState() {
    super.initState();
    FirebaseAnalytics.instance.logScreenView(
      screenName: '직관기록_티켓북_꾸미기',
      screenClass: 'TicketBookCustomizePage',
    );
    _draft = context.read<TicketBookProvider>().themeConfig;
    _jerseyNameCtrl = TextEditingController(text: _draft.jerseyName ?? '');
    _jerseyNumCtrl = TextEditingController(text: _draft.jerseyNumber ?? '');
    _coverTitleCtrl = TextEditingController(text: _draft.coverTitle ?? '');
    _previewCoverCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 620),
    );
  }

  @override
  void dispose() {
    _jerseyNameCtrl.dispose();
    _jerseyNumCtrl.dispose();
    _coverTitleCtrl.dispose();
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

  void _resetDraft() {
    setState(() {
      _draft = const TicketBookThemeConfig();
      _jerseyNameCtrl.text = '';
      _jerseyNumCtrl.text = '';
      _coverTitleCtrl.text = '';
    });
  }

  Future<void> _saveAndClose() async {
    await context.read<TicketBookProvider>().updateThemeConfig(_draft);
    FirebaseAnalytics.instance.logEvent(
      name: 'ticket_book_theme_save',
      parameters: {
        'bg_theme': _draft.bgTheme.name,
        'is_jersey': _draft.isJerseyTheme ? 1 : 0,
        'mark_style': _draft.jerseyMarkStyle.name,
        'show_summary': _draft.showSummaryBar ? 1 : 0,
        'show_watermark': _draft.showWatermark ? 1 : 0,
        'show_stub': _draft.showStubDeco ? 1 : 0,
        'cover_texture': _draft.coverTexture.name,
        'cover_deco': _draft.coverDeco.name,
        'has_cover_title': (_draft.coverTitle?.trim().isNotEmpty ?? false)
            ? 1
            : 0,
      },
    );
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
    final isLightCover = _draft.isLightCover(coverColor);
    final darkCover = isLightCover
        ? const Color(0xFFE2E8F0)
        : (Color.lerp(coverColor, Colors.black, 0.45) ?? coverColor);
    final stadiumAsset = TicketBookThemeConfig.resolveStadiumAsset(
      team?.stadium,
    );
    final isDark = Theme.of(context).brightness == Brightness.dark;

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
          TextButton(
            onPressed: _resetDraft,
            style: TextButton.styleFrom(
              foregroundColor: context.textSecondary,
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            child: const Text(
              '초기화',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
          ),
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
          // 상단 실시간 프리뷰 스테이지
          Expanded(
            child: TicketBookStageBackground(
              config: _draft,
              teamColor: teamColor,
              teamName: team?.symplename,
              logoPath: team?.logoPath,
              stadiumName: team?.stadium,
              child: Column(
                children: [
                  if (_draft.showSummaryBar && !_draft.isJerseyTheme)
                    TicketBookSummaryBar(
                      ticketCount: widget.ticketCount,
                      stadiumCount: widget.stadiumCount,
                      winRateLabel: widget.winRateLabel,
                      teamColor: teamColor,
                    ),
                  Expanded(
                    child: Align(
                      alignment: (_draft.isJerseyTheme && !_isPreviewOpen)
                          ? Alignment.bottomCenter
                          : Alignment.center,
                      child: Padding(
                        padding: EdgeInsets.only(
                          bottom: (_draft.isJerseyTheme && !_isPreviewOpen)
                              ? 10
                              : 0,
                        ),
                        child: Transform.scale(
                          scale: (_draft.isJerseyTheme && !_isPreviewOpen)
                              ? 0.54
                              : 1.0,
                          alignment: Alignment.bottomCenter,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 24,
                                  ),
                                  child: AspectRatio(
                                    aspectRatio: 1.18,
                                    child: LayoutBuilder(
                                      builder: (context, constraints) {
                                        final w = constraints.maxWidth;
                                        return AnimatedBuilder(
                                          animation: _previewCoverCtrl,
                                          builder: (context, _) {
                                            final t = Curves.easeInOutCubic
                                                .transform(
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
                                                      onTap:
                                                          _togglePreviewCover,
                                                      child: _buildOpenSpreadPreview(
                                                        context: context,
                                                        teamName:
                                                            team?.symplename ??
                                                            'ILU',
                                                        logoPath:
                                                            team?.logoPath,
                                                        teamColor: teamColor,
                                                        isDark: isDark,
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
                                                        opacity: (1 - t * 1.1)
                                                            .clamp(0.0, 1.0),
                                                        child: Transform(
                                                          alignment: Alignment
                                                              .centerLeft,
                                                          transform:
                                                              Matrix4.identity()
                                                                ..setEntry(
                                                                  3,
                                                                  2,
                                                                  0.0012,
                                                                )
                                                                ..rotateY(
                                                                  -math.pi *
                                                                      0.94 *
                                                                      t,
                                                                ),
                                                          child: GestureDetector(
                                                            onTap:
                                                                _togglePreviewCover,
                                                            child: _buildClosedCoverPreview(
                                                              coverColor:
                                                                  coverColor,
                                                              darkCover:
                                                                  darkCover,
                                                              logoPath: team
                                                                  ?.logoPath,
                                                              teamName:
                                                                  team?.symplename ??
                                                                  'ILU',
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
                              const SizedBox(height: 10),
                              GestureDetector(
                                onTap: _togglePreviewCover,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? const Color(
                                            0xFF0F172A,
                                          ).withValues(alpha: 0.85)
                                        : Colors.white.withValues(alpha: 0.9),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: Colors.blueGrey.withValues(
                                        alpha: 0.25,
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        _isPreviewOpen
                                            ? Icons.menu_book_rounded
                                            : Icons.auto_stories_outlined,
                                        size: 14,
                                        color: teamColor,
                                      ),
                                      const SizedBox(width: 5),
                                      Text(
                                        _isPreviewOpen
                                            ? '표지 덮어서 보기'
                                            : '펼쳐서 내부 보기',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w800,
                                          color: context.textPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (_draft.showSummaryBar && _draft.isJerseyTheme) ...[
                    TicketBookSummaryBar(
                      ticketCount: widget.ticketCount,
                      stadiumCount: widget.stadiumCount,
                      winRateLabel: widget.winRateLabel,
                      teamColor: teamColor,
                      compact: true,
                    ),
                    const SizedBox(height: 4),
                  ],
                ],
              ),
            ),
          ),

          // 하단 스튜디오 도크 (3탭 전환)
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 20,
                  offset: const Offset(0, -6),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildDockTabs(teamColor, isDark),
                  const SizedBox(height: 12),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOutCubic,
                    child: switch (_selectedTab) {
                      0 => _buildBgThemePanel(
                        teamColor,
                        team?.symplename,
                        stadiumAsset,
                        isDark,
                      ),
                      1 => _buildDecoLayerPanel(teamColor),
                      _ => _buildCoverColorPanel(teamColor),
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildClosedCoverPreview({
    required Color coverColor,
    required Color darkCover,
    required String? logoPath,
    required String teamName,
  }) {
    final isLightCover = _draft.isLightCover(coverColor);
    final fg = isLightCover ? const Color(0xFF0F172A) : Colors.white;
    final subFg = isLightCover
        ? const Color(0xFF475569)
        : Colors.white.withValues(alpha: 0.78);
    final titleText =
        (_draft.coverTitle != null && _draft.coverTitle!.trim().isNotEmpty)
        ? _draft.coverTitle!.trim()
        : '직관 티켓북';

    return ClipRRect(
      borderRadius: const BorderRadius.horizontal(
        left: Radius.circular(6),
        right: Radius.circular(16),
      ),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [coverColor, darkCover],
          ),
          boxShadow: [
            BoxShadow(
              color: darkCover.withValues(alpha: 0.4),
              blurRadius: 18,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            BinderCoverArtworkOverlay(
              texture: _draft.coverTexture,
              deco: _draft.coverDeco,
              isLightCover: isLightCover,
            ),
            Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: isLightCover
                        ? const Color(0xFF131D36).withValues(alpha: 0.08)
                        : Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: isLightCover
                          ? const Color(0xFF131D36).withValues(alpha: 0.2)
                          : Colors.white.withValues(alpha: 0.28),
                    ),
                  ),
                  child: Text(
                    'TICKET BINDER',
                    style: TextStyle(
                      color: fg,
                      fontSize: 8.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
                Column(
                  children: [
                    Container(
                      width: 54,
                      height: 54,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFFD4AF37),
                          width: 2,
                        ),
                      ),
                      child: logoPath != null && logoPath.isNotEmpty
                          ? Image.asset(logoPath, fit: BoxFit.contain)
                          : Icon(
                              Icons.confirmation_number_outlined,
                              color: coverColor,
                            ),
                    ),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Text(
                        titleText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: fg,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$teamName · ${widget.ticketCount} TICKETS',
                      style: TextStyle(
                        color: subFg,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                Text(
                  '👆 탭해 미리보기',
                  style: TextStyle(
                    color: isLightCover
                        ? const Color(0xFFB45309)
                        : const Color(0xFFFFE49E),
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOpenSpreadPreview({
    required BuildContext context,
    required String teamName,
    required String? logoPath,
    required Color teamColor,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.all(7),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.16),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                children: [
                  Expanded(
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: Colors.blueGrey.withValues(alpha: 0.3),
                        ),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: isDark
                              ? [
                                  const Color(0xFF1E293B),
                                  const Color(0xFF0F172A),
                                ]
                              : [Colors.white, const Color(0xFFF1F5F9)],
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (logoPath != null && logoPath.isNotEmpty)
                            Image.asset(
                              logoPath,
                              width: 30,
                              height: 30,
                              fit: BoxFit.contain,
                            )
                          else
                            Icon(
                              Icons.confirmation_number_outlined,
                              color: teamColor,
                              size: 26,
                            ),
                          const SizedBox(height: 5),
                          Text(
                            teamName,
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 5),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'P.1 · 직관 기록',
                      style: TextStyle(
                        fontSize: 8.5,
                        fontWeight: FontWeight.w800,
                        color: Colors.grey,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(
            width: 12,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: List.generate(
                3,
                (_) => Container(
                  width: 10,
                  height: 5,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(99),
                    gradient: const LinearGradient(
                      colors: [Color(0xFFE2E8F0), Color(0xFF64748B)],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                children: [
                  Expanded(
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: teamColor.withValues(alpha: 0.55),
                          width: 1.2,
                        ),
                        color: teamColor.withValues(alpha: 0.05),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.confirmation_number_outlined,
                            color: teamColor,
                            size: 22,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'P.2 빈 슬롯',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: teamColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 5),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'P.2 · NEXT',
                      style: TextStyle(
                        fontSize: 8.5,
                        fontWeight: FontWeight.w800,
                        color: Colors.grey,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDockTabs(Color teamColor, bool isDark) {
    final tabs = [
      (idx: 0, icon: Icons.wallpaper_rounded, label: '배경 테마'),
      (idx: 1, icon: Icons.auto_awesome_outlined, label: '데코 레이어'),
      (idx: 2, icon: Icons.palette_outlined, label: '표지 꾸미기'),
    ];
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: context.bgColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: tabs.map((t) {
          final active = _selectedTab == t.idx;
          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _selectedTab = t.idx),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: active
                      ? Theme.of(context).cardColor
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: active
                      ? [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.06),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      t.icon,
                      size: 14,
                      color: active ? teamColor : context.textSecondary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      t.label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: active ? teamColor : context.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  void _selectJerseyTheme(String? teamName, Color teamColor) {
    final spec = JerseyTeamSpec.resolve(teamName, teamColor);
    final shouldPrefill =
        (_draft.jerseyName == null || _draft.jerseyName!.trim().isEmpty) &&
        (_draft.jerseyNumber == null || _draft.jerseyNumber!.trim().isEmpty);
    setState(() {
      if (shouldPrefill) {
        _jerseyNameCtrl.text = spec.defName;
        _jerseyNumCtrl.text = spec.defNum;
      }
      _draft = _draft.copyWith(
        bgTheme: _draft.bgTheme == TicketBookBgTheme.jerseyAway
            ? TicketBookBgTheme.jerseyAway
            : TicketBookBgTheme.jerseyHome,
        jerseyName: shouldPrefill ? spec.defName : _draft.jerseyName,
        jerseyNumber: shouldPrefill ? spec.defNum : _draft.jerseyNumber,
      );
    });
  }

  Widget _buildBgThemePanel(
    Color teamColor,
    String? teamName,
    String? stadiumAsset,
    bool isDark,
  ) {
    final spec = JerseyTeamSpec.resolve(teamName, teamColor);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 112,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              SizedBox(
                width: 82,
                child: _ThemeThumbnailCard(
                  label: '클린 기본',
                  selected: _draft.bgTheme == TicketBookBgTheme.clean,
                  accent: teamColor,
                  onTap: () => setState(
                    () => _draft = _draft.copyWith(
                      bgTheme: TicketBookBgTheme.clean,
                    ),
                  ),
                  preview: Container(
                    color: isDark
                        ? const Color(0xFF0F172A)
                        : const Color(0xFFF8FAFC),
                    child: Icon(
                      Icons.check_box_outline_blank_rounded,
                      color: Colors.grey.shade400,
                      size: 24,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 82,
                child: _ThemeThumbnailCard(
                  label: '야구장 잔디',
                  selected: _draft.bgTheme == TicketBookBgTheme.ground,
                  accent: teamColor,
                  onTap: () => setState(
                    () => _draft = _draft.copyWith(
                      bgTheme: TicketBookBgTheme.ground,
                    ),
                  ),
                  preview: Container(
                    color: isDark
                        ? const Color(0xFF081E14)
                        : const Color(0xFFDCEFE0),
                    child: const Icon(
                      Icons.sports_baseball_rounded,
                      color: Color(0xFF15803D),
                      size: 24,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 82,
                child: _ThemeThumbnailCard(
                  label: '구단 글로우',
                  selected: _draft.bgTheme == TicketBookBgTheme.glow,
                  accent: teamColor,
                  onTap: () => setState(
                    () => _draft = _draft.copyWith(
                      bgTheme: TicketBookBgTheme.glow,
                    ),
                  ),
                  preview: Container(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        colors: [
                          teamColor.withValues(alpha: 0.35),
                          isDark
                              ? const Color(0xFF0B1220)
                              : const Color(0xFFEEF2FF),
                        ],
                      ),
                    ),
                    child: Icon(
                      Icons.auto_awesome_rounded,
                      color: teamColor,
                      size: 24,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 82,
                child: _ThemeThumbnailCard(
                  label: '홈구장 사진',
                  selected: _draft.bgTheme == TicketBookBgTheme.stadium,
                  accent: teamColor,
                  onTap: () => setState(
                    () => _draft = _draft.copyWith(
                      bgTheme: TicketBookBgTheme.stadium,
                    ),
                  ),
                  preview: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (stadiumAsset != null)
                        Image.asset(stadiumAsset, fit: BoxFit.cover)
                      else
                        Container(color: teamColor.withValues(alpha: 0.3)),
                      Container(
                        color: Colors.black.withValues(alpha: 0.32),
                        child: const Icon(
                          Icons.stadium_rounded,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 82,
                child: _ThemeThumbnailCard(
                  label: '조명탑 야간',
                  selected: _draft.bgTheme == TicketBookBgTheme.nightLights,
                  accent: teamColor,
                  onTap: () => setState(
                    () => _draft = _draft.copyWith(
                      bgTheme: TicketBookBgTheme.nightLights,
                    ),
                  ),
                  preview: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(
                        'assets/images/stadium/night_lights.jpg',
                        fit: BoxFit.cover,
                      ),
                      Container(
                        color: Colors.black.withValues(alpha: 0.22),
                        child: const Icon(
                          Icons.nights_stay_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 82,
                child: _ThemeThumbnailCard(
                  label: '유니폼 등판',
                  selected: _draft.isJerseyTheme,
                  accent: teamColor,
                  onTap: () => _selectJerseyTheme(teamName, teamColor),
                  preview: Container(
                    color: _draft.bgTheme == TicketBookBgTheme.jerseyAway
                        ? spec.awayBase
                        : spec.homeBase,
                    child: Center(
                      child: Text(
                        spec.defNum,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: _draft.bgTheme == TicketBookBgTheme.jerseyAway
                              ? spec.aNumFill
                              : spec.hNumFill,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (_draft.isJerseyTheme) ...[
          const SizedBox(height: 12),
          _buildJerseyCustomizerPanel(teamColor, isDark),
        ],
      ],
    );
  }

  Widget _buildJerseyCustomizerPanel(Color teamColor, bool isDark) {
    final isAway = _draft.bgTheme == TicketBookBgTheme.jerseyAway;
    final segBg = isDark ? const Color(0xFF0B1120) : const Color(0xFFF1F5F9);
    final activeBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final activeTextColor = isDark ? Colors.white : teamColor;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: segBg,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(
                    () => _draft = _draft.copyWith(
                      bgTheme: TicketBookBgTheme.jerseyHome,
                    ),
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: !isAway ? activeBg : Colors.transparent,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '홈 등판',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: !isAway
                            ? activeTextColor
                            : context.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(
                    () => _draft = _draft.copyWith(
                      bgTheme: TicketBookBgTheme.jerseyAway,
                    ),
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: isAway ? activeBg : Colors.transparent,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '원정 등판',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: isAway ? activeTextColor : context.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              flex: 16,
              child: TextField(
                controller: _jerseyNameCtrl,
                maxLength: 10,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: context.textPrimary,
                ),
                decoration: InputDecoration(
                  labelText: '마킹 이름 (한글·영문)',
                  hintText: '예: 류 현 진, YANG',
                  counterText: '',
                  isDense: true,
                  filled: true,
                  fillColor: segBg,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(11),
                    borderSide: BorderSide(color: context.borderColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(11),
                    borderSide: BorderSide(color: context.borderColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(11),
                    borderSide: BorderSide(color: teamColor, width: 1.5),
                  ),
                ),
                onChanged: (v) =>
                    setState(() => _draft = _draft.copyWith(jerseyName: v)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 10,
              child: TextField(
                controller: _jerseyNumCtrl,
                maxLength: 2,
                keyboardType: TextInputType.number,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: context.textPrimary,
                ),
                decoration: InputDecoration(
                  labelText: '등번호',
                  hintText: '00~99',
                  counterText: '',
                  isDense: true,
                  filled: true,
                  fillColor: segBg,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(11),
                    borderSide: BorderSide(color: context.borderColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(11),
                    borderSide: BorderSide(color: context.borderColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(11),
                    borderSide: BorderSide(color: teamColor, width: 1.5),
                  ),
                ),
                onChanged: (v) =>
                    setState(() => _draft = _draft.copyWith(jerseyNumber: v)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              Text(
                '마킹 컬러:',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: context.textSecondary,
                ),
              ),
              const SizedBox(width: 6),
              for (final preset in const [
                (style: JerseyMarkStyle.auto, label: '✨ 구단 실제 마킹'),
                (style: JerseyMarkStyle.gold, label: '🏆 우승 골드'),
                (style: JerseyMarkStyle.retro, label: '🔥 레트로 레드'),
                (style: JerseyMarkStyle.mono, label: '🖤 모노 블랙'),
              ]) ...[
                _buildMarkStyleChip(
                  label: preset.label,
                  selected: _draft.jerseyMarkStyle == preset.style,
                  teamColor: teamColor,
                  isDark: isDark,
                  onTap: () => setState(
                    () =>
                        _draft = _draft.copyWith(jerseyMarkStyle: preset.style),
                  ),
                ),
                const SizedBox(width: 6),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMarkStyleChip({
    required String label,
    required bool selected,
    required Color teamColor,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    final bg = selected
        ? (isDark ? teamColor : Colors.white)
        : (isDark ? const Color(0xFF0B1120) : const Color(0xFFF1F5F9));
    final fg = selected
        ? (isDark ? Colors.white : teamColor)
        : context.textPrimary;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? teamColor : context.borderColor,
            width: selected ? 1.4 : 1.0,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w700,
            color: fg,
          ),
        ),
      ),
    );
  }

  Widget _buildDecoLayerPanel(Color teamColor) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _LayerToggleTile(
          icon: Icons.bar_chart_rounded,
          title: '수집 요약 바',
          subtitle: '하단 수집 장수·방문 구장·직관 승률 표시',
          value: _draft.showSummaryBar,
          accent: teamColor,
          onTap: () => setState(
            () => _draft = _draft.copyWith(
              showSummaryBar: !_draft.showSummaryBar,
            ),
          ),
        ),
        const SizedBox(height: 8),
        _LayerToggleTile(
          icon: Icons.shield_outlined,
          title: '구단 워터마크',
          subtitle: '배경 모서리 은은한 응원팀 엠블럼',
          value: _draft.showWatermark,
          accent: teamColor,
          onTap: () => setState(
            () =>
                _draft = _draft.copyWith(showWatermark: !_draft.showWatermark),
          ),
        ),
        const SizedBox(height: 8),
        _LayerToggleTile(
          icon: Icons.confirmation_number_outlined,
          title: '티켓 스텁 데코',
          subtitle: '배경 좌측 감성 스탬프 스티커 레이어',
          value: _draft.showStubDeco,
          accent: teamColor,
          onTap: () => setState(
            () => _draft = _draft.copyWith(showStubDeco: !_draft.showStubDeco),
          ),
        ),
      ],
    );
  }

  Widget _buildCoverColorPanel(Color teamColor) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fieldBg = isDark ? const Color(0xFF0B1120) : const Color(0xFFF1F5F9);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
            Text(
              '표지 컬러 (8종)',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: context.textSecondary,
              ),
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: 66,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _coverPresets.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (context, idx) {
                  final preset = _coverPresets[idx];
                  final color = preset.hex == null
                      ? teamColor
                      : Color(preset.hex!);
                  final isSelected = _draft.coverColorValue == preset.hex;
                  final isLight = _draft.isLightCover(color);
                  return GestureDetector(
                    onTap: () => setState(() {
                      _draft = preset.hex == null
                          ? _draft.copyWith(clearCoverColor: true)
                          : _draft.copyWith(coverColorValue: preset.hex);
                    }),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          width: isSelected ? 40 : 36,
                          height: isSelected ? 40 : 36,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                color,
                                isLight
                                    ? const Color(0xFFE2E8F0)
                                    : (Color.lerp(color, Colors.black, 0.45) ??
                                          color),
                              ],
                            ),
                            border: Border.all(
                              color: isSelected
                                  ? context.textPrimary
                                  : (isLight
                                        ? context.borderColor
                                        : Colors.transparent),
                              width: isSelected ? 2.4 : 1.0,
                            ),
                          ),
                          child: isSelected
                              ? Icon(
                                  Icons.check_rounded,
                                  color: isLight
                                      ? const Color(0xFF0F172A)
                                      : Colors.white,
                                  size: 18,
                                )
                              : null,
                        ),
                        const SizedBox(height: 5),
                        Text(
                          preset.label,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: isSelected
                                ? FontWeight.w800
                                : FontWeight.w600,
                            color: isSelected
                                ? context.textPrimary
                                : context.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
            Text(
              '소재 질감',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: context.textSecondary,
              ),
            ),
            const SizedBox(height: 6),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final item in const [
                    (tex: BinderCoverTexture.classic, label: '클래식 레더'),
                    (tex: BinderCoverTexture.pinstripe, label: '핀스트라이프'),
                    (tex: BinderCoverTexture.quilted, label: '다이아 퀼팅'),
                    (tex: BinderCoverTexture.metallic, label: '메탈릭 포일'),
                  ]) ...[
                    _buildMarkStyleChip(
                      label: item.label,
                      selected: _draft.coverTexture == item.tex,
                      teamColor: teamColor,
                      isDark: isDark,
                      onTap: () => setState(
                        () => _draft = _draft.copyWith(coverTexture: item.tex),
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(
              '모서리 · 장식',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: context.textSecondary,
              ),
            ),
            const SizedBox(height: 6),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final item in const [
                    (deco: BinderCoverDeco.none, label: '기본'),
                    (deco: BinderCoverDeco.goldBracket, label: '골드 브래킷'),
                    (deco: BinderCoverDeco.stitch, label: '야구 스티치'),
                    (deco: BinderCoverDeco.stamp, label: '2026 스탬프'),
                  ]) ...[
                    _buildMarkStyleChip(
                      label: item.label,
                      selected: _draft.coverDeco == item.deco,
                      teamColor: teamColor,
                      isDark: isDark,
                      onTap: () => setState(
                        () => _draft = _draft.copyWith(coverDeco: item.deco),
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _coverTitleCtrl,
              maxLength: 14,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: context.textPrimary,
              ),
              decoration: InputDecoration(
                labelText: '표지 문구 (최대 14자)',
                hintText: '예: 2026 가을야구, MY ARCHIVE',
                counterText: '',
                isDense: true,
                filled: true,
                fillColor: fieldBg,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(11),
                  borderSide: BorderSide(color: context.borderColor),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(11),
                  borderSide: BorderSide(color: context.borderColor),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(11),
                  borderSide: BorderSide(color: teamColor, width: 1.5),
                ),
              ),
              onChanged: (v) =>
                  setState(() => _draft = _draft.copyWith(coverTitle: v)),
            ),
            const SizedBox(height: 6),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final presetTitle in const [
                    '직관 티켓북',
                    '2026 시즌북',
                    '가을야구 킵',
                    'MY ARCHIVE',
                  ]) ...[
                    _buildMarkStyleChip(
                      label: presetTitle,
                      selected: _draft.coverTitle == presetTitle,
                      teamColor: teamColor,
                      isDark: isDark,
                      onTap: () => setState(() {
                        _coverTitleCtrl.text = presetTitle;
                        _draft = _draft.copyWith(coverTitle: presetTitle);
                      }),
                    ),
                    const SizedBox(width: 6),
                  ],
                ],
              ),
            ),
      ],
    );
  }
}

class _ThemeThumbnailCard extends StatelessWidget {
  final String label;
  final bool selected;
  final Color accent;
  final Widget preview;
  final VoidCallback onTap;

  const _ThemeThumbnailCard({
    required this.label,
    required this.selected,
    required this.accent,
    required this.preview,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: selected ? accent.withValues(alpha: 0.08) : context.bgColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? accent : Colors.grey.withValues(alpha: 0.22),
            width: selected ? 1.8 : 1.1,
          ),
        ),
        child: Column(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(9),
                child: SizedBox(width: double.infinity, child: preview),
              ),
            ),
            const SizedBox(height: 7),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: selected ? accent : context.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LayerToggleTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final Color accent;
  final VoidCallback onTap;

  const _LayerToggleTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: context.bgColor,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
            color: value
                ? accent.withValues(alpha: 0.35)
                : Colors.grey.withValues(alpha: 0.2),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(icon, size: 16, color: accent),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      color: context.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Switch.adaptive(
              value: value,
              activeTrackColor: accent,
              onChanged: (_) => onTap(),
            ),
          ],
        ),
      ),
    );
  }
}
