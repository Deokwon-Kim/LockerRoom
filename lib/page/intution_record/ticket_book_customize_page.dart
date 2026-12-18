import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/model/dakku_layer_model.dart';
import 'package:lockerroom/model/ticket_book_theme_config.dart';
import 'package:lockerroom/page/intution_record/widgets/baseball_memo_sheet_widget.dart';
import 'package:lockerroom/page/intution_record/widgets/binder_cover_artwork.dart';
import 'package:lockerroom/page/intution_record/widgets/dakku_sticker_widget.dart';
import 'package:lockerroom/page/intution_record/widgets/jersey_back_stage_layer.dart';
import 'package:lockerroom/page/intution_record/widgets/ticket_book_stage_background.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:lockerroom/provider/ticket_book_provider.dart';
import 'package:lockerroom/services/daily_routine_service.dart';
import 'package:lockerroom/services/dev_analytics_service.dart';
import 'package:lockerroom/services/rewarded_ad_service.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:toastification/toastification.dart';

/// 스튜디오 도크형 티켓북 꾸미기 화면 (v2)
class TicketBookCustomizePage extends StatefulWidget {
  final int ticketCount;
  final int stadiumCount;
  final String winRateLabel;
  final bool initialPhotoMode;

  const TicketBookCustomizePage({
    super.key,
    required this.ticketCount,
    required this.stadiumCount,
    required this.winRateLabel,
    this.initialPhotoMode = false,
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
  late final TextEditingController _photoCaptionCtrl;
  final ImagePicker _picker = ImagePicker();
  bool _isPreviewOpen = false;
  int _selectedTab = 0; // 0: 배경 테마, 1: 데코 레이어, 2: 표지 꾸미기, 3: 포토 데코
  int _coverSubTab = 0; // 0: 디자인, 1: 컬러·질감, 2: 장식·문구
  String? _selectedDakkuLayerId;
  int _dakkuCategoryIdx = 0; // 0: 야구어록, 1: 구장푸드, 2: 실밥마테, 3: 야구떡메
  String _foodStadiumFilter = '전체';

  static const List<String> _photoStickers = [
    '',
    '🧚‍♀️ 승요 등판',
    '🍗 직관 먹방',
    '💖 최애 앓이',
    '📸 포카 인증',
    '🩹 졌잘싸',
    '⚾ 오늘도 출근',
  ];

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
    final tbProvider = context.read<TicketBookProvider>();
    _draft = widget.initialPhotoMode
        ? tbProvider.activePhotoThemeConfig
        : tbProvider.themeConfig;
    _jerseyNameCtrl = TextEditingController(text: _draft.jerseyName ?? '');
    _jerseyNumCtrl = TextEditingController(text: _draft.jerseyNumber ?? '');
    _coverTitleCtrl = TextEditingController(text: _draft.coverTitle ?? '');
    _photoCaptionCtrl = TextEditingController(text: _draft.photoCaption);
    _previewCoverCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 620),
    );
    if (widget.initialPhotoMode) {
      _selectedTab = 0;
      _isPreviewOpen = true;
      _previewCoverCtrl.value = 1.0;
    }
  }

  @override
  void dispose() {
    _jerseyNameCtrl.dispose();
    _jerseyNumCtrl.dispose();
    _coverTitleCtrl.dispose();
    _photoCaptionCtrl.dispose();
    _previewCoverCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhotoDiyBg() async {
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 92,
        maxWidth: 2048,
      );
      if (picked == null) return;
      final docsDir = await getApplicationDocumentsDirectory();
      final bgDir = Directory('${docsDir.path}/photobook_diy_bg');
      if (!bgDir.existsSync()) {
        bgDir.createSync(recursive: true);
      }
      final savedPath =
          '${bgDir.path}/pb_diy_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final copied = await File(picked.path).copy(savedPath);
      if (!mounted) return;
      setState(() {
        _draft = _draft.copyWith(
          photoSlotStyle: PhotoSlotStyle.diyPhoto,
          photoDiyBgPath: copied.path,
        );
      });
    } catch (_) {}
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
      _photoCaptionCtrl.text = '';
    });
  }

  Future<void> _saveAndClose() async {
    final tbProvider = context.read<TicketBookProvider>();
    final hasProDakku = _draft.photoDakkuLayers.any((l) => l.isPro);
    final hasProMemo = _draft.baseballMemo?.type.isPro ?? false;
    final needsPro =
        !tbProvider.isPro &&
        widget.initialPhotoMode &&
        (_draft.photoPageLayout.isPro ||
            _draft.photoSlotStyle.isPro ||
            hasProDakku ||
            hasProMemo);
    if (needsPro) {
      if (await DailyRoutineService.instance.consumeSpecialFreePass()) {
        if (mounted) {
          toastification.show(
            context: context,
            type: ToastificationType.success,
            title: const Text('✨ SPECIAL 프리패스로 무료 저장했어요!'),
          );
        }
      } else {
        if (!mounted) return;
        final unlockByAd = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            title: const Text(
              '✨ 스페셜 꾸미기 무료 열기',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17),
            ),
            content: const Text(
              '선택하신 레이아웃 또는 야구 다꾸(푸드·어록·다이어리)에 스페셜 요소가 포함되어 있어요!\n\n정식 멤버십 오픈 전까지, 짧은 광고 1편만 보시면 결제 없이 무료로 저장할 수 있어요.',
              style: TextStyle(fontSize: 13.5, height: 1.45),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('취소'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('🎬 광고 보고 무료로 쓰기'),
              ),
            ],
          ),
        );
        if (unlockByAd != true || !mounted) return;
        final rewarded = await RewardedAdService.instance.showRewardedAd();
        if (!mounted) return;
        if (!rewarded) {
          toastification.show(
            context: context,
            type: ToastificationType.info,
            title: const Text('광고를 불러오지 못했습니다'),
            description: const Text('잠시 후 다시 시도해주세요.'),
            autoCloseDuration: const Duration(seconds: 2),
          );
          return;
        }
      }
    }
    await tbProvider.updateThemeConfig(
      _draft,
      forPhotoBook: widget.initialPhotoMode,
    );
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
    DevAnalyticsService.instance.logUsage(
      category: 'photobook',
      key: '${_draft.photoPageLayout.name}_${_draft.photoSlotStyle.name}',
      label: '${_draft.photoPageLayout.label} · ${_draft.photoSlotStyle.label}',
    );
    if (!mounted) return;
    toastification.show(
      context: context,
      type: ToastificationType.success,
      title: Text(
        widget.initialPhotoMode ? '포토북 꾸미기가 적용되었습니다!' : '티켓북 꾸미기가 적용되었습니다!',
      ),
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
          widget.initialPhotoMode ? '포토북 꾸미기' : '티켓북 꾸미기',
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
          // 상단 실시간 프리뷰 스테이지 (고정 비율)
          Expanded(
            flex: 10,
            child: TicketBookStageBackground(
              config: _draft,
              teamColor: teamColor,
              teamName: team?.symplename,
              logoPath: team?.logoPath,
              stadiumName: team?.stadium,
              child: Column(
                children: [
                  Expanded(
                    child: Align(
                      alignment: (_draft.isJerseyTheme && !_isPreviewOpen)
                          ? Alignment.bottomCenter
                          : Alignment.center,
                      child: Padding(
                        padding: EdgeInsets.only(
                          bottom: (_draft.isJerseyTheme && !_isPreviewOpen)
                              ? 4
                              : 0,
                        ),
                        child: Transform.scale(
                          scale: (_draft.isJerseyTheme && !_isPreviewOpen)
                              ? 0.90
                              : 1.0,
                          alignment: Alignment.bottomCenter,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  child: Builder(
                                    builder: (context) {
                                      final isWide4x2 = !widget.initialPhotoMode;
                                      return AspectRatio(
                                        aspectRatio: isWide4x2 ? 1.06 : 1.18,
                                        child: LayoutBuilder(
                                          builder: (context, constraints) {
                                            final w = constraints.maxWidth;
                                            final closedWidth =
                                                isWide4x2 ? w : w * 0.64;
                                            return AnimatedBuilder(
                                              animation: _previewCoverCtrl,
                                              builder: (context, _) {
                                                final t = Curves.easeInOutCubic
                                                    .transform(
                                                      _previewCoverCtrl.value,
                                                    );
                                                final shiftX = isWide4x2
                                                    ? 0.0
                                                    : -w * 0.18 * (1 - t);
                                                return Transform.translate(
                                                  offset: Offset(shiftX, 0),
                                                  child: Stack(
                                                    clipBehavior: Clip.none,
                                                    children: [
                                                      Opacity(
                                                        opacity:
                                                            t.clamp(0.0, 1.0),
                                                        child: GestureDetector(
                                                          onTap:
                                                              _togglePreviewCover,
                                                          child:
                                                              _buildOpenSpreadPreview(
                                                            context: context,
                                                            teamName:
                                                                team?.symplename ??
                                                                'ILU',
                                                            logoPath:
                                                                team?.logoPath,
                                                            teamColor:
                                                                teamColor,
                                                            isDark: isDark,
                                                          ),
                                                        ),
                                                      ),
                                                      if (t < 0.98)
                                                        Positioned(
                                                          top: 0,
                                                          bottom: 0,
                                                          right: 0,
                                                          width: closedWidth,
                                                          child: Opacity(
                                                            opacity:
                                                                (1 - t * 1.1)
                                                                    .clamp(
                                                                      0.0,
                                                                      1.0,
                                                                    ),
                                                            child: Transform(
                                                              alignment:
                                                                  Alignment
                                                                      .centerLeft,
                                                              transform: Matrix4
                                                                  .identity()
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
                                                              child:
                                                                  GestureDetector(
                                                                onTap:
                                                                    _togglePreviewCover,
                                                                child:
                                                                    _buildClosedCoverPreview(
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
                                      );
                                    },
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
                  if (widget.initialPhotoMode) ...[
                    Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Theme.of(
                          context,
                        ).cardColor.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: context.borderColor),
                      ),
                      child: Text(
                        '${_draft.photoSlotStyle.label} · ${_draft.photoPageLayout.label}',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: context.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          // 하단 스튜디오 도크 (3탭 전환 + 내부 스크롤)
          Expanded(
            flex: 11,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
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
                  children: [
                    _buildDockTabs(teamColor, isDark),
                    const SizedBox(height: 10),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: widget.initialPhotoMode
                            ? switch (_selectedTab) {
                                0 => _buildPhotoStyleTab(
                                  teamColor,
                                  stadiumAsset,
                                ),
                                1 => _buildPhotoLayoutTab(teamColor),
                                2 => _buildPhotoCharmStickerTab(teamColor),
                                _ => _buildCoverColorPanel(teamColor),
                              }
                            : switch (_selectedTab) {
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
                    ),
                  ],
                ),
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
    final provider = context.read<TicketBookProvider>();
    final items =
        widget.initialPhotoMode ? provider.photoItems : provider.ticketItems;
    final heroUrl = items.isNotEmpty ? items.first.imageUrl : null;
    return ClosedBinderCover(
      teamColor: coverColor,
      logoPath: logoPath,
      teamName: teamName,
      ticketCount: widget.ticketCount,
      isPhotoMode: widget.initialPhotoMode,
      themeConfig: _draft,
      yearLabel: '${DateTime.now().year}',
      heroImageUrl: heroUrl,
    );
  }

  Widget _buildWide4x2SpreadPreview({
    required BuildContext context,
    required String teamName,
    required String? logoPath,
    required Color teamColor,
    required bool isDark,
  }) {
    final ticketProvider = context.read<TicketBookProvider>();
    final tickets = ticketProvider.ticketItems;
    final coverColor = _draft.resolveCoverColor(teamColor);
    final pageCount = math.max(1, (tickets.length / 8).ceil());

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 7, 7, 7),
      decoration: BoxDecoration(
        color: Color.lerp(coverColor, const Color(0xFF0F172A), 0.32),
        borderRadius: const BorderRadius.horizontal(
          left: Radius.circular(14),
          right: Radius.circular(18),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: const BorderRadius.horizontal(
                left: Radius.circular(8),
                right: Radius.circular(13),
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2.5,
                      ),
                      decoration: BoxDecoration(
                        color: teamColor.withValues(alpha: isDark ? 0.24 : 0.1),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'PAGE 01',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                          color: context.readableColor(teamColor),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        if (_draft.showWatermark &&
                            logoPath != null &&
                            logoPath.isNotEmpty) ...[
                          Opacity(
                            opacity: 0.55,
                            child: Image.asset(
                              logoPath,
                              width: 14,
                              height: 14,
                            ),
                          ),
                          const SizedBox(width: 5),
                        ],
                        Text(
                          '1 / $pageCount 페이지',
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            color: context.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Expanded(
                  child: GridView.builder(
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: 8,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 4,
                          crossAxisSpacing: 5,
                          mainAxisSpacing: 5,
                          childAspectRatio: 0.72,
                        ),
                    itemBuilder: (context, idx) {
                      if (idx < tickets.length) {
                        final ticket = tickets[idx];
                        final shortDate = ticket.date.length >= 10
                            ? ticket.date.substring(5).replaceAll('-', '.')
                            : ticket.date;
                        return Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(6),
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.06)
                                : const Color(0xFFF1F5F9),
                            border: Border.all(
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.22)
                                  : const Color(0xFFCBD5E1),
                              width: 0.9,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: ClearFilePocketOverlay(
                            borderRadius: 6,
                            notchWidth: 14,
                            notchHeight: 4,
                            isDark: isDark,
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(
                                1.5,
                                3.5,
                                1.5,
                                1.5,
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    if (ticket.imageUrl.isNotEmpty)
                                      CachedNetworkImage(
                                        imageUrl: ticket.imageUrl,
                                        fit: BoxFit.cover,
                                        errorWidget: (_, _, _) =>
                                            Container(color: teamColor),
                                      )
                                    else
                                      Container(color: teamColor),
                                    DecoratedBox(
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [
                                            Colors.black.withValues(alpha: 0.45),
                                            Colors.transparent,
                                            Colors.black.withValues(alpha: 0.72),
                                          ],
                                        ),
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.all(3),
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            shortDate,
                                            maxLines: 1,
                                            style: const TextStyle(
                                              fontSize: 6.5,
                                              fontWeight: FontWeight.w800,
                                              color: Colors.white,
                                            ),
                                          ),
                                          if (_draft.showStubDeco)
                                            Container(
                                              height: 1.5,
                                              color: Colors.white.withValues(
                                                alpha: 0.55,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      }
                      final isAdd = idx == tickets.length;
                      return Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(6),
                          color: isAdd
                              ? teamColor.withValues(alpha: 0.08)
                              : (isDark
                                  ? Colors.white.withValues(alpha: 0.04)
                                  : const Color(0xFFF1F5F9).withValues(
                                      alpha: 0.72,
                                    )),
                          border: Border.all(
                            color: isAdd
                                ? context.readableColor(teamColor).withValues(
                                    alpha: 0.55,
                                  )
                                : context.borderColor,
                            width: 0.9,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: ClearFilePocketOverlay(
                          borderRadius: 6,
                          notchWidth: 14,
                          notchHeight: 4,
                          isEmpty: true,
                          isDark: isDark,
                          child: isAdd
                              ? Center(
                                  child: Icon(
                                    Icons.add_rounded,
                                    size: 14,
                                    color: context.readableColor(teamColor),
                                  ),
                                )
                              : const SizedBox.expand(),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          // 좌측 6공 메탈 바인더 링
          Positioned(
            left: -10,
            top: 18,
            bottom: 18,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(
                6,
                (_) => Container(
                  width: 16,
                  height: 8,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xFFF8FAFC),
                        Color(0xFF94A3B8),
                        Color(0xFFCBD5E1),
                      ],
                    ),
                    border: Border.all(
                      color: const Color(0xFF64748B),
                      width: 0.7,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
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
    final bool isPhotoTab = _selectedTab == 3 || widget.initialPhotoMode;
    if (!widget.initialPhotoMode) {
      return _buildWide4x2SpreadPreview(
        context: context,
        teamName: teamName,
        logoPath: logoPath,
        teamColor: teamColor,
        isDark: isDark,
      );
    }
    final slotStyle = _draft.photoSlotStyle;
    final pageLayout = _draft.photoPageLayout;
    final bool isDiyDark =
        slotStyle == PhotoSlotStyle.diyPhoto &&
        (_draft.photoDiyTint == PhotoDiyTint.dark ||
            _draft.photoDiyTint == PhotoDiyTint.team);
    final bool isLeafDark =
        slotStyle == PhotoSlotStyle.film ||
        isDiyDark ||
        (isDark && !isPhotoTab);
    final Color pageBgColor = switch (slotStyle) {
      PhotoSlotStyle.toploader => const Color(0xFFFDF2F8),
      PhotoSlotStyle.diary => const Color(0xFFFFFDF7),
      PhotoSlotStyle.film => const Color(0xFF111827),
      _ => isDark && !isPhotoTab ? const Color(0xFF0F172A) : Colors.white,
    };

    Widget buildPhotoPreviewSlots() {
      final int count = switch (pageLayout) {
        PhotoPageLayout.single => 1,
        PhotoPageLayout.grid2x2 => 4,
        PhotoPageLayout.collage1plus2 => 3,
        PhotoPageLayout.timeline3 => 3,
      };
      Widget slotBox(int idx) => Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(
            slotStyle == PhotoSlotStyle.film ? 3 : 7,
          ),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF94A3B8), Color(0xFFCBD5E1)],
          ),
          border: Border.all(
            color: slotStyle == PhotoSlotStyle.toploader
                ? const Color(0xFFF472B6)
                : (slotStyle == PhotoSlotStyle.film
                      ? Colors.white24
                      : Colors.white),
            width: slotStyle == PhotoSlotStyle.toploader ? 2 : 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 5,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        alignment: Alignment.center,
        child: Text(
          'P${idx + 1}',
          style: const TextStyle(
            fontSize: 9,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
      );

      if (count == 1) return slotBox(0);
      if (count == 4) {
        return Column(
          children: [
            Expanded(
              child: Row(
                children: [
                  Expanded(child: slotBox(0)),
                  const SizedBox(width: 4),
                  Expanded(child: slotBox(1)),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Expanded(
              child: Row(
                children: [
                  Expanded(child: slotBox(2)),
                  const SizedBox(width: 4),
                  Expanded(child: slotBox(3)),
                ],
              ),
            ),
          ],
        );
      }
      if (pageLayout == PhotoPageLayout.collage1plus2) {
        return Row(
          children: [
            Expanded(flex: 3, child: slotBox(0)),
            const SizedBox(width: 4),
            Expanded(
              flex: 2,
              child: Column(
                children: [
                  Expanded(child: slotBox(1)),
                  const SizedBox(height: 4),
                  Expanded(child: slotBox(2)),
                ],
              ),
            ),
          ],
        );
      }
      return Column(
        children: [
          Expanded(child: slotBox(0)),
          const SizedBox(height: 3),
          Expanded(child: slotBox(1)),
          const SizedBox(height: 3),
          Expanded(child: slotBox(2)),
        ],
      );
    }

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
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Row(
            children: [
              Expanded(
                child: Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: isPhotoTab
                        ? pageBgColor
                        : Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Stack(
                    children: [
                      if (isPhotoTab &&
                          slotStyle == PhotoSlotStyle.diyPhoto) ...[
                        Positioned.fill(
                          child: ImageFiltered(
                            imageFilter: ui.ImageFilter.blur(
                              sigmaX: _draft.photoDiyBlur * 0.6,
                              sigmaY: _draft.photoDiyBlur * 0.6,
                            ),
                            child:
                                (_draft.photoDiyBgPath != null &&
                                    File(_draft.photoDiyBgPath!).existsSync())
                                ? Image.file(
                                    File(_draft.photoDiyBgPath!),
                                    fit: BoxFit.cover,
                                  )
                                : const DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: [
                                          Color(0xFFFDE68A),
                                          Color(0xFFFCA5A5),
                                          Color(0xFF93C5FD),
                                        ],
                                      ),
                                    ),
                                  ),
                          ),
                        ),
                        Positioned.fill(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: switch (_draft.photoDiyTint) {
                                PhotoDiyTint.glass => Colors.white.withValues(
                                  alpha: _draft.photoDiyTintOpacity,
                                ),
                                PhotoDiyTint.cream => const Color(
                                  0xFFFDF6E8,
                                ).withValues(alpha: _draft.photoDiyTintOpacity),
                                PhotoDiyTint.team => teamColor.withValues(
                                  alpha: _draft.photoDiyTintOpacity,
                                ),
                                PhotoDiyTint.dark => const Color(
                                  0xFF0F172A,
                                ).withValues(alpha: _draft.photoDiyTintOpacity),
                                PhotoDiyTint.none => Colors.transparent,
                              },
                            ),
                          ),
                        ),
                      ],
                      Padding(
                        padding: const EdgeInsets.all(7),
                        child: Column(
                          children: [
                            Expanded(
                              child: isPhotoTab
                                  ? ((_dakkuCategoryIdx == 3 &&
                                            (_draft.baseballMemo?.isEnabled ??
                                                false))
                                        ? BaseballMemoSheetWidget(
                                            data: _draft.baseballMemo!,
                                            compact: true,
                                          )
                                        : buildPhotoPreviewSlots())
                                  : Container(
                                      width: double.infinity,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: Colors.blueGrey.withValues(
                                            alpha: 0.3,
                                          ),
                                        ),
                                        gradient: LinearGradient(
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                          colors: isDark
                                              ? [
                                                  const Color(0xFF1E293B),
                                                  const Color(0xFF0F172A),
                                                ]
                                              : [
                                                  Colors.white,
                                                  const Color(0xFFF1F5F9),
                                                ],
                                        ),
                                      ),
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          if (logoPath != null &&
                                              logoPath.isNotEmpty)
                                            Image.asset(
                                              logoPath,
                                              width: 30,
                                              height: 30,
                                              fit: BoxFit.contain,
                                            )
                                          else
                                            Icon(
                                              Icons
                                                  .confirmation_number_outlined,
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
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Flexible(
                                  child: Text(
                                    isPhotoTab &&
                                            _draft.photoCaption
                                                .trim()
                                                .isNotEmpty
                                        ? _draft.photoCaption.trim()
                                        : 'P.1 · 직관 기록',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 8.5,
                                      fontWeight: FontWeight.w800,
                                      color: isLeafDark
                                          ? Colors.white70
                                          : Colors.grey.shade700,
                                    ),
                                  ),
                                ),
                                if (isPhotoTab &&
                                    _draft.photoSticker.isNotEmpty)
                                  Text(
                                    _draft.photoSticker,
                                    style: const TextStyle(fontSize: 8),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (isPhotoTab && _draft.photoDakkuLayers.isNotEmpty)
                        Positioned.fill(
                          child: DakkuCanvasOverlay(
                            layers: _draft.photoDakkuLayers,
                            interactive: true,
                            selectedLayerId: _selectedDakkuLayerId,
                            onSelectLayer: (id) {
                              setState(() => _selectedDakkuLayerId = id);
                            },
                            onUpdateLayer: (updated) {
                              setState(() {
                                _draft = _draft.copyWith(
                                  photoDakkuLayers: _draft.photoDakkuLayers
                                      .map(
                                        (l) => l.id == updated.id ? updated : l,
                                      )
                                      .toList(),
                                );
                              });
                            },
                            onDeleteLayer: (id) {
                              setState(() {
                                _draft = _draft.copyWith(
                                  photoDakkuLayers: _draft.photoDakkuLayers
                                      .where((l) => l.id != id)
                                      .toList(),
                                );
                                if (_selectedDakkuLayerId == id) {
                                  _selectedDakkuLayerId = null;
                                }
                              });
                            },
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
                    color: isPhotoTab
                        ? pageBgColor
                        : Theme.of(context).cardColor,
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
                                isPhotoTab
                                    ? Icons.photo_library_outlined
                                    : Icons.confirmation_number_outlined,
                                color: teamColor,
                                size: 22,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'P.2 · ${slotStyle.label}',
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                  color: teamColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'P.2 · NEXT',
                          style: TextStyle(
                            fontSize: 8.5,
                            fontWeight: FontWeight.w800,
                            color: isLeafDark ? Colors.white60 : Colors.grey,
                          ),
                        ),
                      ),
                      if (isPhotoTab && _draft.photoDakkuLayers.isNotEmpty)
                        Positioned.fill(
                          child: DakkuCanvasOverlay(
                            layers: _draft.photoDakkuLayers,
                            interactive: true,
                            selectedLayerId: _selectedDakkuLayerId,
                            onSelectLayer: (id) {
                              setState(() => _selectedDakkuLayerId = id);
                            },
                            onUpdateLayer: (updated) {
                              setState(() {
                                _draft = _draft.copyWith(
                                  photoDakkuLayers: _draft.photoDakkuLayers
                                      .map(
                                        (l) => l.id == updated.id ? updated : l,
                                      )
                                      .toList(),
                                );
                              });
                            },
                            onDeleteLayer: (id) {
                              setState(() {
                                _draft = _draft.copyWith(
                                  photoDakkuLayers: _draft.photoDakkuLayers
                                      .where((l) => l.id != id)
                                      .toList(),
                                );
                                if (_selectedDakkuLayerId == id) {
                                  _selectedDakkuLayerId = null;
                                }
                              });
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDockTabs(Color teamColor, bool isDark) {
    final tabs = widget.initialPhotoMode
        ? const [
            (idx: 0, icon: Icons.auto_awesome_mosaic_outlined, label: '속지·배경'),
            (idx: 1, icon: Icons.grid_view_rounded, label: '레이아웃'),
            (idx: 2, icon: Icons.emoji_emotions_outlined, label: '스티커·문구'),
            (idx: 3, icon: Icons.menu_book_rounded, label: '표지'),
          ]
        : const [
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
              onTap: () {
                setState(() {
                  _selectedTab = t.idx;
                  final isCoverTab = widget.initialPhotoMode
                      ? t.idx == 3
                      : t.idx == 2;
                  if (isCoverTab && _isPreviewOpen) {
                    _isPreviewOpen = false;
                    _previewCoverCtrl.reverse();
                  } else if (!isCoverTab && !_isPreviewOpen) {
                    _isPreviewOpen = true;
                    _previewCoverCtrl.forward();
                  }
                });
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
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
                      size: 13,
                      color: active ? teamColor : context.textSecondary,
                    ),
                    const SizedBox(width: 3),
                    Flexible(
                      child: Text(
                        t.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: active ? teamColor : context.textSecondary,
                        ),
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

  Widget _buildArtworkThumbCard({
    required String label,
    required bool selected,
    required Color teamColor,
    required Color coverColor,
    required BinderCoverTexture texture,
    required BinderCoverDeco deco,
    required VoidCallback onTap,
  }) {
    final isLightCover = _draft.isLightCover(coverColor);
    final darkShade = isLightCover
        ? const Color(0xFFE2E8F0)
        : (Color.lerp(coverColor, Colors.black, 0.45) ?? coverColor);
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            width: 78,
            height: 68,
            padding: const EdgeInsets.all(2.5),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(11),
              border: Border.all(
                color: selected
                    ? context.readableColor(teamColor)
                    : context.borderColor,
                width: selected ? 2.2 : 1.0,
              ),
              color: selected
                  ? teamColor.withValues(alpha: 0.08)
                  : Colors.transparent,
            ),
            child: Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [coverColor, darkShade],
                      ),
                    ),
                    child: SizedBox.expand(
                      child: FittedBox(
                        fit: BoxFit.cover,
                        child: SizedBox(
                          width: 140,
                          height: 120,
                          child: BinderCoverArtworkOverlay(
                            texture: texture,
                            deco: deco,
                            isLightCover: isLightCover,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (selected)
                  Positioned(
                    right: 3,
                    top: 3,
                    child: Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        color: teamColor,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.4),
                      ),
                      child: const Icon(
                        Icons.check_rounded,
                        size: 10,
                        color: Colors.white,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              color: selected ? context.textPrimary : context.textSecondary,
            ),
          ),
        ],
      ),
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
    final team = context.read<TeamProvider>().selectedTeam;
    final ticketProvider = context.read<TicketBookProvider>();
    final items = widget.initialPhotoMode
        ? ticketProvider.photoItems
        : ticketProvider.ticketItems;
    final heroUrl = items.isNotEmpty ? items.first.imageUrl : null;
    final coverColor = _draft.resolveCoverColor(teamColor);

    Widget subTabChip(int idx, String label) {
      final active = _coverSubTab == idx;
      return Expanded(
        child: GestureDetector(
          onTap: () => setState(() => _coverSubTab = idx),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(vertical: 7),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: active ? teamColor : fieldBg,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: active ? teamColor : context.borderColor,
              ),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: active ? Colors.white : context.textSecondary,
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            subTabChip(0, '디자인'),
            const SizedBox(width: 6),
            subTabChip(1, '컬러 · 질감'),
            const SizedBox(width: 6),
            subTabChip(2, '장식 · 문구'),
          ],
        ),
        const SizedBox(height: 12),
        if (_coverSubTab == 0) ...[
          Text(
            '표지 디자인 (${BinderCoverStyle.values.length}종)',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: context.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: BinderCoverStyle.values.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 0.90,
            ),
            itemBuilder: (context, idx) {
              final st = BinderCoverStyle.values[idx];
              final isSelected = _draft.coverStyle == st;
              final thumbConfig = _draft.copyWith(
                coverStyle: st,
                clearCoverTitle: st != BinderCoverStyle.album,
              );
              return GestureDetector(
                onTap: () {
                  setState(() {
                    _draft = _draft.copyWith(
                      coverStyle: st,
                      clearCoverTitle: st != BinderCoverStyle.album,
                    );
                    if (_isPreviewOpen) {
                      _isPreviewOpen = false;
                      _previewCoverCtrl.reverse();
                    }
                  });
                },
                child: Column(
                  children: [
                    Expanded(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected
                                ? context.readableColor(teamColor)
                                : context.borderColor,
                            width: isSelected ? 2.2 : 1.0,
                          ),
                          color: isSelected
                              ? teamColor.withValues(alpha: 0.08)
                              : Colors.transparent,
                        ),
                        child: Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: SizedBox.expand(
                                child: FittedBox(
                                  fit: BoxFit.contain,
                                  child: SizedBox(
                                    width: 240,
                                    height: 216,
                                    child: IgnorePointer(
                                      child: ClosedBinderCover(
                                        teamColor: coverColor,
                                        logoPath: team?.logoPath,
                                        teamName: team?.symplename ?? 'ILU',
                                        ticketCount: widget.ticketCount,
                                        isPhotoMode: widget.initialPhotoMode,
                                        themeConfig: thumbConfig,
                                        yearLabel: '${DateTime.now().year}',
                                        heroImageUrl: heroUrl,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            if (isSelected)
                              Positioned(
                                right: 3,
                                top: 3,
                                child: Container(
                                  width: 18,
                                  height: 18,
                                  decoration: BoxDecoration(
                                    color: teamColor,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 1.5,
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.check_rounded,
                                    size: 11,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      st.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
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
        ] else if (_coverSubTab == 1) ...[
        if (_draft.coverStyle.isFixedPalette) ...[
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: fieldBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: context.borderColor),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.auto_awesome_rounded,
                  size: 16,
                  color: context.readableColor(teamColor),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '선택한 시즌 표지는 전용 컬러와 일러스트가 고정 적용됩니다.',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: context.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ] else ...[
          const SizedBox(height: 12),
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
              final color = preset.hex == null ? teamColor : Color(preset.hex!);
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
        ],
        if (_draft.coverStyle == BinderCoverStyle.album) ...[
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
          SizedBox(
            height: 92,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: 4,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, idx) {
                const items = [
                  (tex: BinderCoverTexture.classic, label: '클래식 레더'),
                  (tex: BinderCoverTexture.pinstripe, label: '핀스트라이프'),
                  (tex: BinderCoverTexture.quilted, label: '다이아 퀼팅'),
                  (tex: BinderCoverTexture.metallic, label: '메탈릭 포일'),
                ];
                final item = items[idx];
                return _buildArtworkThumbCard(
                  label: item.label,
                  selected: _draft.coverTexture == item.tex,
                  teamColor: teamColor,
                  coverColor: coverColor,
                  texture: item.tex,
                  deco: BinderCoverDeco.none,
                  onTap: () => setState(
                    () => _draft = _draft.copyWith(coverTexture: item.tex),
                  ),
                );
              },
            ),
          ),
        ],
        ] else ...[
        if (_draft.coverStyle == BinderCoverStyle.album) ...[
          Text(
            '모서리 · 장식',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: context.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 92,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: 4,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, idx) {
                const items = [
                  (deco: BinderCoverDeco.none, label: '기본'),
                  (deco: BinderCoverDeco.goldBracket, label: '골드 브래킷'),
                  (deco: BinderCoverDeco.stitch, label: '야구 스티치'),
                  (deco: BinderCoverDeco.stamp, label: '2026 스탬프'),
                ];
                final item = items[idx];
                return _buildArtworkThumbCard(
                  label: item.label,
                  selected: _draft.coverDeco == item.deco,
                  teamColor: teamColor,
                  coverColor: coverColor,
                  texture: _draft.coverTexture,
                  deco: item.deco,
                  onTap: () => setState(
                    () => _draft = _draft.copyWith(coverDeco: item.deco),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
        ],
        if (_draft.coverStyle.isFixedPalette)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: fieldBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: context.borderColor),
            ),
            child: Text(
              '선택한 시즌 표지는 전용 문구와 장식이 고정 적용됩니다.',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: context.textSecondary,
              ),
            ),
          )
        else ...[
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
        ],
      ],
    );
  }

  Widget _buildMiniLayoutSlots(
    PhotoPageLayout layout, {
    required Color slotBorderColor,
    double radius = 3,
  }) {
    Widget cell() => Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF94A3B8), Color(0xFFCBD5E1)],
        ),
        border: Border.all(color: slotBorderColor, width: 1),
      ),
    );

    switch (layout) {
      case PhotoPageLayout.single:
        return cell();
      case PhotoPageLayout.grid2x2:
        return Column(
          children: [
            Expanded(
              child: Row(
                children: [
                  Expanded(child: cell()),
                  const SizedBox(width: 2.5),
                  Expanded(child: cell()),
                ],
              ),
            ),
            const SizedBox(height: 2.5),
            Expanded(
              child: Row(
                children: [
                  Expanded(child: cell()),
                  const SizedBox(width: 2.5),
                  Expanded(child: cell()),
                ],
              ),
            ),
          ],
        );
      case PhotoPageLayout.collage1plus2:
        return Row(
          children: [
            Expanded(flex: 3, child: cell()),
            const SizedBox(width: 2.5),
            Expanded(
              flex: 2,
              child: Column(
                children: [
                  Expanded(child: cell()),
                  const SizedBox(height: 2.5),
                  Expanded(child: cell()),
                ],
              ),
            ),
          ],
        );
      case PhotoPageLayout.timeline3:
        return Column(
          children: [
            Expanded(child: cell()),
            const SizedBox(height: 2),
            Expanded(child: cell()),
            const SizedBox(height: 2),
            Expanded(child: cell()),
          ],
        );
    }
  }

  Widget _buildPhotoStyleThumbPreview(
    PhotoSlotStyle style,
    Color teamColor,
    String? stadiumAsset,
  ) {
    final layout = _draft.photoPageLayout;
    final bool isFilm = style == PhotoSlotStyle.film;
    final Color slotBd = switch (style) {
      PhotoSlotStyle.toploader => const Color(0xFFF472B6),
      PhotoSlotStyle.film => Colors.white30,
      _ => Colors.white,
    };
    final Color footCol = switch (style) {
      PhotoSlotStyle.toploader => const Color(0xFFDB2777),
      PhotoSlotStyle.diary => teamColor,
      PhotoSlotStyle.film => Colors.white,
      PhotoSlotStyle.stadium => const Color(0xFF1E3A8A),
      _ => const Color(0xFF334155),
    };

    return Stack(
      children: [
        Positioned.fill(
          child: switch (style) {
            PhotoSlotStyle.polaroid => const ColoredBox(color: Colors.white),
            PhotoSlotStyle.toploader => const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFFDF2F8), Color(0xFFEFF6FF)],
                ),
              ),
            ),
            PhotoSlotStyle.diary => const ColoredBox(color: Color(0xFFFFFDF7)),
            PhotoSlotStyle.film => const ColoredBox(color: Color(0xFF111827)),
            PhotoSlotStyle.stadium => ImageFiltered(
              imageFilter: ui.ImageFilter.blur(sigmaX: 2, sigmaY: 2),
              child: Image.asset(
                stadiumAsset ?? 'assets/images/stadium/jamsil.jpg',
                fit: BoxFit.cover,
              ),
            ),
            PhotoSlotStyle.diyPhoto => ImageFiltered(
              imageFilter: ui.ImageFilter.blur(
                sigmaX: _draft.photoDiyBlur * 0.4,
                sigmaY: _draft.photoDiyBlur * 0.4,
              ),
              child:
                  (_draft.photoDiyBgPath != null &&
                      File(_draft.photoDiyBgPath!).existsSync())
                  ? Image.file(File(_draft.photoDiyBgPath!), fit: BoxFit.cover)
                  : const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(0xFFFDE68A),
                            Color(0xFFFCA5A5),
                            Color(0xFF93C5FD),
                          ],
                        ),
                      ),
                    ),
            ),
          },
        ),
        if (style == PhotoSlotStyle.stadium)
          Positioned.fill(
            child: ColoredBox(color: Colors.white.withValues(alpha: 0.56)),
          ),
        if (style == PhotoSlotStyle.diyPhoto)
          Positioned.fill(
            child: ColoredBox(
              color: switch (_draft.photoDiyTint) {
                PhotoDiyTint.glass => Colors.white.withValues(
                  alpha: _draft.photoDiyTintOpacity,
                ),
                PhotoDiyTint.cream => const Color(
                  0xFFFDF6E8,
                ).withValues(alpha: _draft.photoDiyTintOpacity),
                PhotoDiyTint.team => teamColor.withValues(
                  alpha: _draft.photoDiyTintOpacity,
                ),
                PhotoDiyTint.dark => const Color(
                  0xFF0F172A,
                ).withValues(alpha: _draft.photoDiyTintOpacity),
                PhotoDiyTint.none => Colors.transparent,
              },
            ),
          ),
        Padding(
          padding: const EdgeInsets.all(6),
          child: Column(
            children: [
              if (style == PhotoSlotStyle.diary)
                Container(
                  height: 6,
                  margin: const EdgeInsets.only(bottom: 3),
                  decoration: BoxDecoration(
                    color: teamColor.withValues(alpha: 0.8),
                    borderRadius: BorderRadius.circular(1),
                  ),
                )
              else if (style == PhotoSlotStyle.toploader)
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text('🎀', style: TextStyle(fontSize: 8)),
                )
              else if (isFilm)
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '▪',
                      style: TextStyle(fontSize: 6, color: Colors.white54),
                    ),
                    Text(
                      '▪',
                      style: TextStyle(fontSize: 6, color: Colors.white54),
                    ),
                    Text(
                      '▪',
                      style: TextStyle(fontSize: 6, color: Colors.white54),
                    ),
                  ],
                ),
              const SizedBox(height: 2),
              Expanded(
                child: _buildMiniLayoutSlots(layout, slotBorderColor: slotBd),
              ),
              const SizedBox(height: 4),
              Container(
                height: 4,
                decoration: BoxDecoration(
                  color: footCol.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPhotoStyleTab(Color teamColor, String? stadiumAsset) {
    final bool hasDiyBg =
        _draft.photoDiyBgPath != null &&
        File(_draft.photoDiyBgPath!).existsSync();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 112,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: PhotoSlotStyle.values.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, idx) {
              final style = PhotoSlotStyle.values[idx];
              final isPro = context.watch<TicketBookProvider>().isPro;
              final showProBadge = style.isPro && !isPro;
              return SizedBox(
                width: 84,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    _ThemeThumbnailCard(
                      label: style.label,
                      selected: _draft.photoSlotStyle == style,
                      accent: teamColor,
                      preview: _buildPhotoStyleThumbPreview(
                        style,
                        teamColor,
                        stadiumAsset,
                      ),
                      onTap: () => setState(
                        () => _draft = _draft.copyWith(photoSlotStyle: style),
                      ),
                    ),
                    if (showProBadge)
                      Positioned(
                        top: 4,
                        right: 4,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFD97706),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Text(
                            'SPECIAL',
                            style: TextStyle(
                              fontSize: 7.5,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
        if (_draft.photoSlotStyle == PhotoSlotStyle.diyPhoto) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: context.bgColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: context.borderColor),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: _pickPhotoDiyBg,
                        child: Container(
                          height: 30,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: Theme.of(context).cardColor,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: teamColor.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Text(
                            hasDiyBg ? '📷 배경 변경' : '📷 갤러리 배경 선택',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: teamColor,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '블러 ${_draft.photoDiyBlur.round()}px',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: context.textSecondary,
                      ),
                    ),
                    SizedBox(
                      width: 92,
                      child: SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          trackHeight: 2.5,
                          thumbShape: const RoundSliderThumbShape(
                            enabledThumbRadius: 6,
                          ),
                          overlayShape: SliderComponentShape.noOverlay,
                        ),
                        child: Slider(
                          value: _draft.photoDiyBlur,
                          min: 0,
                          max: 12,
                          divisions: 12,
                          activeColor: teamColor,
                          onChanged: (v) => setState(
                            () => _draft = _draft.copyWith(photoDiyBlur: v),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: PhotoDiyTint.values.map((t) {
                    final sel = _draft.photoDiyTint == t;
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                          right: t != PhotoDiyTint.none ? 4 : 0,
                        ),
                        child: GestureDetector(
                          onTap: () => setState(
                            () => _draft = _draft.copyWith(photoDiyTint: t),
                          ),
                          child: Container(
                            height: 25,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: sel
                                  ? teamColor
                                  : Theme.of(context).cardColor,
                              borderRadius: BorderRadius.circular(7),
                              border: Border.all(
                                color: sel ? teamColor : context.borderColor,
                              ),
                            ),
                            child: Text(
                              t.label,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: sel ? Colors.white : context.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildPhotoLayoutTab(Color teamColor) {
    final isPro = context.watch<TicketBookProvider>().isPro;
    return Row(
      children: PhotoPageLayout.values.map((l) {
        final sel = _draft.photoPageLayout == l;
        final showProBadge = l.isPro && !isPro;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(
              right: l != PhotoPageLayout.timeline3 ? 6 : 0,
            ),
            child: GestureDetector(
              onTap: () =>
                  setState(() => _draft = _draft.copyWith(photoPageLayout: l)),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    height: 92,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: sel
                          ? teamColor.withValues(alpha: 0.1)
                          : context.bgColor,
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(
                        color: sel ? teamColor : context.borderColor,
                        width: sel ? 1.8 : 1,
                      ),
                    ),
                    child: Column(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: Theme.of(context).cardColor,
                              borderRadius: BorderRadius.circular(7),
                            ),
                            child: _buildMiniLayoutSlots(
                              l,
                              slotBorderColor: sel
                                  ? teamColor.withValues(alpha: 0.6)
                                  : Colors.white,
                              radius: 2,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          l.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: sel ? teamColor : context.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (showProBadge)
                    Positioned(
                      top: -5,
                      right: 4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFD97706),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text(
                          'SPECIAL',
                          style: TextStyle(
                            fontSize: 7.5,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildPhotoCharmStickerTab(Color teamColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '다꾸 스티커 · 한 줄 캡션',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: context.textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 28,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _photoStickers.length,
            separatorBuilder: (_, _) => const SizedBox(width: 6),
            itemBuilder: (_, idx) {
              final s = _photoStickers[idx];
              final sel = _draft.photoSticker == s;
              return GestureDetector(
                onTap: () =>
                    setState(() => _draft = _draft.copyWith(photoSticker: s)),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: sel ? teamColor : context.bgColor,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: sel ? teamColor : context.borderColor,
                    ),
                  ),
                  child: Text(
                    s.isEmpty ? '없음' : s,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: sel ? Colors.white : context.textPrimary,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _photoCaptionCtrl,
          maxLength: 24,
          onChanged: (v) =>
              setState(() => _draft = _draft.copyWith(photoCaption: v)),
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: context.textPrimary,
          ),
          decoration: InputDecoration(
            hintText: '예: 오늘 직관 포카 예쁘게 소장 💙',
            counterText: '',
            isDense: true,
            filled: true,
            fillColor: context.bgColor,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 11,
              vertical: 9,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: context.borderColor),
            ),
          ),
        ),
        const SizedBox(height: 10),
        _buildBaseballDakkuSection(teamColor),
      ],
    );
  }

  Widget _buildBaseballDakkuSection(Color teamColor) {
    final isPro = context.watch<TicketBookProvider>().isPro;
    const catLabels = ['야구어록', '구장푸드', '실밥마테'];
    const stadiumFilters = [
      '전체',
      '공통',
      '잠실',
      '문학',
      '수원',
      '고척',
      '대전',
      '대구',
      '광주',
      '사직',
      '창원',
    ];

    final selectedLayer = _draft.photoDakkuLayers
        .where((l) => l.id == _selectedDakkuLayerId)
        .firstOrNull;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '야구 다꾸 스튜디오 (${_draft.photoDakkuLayers.length}개 배치)',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: context.textSecondary,
              ),
            ),
            if (_draft.photoDakkuLayers.isNotEmpty)
              GestureDetector(
                onTap: () => setState(() {
                  _draft = _draft.copyWith(photoDakkuLayers: const []);
                  _selectedDakkuLayerId = null;
                }),
                child: Text(
                  '스티커 전체 삭제',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: teamColor,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: List.generate(catLabels.length, (i) {
            final active = _dakkuCategoryIdx == i;
            return Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _dakkuCategoryIdx = i),
                child: Container(
                  margin: EdgeInsets.only(right: i < 2 ? 5 : 0),
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: active ? teamColor : context.bgColor,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: active ? teamColor : context.borderColor,
                    ),
                  ),
                  child: Text(
                    catLabels[i],
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: active ? Colors.white : context.textPrimary,
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
        if (selectedLayer != null) ...[
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: teamColor.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Text(
                  '크기',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: teamColor,
                  ),
                ),
                Expanded(
                  child: Slider(
                    value: selectedLayer.scale.clamp(0.6, 1.8),
                    min: 0.6,
                    max: 1.8,
                    activeColor: teamColor,
                    onChanged: (v) {
                      setState(() {
                        _draft = _draft.copyWith(
                          photoDakkuLayers: _draft.photoDakkuLayers
                              .map(
                                (l) => l.id == selectedLayer.id
                                    ? l.copyWith(scale: v)
                                    : l,
                              )
                              .toList(),
                        );
                      });
                    },
                  ),
                ),
                Text(
                  '회전',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: teamColor,
                  ),
                ),
                Expanded(
                  child: Slider(
                    value: selectedLayer.rotation.clamp(-0.6, 0.6),
                    min: -0.6,
                    max: 0.6,
                    activeColor: teamColor,
                    onChanged: (v) {
                      setState(() {
                        _draft = _draft.copyWith(
                          photoDakkuLayers: _draft.photoDakkuLayers
                              .map(
                                (l) => l.id == selectedLayer.id
                                    ? l.copyWith(rotation: v)
                                    : l,
                              )
                              .toList(),
                        );
                      });
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 7),
        if (_dakkuCategoryIdx == 1) ...[
          SizedBox(
            height: 24,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: stadiumFilters.length,
              separatorBuilder: (_, _) => const SizedBox(width: 5),
              itemBuilder: (_, idx) {
                final st = stadiumFilters[idx];
                final sel = _foodStadiumFilter == st;
                return GestureDetector(
                  onTap: () => setState(() => _foodStadiumFilter = st),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: sel ? const Color(0xFF141B2D) : context.bgColor,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      st,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: sel ? Colors.white : context.textSecondary,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 6),
        ],
        _buildDakkuPresetTray(teamColor, isPro),
      ],
    );
  }

  Widget _buildDakkuPresetTray(Color teamColor, bool isPro) {
    final List<DakkuPresetItem> items = switch (_dakkuCategoryIdx) {
      0 => DakkuStickerCatalog.quotes,
      1 =>
        _foodStadiumFilter == '전체'
            ? DakkuStickerCatalog.foods
            : DakkuStickerCatalog.foods
                  .where((f) => f.stadiumTag == _foodStadiumFilter)
                  .toList(),
      _ => DakkuStickerCatalog.tapes,
    };

    return SizedBox(
      height: 54,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: 7),
        itemBuilder: (_, idx) {
          final item = items[idx];
          return GestureDetector(
            onTap: () {
              final nextZ = _draft.photoDakkuLayers.isEmpty
                  ? 1
                  : (_draft.photoDakkuLayers
                            .map((e) => e.zIndex)
                            .reduce(math.max) +
                        1);
              final newLayer = DakkuLayer(
                id: 'dk_${DateTime.now().microsecondsSinceEpoch}',
                type: item.type,
                presetId: item.id,
                nx: 0.45 + (idx % 3) * 0.05,
                ny: 0.40 + (idx % 2) * 0.08,
                rotation: item.type == DakkuLayerType.tape ? -0.14 : 0.0,
                zIndex: nextZ,
                isPro: item.isPro,
              );
              setState(() {
                _draft = _draft.copyWith(
                  photoDakkuLayers: [..._draft.photoDakkuLayers, newLayer],
                );
                _selectedDakkuLayerId = newLayer.id;
              });
            },
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: context.bgColor,
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: context.borderColor),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        item.emoji != null
                            ? '${item.emoji} ${item.label}'
                            : item.label.replaceAll('\n', ' '),
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: context.textPrimary,
                        ),
                      ),
                      if (item.stadiumTag != null)
                        Text(
                          item.stadiumTag!,
                          style: TextStyle(
                            fontSize: 8.5,
                            fontWeight: FontWeight.w800,
                            color: teamColor,
                          ),
                        ),
                    ],
                  ),
                ),
                if (item.isPro && !isPro)
                  Positioned(
                    top: -4,
                    right: -4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF141B2D),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'SPECIAL',
                        style: TextStyle(
                          fontSize: 8,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFFFFD875),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildBaseballMemoControls(Color teamColor, bool isPro) {
    final currentMemo = _draft.baseballMemo ?? const BaseballMemoData();
    final currentType = _draft.baseballMemo?.type ?? BaseballMemoType.none;
    const colorPresets = [
      (label: '핑크', paper: 0xFFFFF5F7, accent: 0xFFD6335C),
      (label: '스카이', paper: 0xFFEFF6FF, accent: 0xFF2563EB),
      (label: '피치', paper: 0xFFFFFBEB, accent: 0xFFD97706),
      (label: '라임', paper: 0xFFD9E85B, accent: 0xFF4D7C0F),
      (label: '화이트', paper: 0xFFFFFFFF, accent: 0xFF1E293B),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: BaseballMemoType.values.map((t) {
            final sel = currentType == t;
            return Expanded(
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    if (t == BaseballMemoType.none) {
                      _draft = _draft.copyWith(clearBaseballMemo: true);
                    } else {
                      final prev =
                          _draft.baseballMemo ?? const BaseballMemoData();
                      _draft = _draft.copyWith(
                        baseballMemo: prev.copyWith(type: t),
                      );
                    }
                  });
                },
                child: Container(
                  margin: const EdgeInsets.only(right: 6),
                  padding: const EdgeInsets.symmetric(
                    vertical: 9,
                    horizontal: 6,
                  ),
                  decoration: BoxDecoration(
                    color: sel
                        ? teamColor.withValues(alpha: 0.1)
                        : context.bgColor,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: sel ? teamColor : context.borderColor,
                    ),
                  ),
                  child: Text(
                    t.isPro && !isPro ? '${t.label} (SPECIAL)' : t.label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: sel ? teamColor : context.textPrimary,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        if (currentType != BaseballMemoType.none) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              ...colorPresets.map((c) {
                final sel = currentMemo.paperColorValue == c.paper;
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _draft = _draft.copyWith(
                        baseballMemo: currentMemo.copyWith(
                          paperColorValue: c.paper,
                          accentColorValue: c.accent,
                        ),
                      );
                    });
                  },
                  child: Container(
                    width: 24,
                    height: 24,
                    margin: const EdgeInsets.only(right: 6),
                    decoration: BoxDecoration(
                      color: Color(c.paper),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: sel ? teamColor : Colors.grey.shade400,
                        width: sel ? 2.2 : 1,
                      ),
                    ),
                  ),
                );
              }),
              const Spacer(),
              ElevatedButton.icon(
                onPressed: () =>
                    _openBaseballMemoEditorSheet(currentMemo, teamColor),
                icon: const Icon(Icons.edit_note_rounded, size: 15),
                label: const Text(
                  '스코어·라인업·일기 수정',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: teamColor,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Future<void> _openBaseballMemoEditorSheet(
    BaseballMemoData initial,
    Color teamColor,
  ) async {
    final dateCtrl = TextEditingController(text: initial.date);
    final stadiumCtrl = TextEditingController(text: initial.stadium);
    final awayNameCtrl = TextEditingController(text: initial.awayTeam);
    final homeNameCtrl = TextEditingController(text: initial.homeTeam);
    final awayInningCtrls = List.generate(
      9,
      (i) => TextEditingController(
        text: i < initial.awayInnings.length ? initial.awayInnings[i] : '0',
      ),
    );
    final homeInningCtrls = List.generate(
      9,
      (i) => TextEditingController(
        text: i < initial.homeInnings.length ? initial.homeInnings[i] : '0',
      ),
    );
    final lineupCtrls = List.generate(
      10,
      (i) => TextEditingController(
        text: i < initial.lineup.length ? initial.lineup[i] : '',
      ),
    );
    final memoCtrl = TextEditingController(text: initial.memoText);

    int sumInnings(List<TextEditingController> ctrls) {
      int total = 0;
      for (final c in ctrls) {
        total += int.tryParse(c.text.trim()) ?? 0;
      }
      return total;
    }

    final saved = await showModalBottomSheet<BaseballMemoData>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.85,
            ),
            decoration: BoxDecoration(
              color: Theme.of(ctx).cardColor,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 14, 14, 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        '📋 야구 다이어리 직접 수정',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      ElevatedButton(
                        onPressed: () {
                          final awayInnings = awayInningCtrls
                              .map(
                                (c) =>
                                    c.text.trim().isEmpty ? '0' : c.text.trim(),
                              )
                              .toList();
                          final homeInnings = homeInningCtrls
                              .map(
                                (c) =>
                                    c.text.trim().isEmpty ? '0' : c.text.trim(),
                              )
                              .toList();
                          final next = initial.copyWith(
                            date: dateCtrl.text.trim(),
                            stadium: stadiumCtrl.text.trim(),
                            awayTeam: awayNameCtrl.text.trim(),
                            homeTeam: homeNameCtrl.text.trim(),
                            awayInnings: awayInnings,
                            homeInnings: homeInnings,
                            awayScore: sumInnings(awayInningCtrls),
                            homeScore: sumInnings(homeInningCtrls),
                            lineup: lineupCtrls
                                .map((c) => c.text.trim())
                                .toList(),
                            memoText: memoCtrl.text.trim(),
                          );
                          Navigator.pop(ctx, next);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: teamColor,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        child: const Text('적용'),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: dateCtrl,
                                decoration: const InputDecoration(
                                  labelText: '날짜',
                                  isDense: true,
                                  border: OutlineInputBorder(),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextField(
                                controller: stadiumCtrl,
                                decoration: const InputDecoration(
                                  labelText: '구장',
                                  isDense: true,
                                  border: OutlineInputBorder(),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          '스코어보드 (팀명 · 1~9회)',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        _buildInningEditorRow(awayNameCtrl, awayInningCtrls),
                        const SizedBox(height: 6),
                        _buildInningEditorRow(homeNameCtrl, homeInningCtrls),
                        const SizedBox(height: 14),
                        const Text(
                          '선발 라인업 (1~9번 · P)',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                mainAxisSpacing: 6,
                                crossAxisSpacing: 8,
                                childAspectRatio: 3.4,
                              ),
                          itemCount: 10,
                          itemBuilder: (_, idx) {
                            final label = idx == 9 ? 'P(투수)' : '${idx + 1}번';
                            return TextField(
                              controller: lineupCtrls[idx],
                              style: const TextStyle(fontSize: 12),
                              decoration: InputDecoration(
                                labelText: label,
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 8,
                                ),
                                border: const OutlineInputBorder(),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          '오늘의 직관 일기',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: memoCtrl,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            hintText: '오늘 직관 소감을 적어보세요!',
                            border: OutlineInputBorder(),
                          ),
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

    if (saved != null && mounted) {
      setState(() {
        _draft = _draft.copyWith(baseballMemo: saved);
      });
    }
  }

  Widget _buildInningEditorRow(
    TextEditingController teamCtrl,
    List<TextEditingController> inningCtrls,
  ) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          SizedBox(
            width: 58,
            child: TextField(
              controller: teamCtrl,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
              decoration: const InputDecoration(
                isDense: true,
                contentPadding: EdgeInsets.symmetric(horizontal: 4, vertical: 7),
                border: OutlineInputBorder(),
              ),
            ),
          ),
          const SizedBox(width: 4),
          ...List.generate(9, (i) {
            return Container(
              width: 30,
              margin: const EdgeInsets.only(right: 3),
              child: TextField(
                controller: inningCtrls[i],
                textAlign: TextAlign.center,
                maxLength: 2,
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                decoration: InputDecoration(
                  counterText: '',
                  labelText: '${i + 1}',
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 2,
                    vertical: 6,
                  ),
                  border: const OutlineInputBorder(),
                ),
              ),
            );
          }),
        ],
      ),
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
