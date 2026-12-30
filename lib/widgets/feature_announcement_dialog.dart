import 'dart:async';
import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/data/team_mock_exam_data.dart';
import 'package:lockerroom/data/team_mock_exam_official_data.dart';
import 'package:lockerroom/model/feature_announcement_model.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:lockerroom/services/feature_announcement_service.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';

class FeatureAnnouncementDialog extends StatefulWidget {
  final FeatureAnnouncementModel announcement;
  final String currentVersion;
  final void Function(String ctaTarget)? onNavigate;

  const FeatureAnnouncementDialog({
    super.key,
    required this.announcement,
    this.currentVersion = '',
    this.onNavigate,
  });

  static Future<void> show(
    BuildContext context, {
    required FeatureAnnouncementModel announcement,
    String? currentVersion,
    void Function(String ctaTarget)? onNavigate,
  }) async {
    var resolvedVersion = currentVersion ?? '';
    if (resolvedVersion.isEmpty) {
      try {
        resolvedVersion = (await PackageInfo.fromPlatform()).version;
      } catch (_) {}
    }
    if (!context.mounted) return;
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: '공지 닫기',
      barrierColor: const Color(0xFF090D18).withValues(alpha: 0.62),
      transitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (_, __, ___) => FeatureAnnouncementDialog(
        announcement: announcement,
        currentVersion: resolvedVersion,
        onNavigate: onNavigate,
      ),
      transitionBuilder: (_, anim, __, child) {
        final curved = CurvedAnimation(
          parent: anim,
          curve: Curves.easeOutCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.14),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  /// Firestore `version/settings` 기반 업데이트 유도 다이얼로그를
  /// 공지 오버레이와 동일한 디자인 시스템으로 통합 노출
  static Future<void> showUpdatePrompt(
    BuildContext context, {
    required String currentVersion,
    required String targetVersion,
    required String storeUrl,
    required bool isForce,
    required String title,
    required String message,
    required String buttonText,
    required String laterButtonText,
  }) async {
    if (!context.mounted) return;
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: !isForce,
      barrierLabel: '업데이트 안내 닫기',
      barrierColor: const Color(0xFF090D18).withValues(alpha: 0.62),
      transitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (_, __, ___) => PopScope(
        canPop: !isForce,
        child: _VersionUpdatePromptDialog(
          currentVersion: currentVersion,
          targetVersion: targetVersion,
          storeUrl: storeUrl,
          isForce: isForce,
          title: title,
          message: message,
          buttonText: buttonText,
          laterButtonText: laterButtonText,
        ),
      ),
      transitionBuilder: (_, anim, __, child) {
        final curved = CurvedAnimation(
          parent: anim,
          curve: Curves.easeOutCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.14),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  @override
  State<FeatureAnnouncementDialog> createState() =>
      _FeatureAnnouncementDialogState();
}

class _FeatureAnnouncementDialogState extends State<FeatureAnnouncementDialog> {
  final PageController _pageController = PageController();
  Timer? _autoSlideTimer;
  int _featureIndex = 0;
  int _mediaIndex = 0;
  bool _dontShowAgain = false;

  FeatureAnnouncementItem get _currentFeature =>
      widget.announcement.features[_featureIndex];

  List<FeatureMediaItem> get _mediaItems => _currentFeature.mediaItems;

  bool get _isOutdated =>
      widget.announcement.needsAppUpdate(widget.currentVersion);

  @override
  void initState() {
    super.initState();
    _restartAutoSlide();
  }

  void _restartAutoSlide() {
    _autoSlideTimer?.cancel();
    final count = widget.announcement.features.length;
    if (count <= 1 || _isOutdated) return;
    _autoSlideTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || !_pageController.hasClients) return;
      final next = (_mediaIndex + 1) % count;
      _pageController.animateToPage(
        next,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _autoSlideTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  void _selectFeature(int index) {
    if (index == _featureIndex) return;
    setState(() {
      _featureIndex = index;
      _mediaIndex = 0;
    });
    if (_pageController.hasClients) {
      _pageController.jumpToPage(0);
    }
  }

  void _goNext() {
    if (_mediaIndex < _mediaItems.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    } else if (_featureIndex < widget.announcement.features.length - 1) {
      _selectFeature(_featureIndex + 1);
    }
  }

  void _goPrev() {
    if (_mediaIndex > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    } else if (_featureIndex > 0) {
      _selectFeature(_featureIndex - 1);
    }
  }

  Future<void> _close({String? ctaTarget}) async {
    if (_dontShowAgain) {
      if (widget.announcement.mergedDismissKeys.isNotEmpty) {
        await FeatureAnnouncementService().dismissAnnouncements(
          widget.announcement.mergedDismissKeys,
        );
      } else {
        final key = FeatureAnnouncementService.dismissKeyFor(
          widget.announcement,
          isOutdated: _isOutdated,
        );
        await FeatureAnnouncementService().dismissAnnouncement(key);
      }
    }
    if (!mounted) return;
    Navigator.of(context).pop();
    if (ctaTarget != null && ctaTarget.isNotEmpty) {
      if (ctaTarget == 'store_update') {
        await _openStoreForUpdate();
      } else {
        widget.onNavigate?.call(ctaTarget);
      }
    }
  }

  Future<void> _openStoreForUpdate() async {
    const iosUrl =
        'https://apps.apple.com/us/app/%EB%8D%94%EB%B2%A0%EC%9D%B4%EC%8A%A4-%EC%95%BC%EA%B5%AC-%ED%8C%AC%EB%93%A4%EC%9D%98-%EC%9D%BC%EC%83%81%EC%9D%B4-%EB%AA%A8%EC%9D%B4%EB%8A%94-%EA%B3%B3/id6752247698';
    const androidUrl =
        'https://play.google.com/store/apps/details?id=com.codegrove.thebase';
    final uri = Uri.parse(Platform.isIOS ? iosUrl : androidUrl);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final teamColor =
        context.read<TeamProvider>().selectedTeam?.color ?? BUTTON;
    final accentColor = context.readableColor(teamColor);
    final selectedTextColor =
        ThemeData.estimateBrightnessForColor(accentColor) == Brightness.dark
        ? WHITE
        : Colors.black;

    if (_isOutdated) {
      return _buildOutdatedUpdateDialog(
        context: context,
        accentColor: accentColor,
        selectedTextColor: selectedTextColor,
      );
    }

    if (widget.announcement.isOverlay) {
      return _buildOverlayAnnouncementDialog(
        context: context,
        accentColor: accentColor,
        selectedTextColor: selectedTextColor,
      );
    }

    if (widget.announcement.features.every((f) => f.mediaItems.isEmpty)) {
      return _buildOutdatedUpdateDialog(
        context: context,
        accentColor: accentColor,
        selectedTextColor: selectedTextColor,
      );
    }

    // 기능 1개당 카드 1장으로 표시 (사진이 여러 장이면 시안처럼 2장 겹침 썸네일)
    final slides = widget.announcement.features;
    if (slides.isEmpty) {
      return const SizedBox.shrink();
    }

    final selectedTeam = context.read<TeamProvider>().selectedTeam;
    final rawTeamColor = selectedTeam?.color ?? const Color(0xFF131230);
    final isTeamLight = rawTeamColor.computeLuminance() > 0.65;
    final teamPalette = (
      bg: rawTeamColor,
      fg: isTeamLight ? const Color(0xFF14161A) : Colors.white,
      kicker: isTeamLight ? const Color(0xFFE11D48) : const Color(0xFFFDE68A),
      sub: isTeamLight
          ? const Color(0xFF334155)
          : Colors.white.withValues(alpha: 0.84),
      border: isTeamLight
          ? const Color(0x1F000000)
          : const Color(0x22FFFFFF),
      pillBg: isTeamLight
          ? const Color(0x1A000000)
          : const Color(0x2EFFFFFF),
      pillFg: isTeamLight ? const Color(0xFF14161A) : Colors.white,
      dotOn: isTeamLight ? const Color(0xFF14161A) : Colors.white,
      dotOff: isTeamLight
          ? const Color(0x3814161A)
          : const Color(0x52FFFFFF),
    );
    final paletteMap = <String, ({
      Color bg,
      Color fg,
      Color kicker,
      Color sub,
      Color border,
      Color pillBg,
      Color pillFg,
      Color dotOn,
      Color dotOff,
    })>{
      'green': (
        bg: Color(0xFF1A3D2E),
        fg: Colors.white,
        kicker: Color(0xFFE5D38A),
        sub: Color(0xFFD9E6DF),
        border: Color(0x22FFFFFF),
        pillBg: Color(0x55000000),
        pillFg: Colors.white,
        dotOn: Colors.white,
        dotOff: Color(0x52FFFFFF),
      ),
      'navy': (
        bg: Color(0xFF0D1526),
        fg: Colors.white,
        kicker: Color(0xFFE8655A),
        sub: Color(0xFFC5CEE0),
        border: Color(0x22FFFFFF),
        pillBg: Color(0x29FFFFFF),
        pillFg: Colors.white,
        dotOn: Colors.white,
        dotOff: Color(0x4DFFFFFF),
      ),
      'cream': (
        bg: Color(0xFFF5F1E8),
        fg: Color(0xFF16231C),
        kicker: Color(0xFFC9473B),
        sub: Color(0xFF47544D),
        border: Color(0xFFE2DAC6),
        pillBg: Color(0x1F16231C),
        pillFg: Color(0xFF16231C),
        dotOn: Color(0xFF16231C),
        dotOff: Color(0x3816231C),
      ),
      'burgundy': (
        bg: Color(0xFF5B1B2B),
        fg: Colors.white,
        kicker: Color(0xFFF2D07A),
        sub: Color(0xFFE8CFD6),
        border: Color(0x22FFFFFF),
        pillBg: Color(0x44000000),
        pillFg: Colors.white,
        dotOn: Colors.white,
        dotOff: Color(0x52FFFFFF),
      ),
      'slate': (
        bg: Color(0xFF1E293B),
        fg: Colors.white,
        kicker: Color(0xFF93C5FD),
        sub: Color(0xFFCBD5E1),
        border: Color(0x22FFFFFF),
        pillBg: Color(0x29FFFFFF),
        pillFg: Colors.white,
        dotOn: Colors.white,
        dotOff: Color(0x4DFFFFFF),
      ),
      'team': teamPalette,
    };
    final palettes = [
      paletteMap['green']!,
      paletteMap['navy']!,
      paletteMap['cream']!,
    ];

    final currentIdx = _mediaIndex.clamp(0, slides.length - 1);
    final activeKey = slides[currentIdx].bgColorKey;
    final activePalette =
        paletteMap[activeKey] ?? palettes[currentIdx % palettes.length];
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Align(
      alignment: Alignment.bottomCenter,
      child: Material(
        color: Colors.transparent,
        child: Padding(
          padding: EdgeInsets.fromLTRB(14, 0, 14, bottomInset + 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 상단 조작 행: 좌측 그만 보기 / 우측 닫기
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    GestureDetector(
                      onTap: () {
                        _dontShowAgain = true;
                        _close();
                      },
                      behavior: HitTestBehavior.opaque,
                      child: const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                        child: Text(
                          '그만 보기',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFD9DEE8),
                          ),
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => _close(),
                      behavior: HitTestBehavior.opaque,
                      child: const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                        child: Text(
                          '닫기',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // 하단 플로팅 스와이프 카드
              ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: SizedBox(
                  height: 248,
                  child: Stack(
                    children: [
                      PageView.builder(
                        controller: _pageController,
                        itemCount: slides.length,
                        onPageChanged: (i) {
                          setState(() {
                            _mediaIndex = i;
                          });
                          _restartAutoSlide();
                        },
                        itemBuilder: (context, i) {
                          final f = slides[i];
                          final mediaList = f.mediaItems;
                          final frontMedia = mediaList.isNotEmpty
                              ? mediaList[0]
                              : null;
                          final backMedia = mediaList.length > 1
                              ? mediaList[1]
                              : null;
                          final extraCount = mediaList.length > 2
                              ? mediaList.length - 2
                              : 0;
                          final pal =
                              paletteMap[f.bgColorKey] ??
                              palettes[i % palettes.length];
                          final fallbackBadge = f.parentBadge.trim().isNotEmpty
                              ? f.parentBadge.trim()
                              : widget.announcement.badge.trim();
                          final kickerText = (widget.announcement.features.length > 1 &&
                                  f.tabLabel.trim().isNotEmpty)
                              ? f.tabLabel.trim()
                              : (fallbackBadge.isNotEmpty
                                  ? fallbackBadge
                                  : 'UPDATE');
                          final subtitle =
                              (frontMedia?.caption.trim().isNotEmpty ?? false)
                              ? frontMedia!.caption.trim()
                              : '';

                          return GestureDetector(
                            onTap: () => _close(ctaTarget: f.ctaTarget),
                            child: Container(
                              padding: const EdgeInsets.fromLTRB(20, 22, 16, 18),
                              decoration: BoxDecoration(
                                color: pal.bg,
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(color: pal.border),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          kickerText.toUpperCase(),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 0.9,
                                            color: pal.kicker,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          f.title,
                                          maxLines: 3,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 18.5,
                                            fontWeight: FontWeight.w900,
                                            height: 1.26,
                                            letterSpacing: -0.4,
                                            color: pal.fg,
                                          ),
                                        ),
                                        if (subtitle.isNotEmpty) ...[
                                          const SizedBox(height: 8),
                                          Text(
                                            subtitle,
                                            maxLines: 4,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 12,
                                              height: 1.42,
                                              fontWeight: FontWeight.w500,
                                              color: pal.sub,
                                            ),
                                          ),
                                        ],
                                        if (slides.length > 1) ...[
                                          const SizedBox(height: 14),
                                          Row(
                                            children: List.generate(
                                              slides.length,
                                              (dIdx) => AnimatedContainer(
                                                duration: const Duration(
                                                  milliseconds: 180,
                                                ),
                                                margin: const EdgeInsets.only(
                                                  right: 5,
                                                ),
                                                height: 4,
                                                width: dIdx == i ? 16 : 5,
                                                decoration: BoxDecoration(
                                                  color: dIdx == i
                                                      ? pal.dotOn
                                                      : pal.dotOff,
                                                  borderRadius:
                                                      BorderRadius.circular(99),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  if (frontMedia != null &&
                                      frontMedia.url.isNotEmpty) ...[
                                    const SizedBox(width: 10),
                                    SizedBox(
                                      width: 106,
                                      height: 148,
                                      child: Stack(
                                        alignment: Alignment.center,
                                        clipBehavior: Clip.none,
                                        children: [
                                          if (backMedia != null &&
                                              backMedia.url.isNotEmpty)
                                            Positioned(
                                              right: -2,
                                              top: 8,
                                              child: Transform.rotate(
                                                angle: 0.14,
                                                child: _buildSlideMediaTile(
                                                  backMedia,
                                                  width: 72,
                                                  height: 108,
                                                  palPillBg: pal.pillBg,
                                                  palSub: pal.sub,
                                                ),
                                              ),
                                            ),
                                          Positioned(
                                            left: backMedia != null ? 0 : null,
                                            top: 14,
                                            child: Transform.rotate(
                                              angle: -0.09,
                                              child: _buildSlideMediaTile(
                                                frontMedia,
                                                width: backMedia != null ? 78 : 92,
                                                height: backMedia != null ? 116 : 134,
                                                palPillBg: pal.pillBg,
                                                palSub: pal.sub,
                                              ),
                                            ),
                                          ),
                                          if (extraCount > 0)
                                            Positioned(
                                              right: 0,
                                              bottom: 6,
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 6,
                                                      vertical: 2.5,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: const Color(0xFF0D1526)
                                                      .withValues(alpha: 0.85),
                                                  borderRadius:
                                                      BorderRadius.circular(999),
                                                ),
                                                child: Text(
                                                  '+$extraCount',
                                                  style: const TextStyle(
                                                    fontSize: 9.5,
                                                    fontWeight: FontWeight.w800,
                                                    color: Colors.white,
                                                  ),
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ] else if (f.ctaTarget == 'mock_exam' ||
                                      f.ctaTarget == 'mock_exam_korea') ...[
                                    const SizedBox(width: 10),
                                    _buildMockExamAnnouncementPaper(
                                      teamName: f.ctaTarget == 'mock_exam_korea'
                                          ? '대한민국'
                                          : (selectedTeam?.name ?? '두산베어스'),
                                      teamColor: f.ctaTarget == 'mock_exam_korea'
                                          ? const Color(0xFF0A2E6E)
                                          : rawTeamColor,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                      if (slides.length > 1)
                        Positioned(
                          top: 14,
                          right: 14,
                          child: IgnorePointer(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: activePalette.pillBg,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: activePalette.border),
                              ),
                              child: Text(
                                '${currentIdx + 1} | ${slides.length}',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: activePalette.pillFg,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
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
    );
  }

  Widget _buildSlideMediaTile(
    FeatureMediaItem item, {
    required double width,
    required double height,
    required Color palPillBg,
    required Color palSub,
  }) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(7),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.30),
            blurRadius: 14,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: item.isVideo
          ? const ColoredBox(
              color: Color(0xFF1E293B),
              child: Center(
                child: Icon(
                  Icons.play_circle_fill_rounded,
                  color: Colors.white,
                  size: 30,
                ),
              ),
            )
          : CachedNetworkImage(
              imageUrl: item.url,
              fit: BoxFit.cover,
              placeholder: (_, _) => ColoredBox(color: palPillBg),
              errorWidget: (_, _, _) => ColoredBox(
                color: palPillBg,
                child: Icon(Icons.image_outlined, color: palSub),
              ),
            ),
    );
  }

  /// 한글 어절(공백) 단위로만 줄바꿈하고 명시적 줄바꿈(\n)을 그대로 유지
  Widget _buildKeepAllCenteredText(String text, TextStyle style) {
    final lines = text.split('\n');
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: lines.map((line) {
        final trimmed = line.trim();
        if (trimmed.isEmpty) {
          return const SizedBox(height: 6);
        }
        final words = trimmed.split(RegExp(r'\s+'));
        return Padding(
          padding: const EdgeInsets.only(bottom: 2),
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 4,
            runSpacing: 2,
            children: words
                .map((word) => Text(word, style: style))
                .toList(),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildOverlayAnnouncementDialog({
    required BuildContext context,
    required Color accentColor,
    required Color selectedTextColor,
  }) {
    final ann = widget.announcement;
    final firstFeature = ann.features.isNotEmpty ? ann.features.first : null;
    final firstImage = firstFeature?.mediaItems
        .where((m) => !m.isVideo && m.url.isNotEmpty)
        .firstOrNull;
    final bodyText = ann.overlayBody.isNotEmpty
        ? ann.overlayBody
        : ann.updateMessage.isNotEmpty
        ? ann.updateMessage
        : ann.features
              .map((f) => f.title.trim())
              .where((t) => t.isNotEmpty)
              .map((t) => '• $t')
              .join('\n');
    final ctaLabel = (firstFeature?.ctaLabel.trim().isNotEmpty ?? false)
        ? firstFeature!.ctaLabel.trim()
        : '';
    final ctaTarget = (firstFeature?.ctaTarget.trim().isNotEmpty ?? false)
        ? firstFeature!.ctaTarget.trim()
        : '';

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 380),
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 16),
        decoration: BoxDecoration(
          color: context.cardColor,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: context.borderColor),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: accentColor,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    ann.badge,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.7,
                      color: selectedTextColor,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => _close(),
                  style: IconButton.styleFrom(
                    backgroundColor: context.surfaceAltColor,
                    minimumSize: const Size(30, 30),
                    padding: EdgeInsets.zero,
                  ),
                  icon: Icon(
                    Icons.close_rounded,
                    size: 17,
                    color: context.textSecondary,
                  ),
                ),
              ],
            ),
            if (firstImage != null) ...[
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: CachedNetworkImage(
                    imageUrl: firstImage.url,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => Container(
                      color: context.surfaceAltColor,
                    ),
                    errorWidget: (_, __, ___) => const SizedBox.shrink(),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 14),
            Text(
              ann.title,
              style: TextStyle(
                fontSize: 18.5,
                fontWeight: FontWeight.w800,
                height: 1.32,
                letterSpacing: -0.4,
                color: context.textPrimary,
              ),
            ),
            if (bodyText.isNotEmpty) ...[
              const SizedBox(height: 10),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 220),
                child: SingleChildScrollView(
                  child: Text(
                    bodyText,
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.62,
                      color: context.textSecondary,
                    ),
                  ),
                ),
              ),
            ],
            if (ctaLabel.isNotEmpty && ctaTarget.isNotEmpty) ...[
              const SizedBox(height: 18),
              SizedBox(
                height: 46,
                child: ElevatedButton(
                  onPressed: () => _close(ctaTarget: ctaTarget),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accentColor,
                    foregroundColor: selectedTextColor,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    ctaLabel,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Container(height: 1, color: context.borderColor),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => _dontShowAgain = !_dontShowAgain),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Container(
                          width: 17,
                          height: 17,
                          decoration: BoxDecoration(
                            color: _dontShowAgain
                                ? context.textPrimary
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(5),
                            border: Border.all(
                              color: _dontShowAgain
                                  ? context.textPrimary
                                  : context.borderColor,
                              width: 1.5,
                            ),
                          ),
                          child: _dontShowAgain
                              ? Icon(
                                  Icons.check_rounded,
                                  size: 12,
                                  color: context.cardColor,
                                )
                              : null,
                        ),
                        const SizedBox(width: 7),
                        Text(
                          '다시 보지 않기',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: context.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => _close(),
                  style: TextButton.styleFrom(
                    foregroundColor: context.textPrimary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text(
                    '확인',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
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

  Widget _buildOutdatedUpdateDialog({
    required BuildContext context,
    required Color accentColor,
    required Color selectedTextColor,
  }) {
    final targetVer = widget.announcement.targetVersion;
    final updateMsg = widget.announcement.updateMessage.isNotEmpty
        ? widget.announcement.updateMessage
        : '새로운 기능과 안정성 개선이 포함된 v$targetVer이 출시되었어요.\n스토어에서 업데이트 후 바로 이용해 보세요!';
    final warnColor = context.isDarkMode
        ? const Color(0xFFFBBF24)
        : const Color(0xFFD97706);

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 380),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: context.cardColor,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: context.borderColor),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: warnColor.withValues(
                      alpha: context.isDarkMode ? 0.18 : 0.12,
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'UPDATE AVAILABLE',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: warnColor,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => _close(),
                  style: IconButton.styleFrom(
                    backgroundColor: context.surfaceAltColor,
                    minimumSize: const Size(30, 30),
                    padding: EdgeInsets.zero,
                  ),
                  icon: Icon(
                    Icons.close,
                    size: 17,
                    color: context.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              '최신 버전으로\n업데이트해 주세요!',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w900,
                height: 1.32,
                color: context.textPrimary,
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: context.surfaceAltColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: context.borderColor),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '현재 내 버전',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: context.textMuted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'v${widget.currentVersion}',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: context.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  Icon(
                    Icons.arrow_forward_rounded,
                    color: context.textMuted,
                    size: 20,
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '최신 버전',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: context.textMuted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'v$targetVer',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: accentColor,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              updateMsg,
              style: TextStyle(
                fontSize: 13,
                height: 1.5,
                color: context.textSecondary,
              ),
            ),
            if (widget.announcement.features.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: context.surfaceAltColor,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: widget.announcement.features.take(3).map((f) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: accentColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              f.title.isNotEmpty ? f.title : f.tabLabel,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: context.textPrimary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () async {
                await _openStoreForUpdate();
                if (mounted) _close();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: accentColor,
                foregroundColor: selectedTextColor,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                '스토어에서 업데이트하기',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => setState(() => _dontShowAgain = !_dontShowAgain),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 4,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 20,
                          height: 20,
                          child: Checkbox(
                            value: _dontShowAgain,
                            activeColor: accentColor,
                            onChanged: (v) =>
                                setState(() => _dontShowAgain = v ?? false),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '다시 보지 않기',
                          style: TextStyle(
                            fontSize: 12,
                            color: context.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => _close(),
                  child: Text(
                    '나중에 할게요',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: context.textMuted,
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

  String _formatMockTeamLabel(String raw) {
    final key = raw.replaceAll(' ', '');
    switch (key) {
      case '두산베어스':
        return '두산 베어스';
      case 'LG트윈스':
        return 'LG 트윈스';
      case '삼성라이온즈':
        return '삼성 라이온즈';
      case 'KIA타이거즈':
        return 'KIA 타이거즈';
      case '한화이글스':
        return '한화 이글스';
      case '롯데자이언츠':
        return '롯데 자이언츠';
      case 'SSG랜더스':
        return 'SSG 랜더스';
      case 'KT위즈':
        return 'KT 위즈';
      case 'NC다이노스':
        return 'NC 다이노스';
      case '키움히어로즈':
        return '키움 히어로즈';
      case '대한민국':
        return '대한민국 대표팀';
      default:
        return raw.isEmpty ? '두산 베어스' : raw;
    }
  }

  Widget _buildMockExamAnnouncementPaper({
    required String teamName,
    required Color teamColor,
  }) {
    final key = teamName.replaceAll(' ', '');
    final pool = key == '두산베어스'
        ? kDoosan2026OfficialQuestions
        : (kOfficial2026MockExamsByTeam[key] ?? kDoosan2026OfficialQuestions);
    final sample = pool.first;
    final displayTeam = _formatMockTeamLabel(teamName);
    final accent =
        teamColor.computeLuminance() > 0.7 ? const Color(0xFF131230) : teamColor;

    return SizedBox(
      width: 128,
      height: 162,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Transform.translate(
            offset: const Offset(4, 3),
            child: Transform.rotate(
              angle: 0.085,
              child: Container(
                width: 118,
                height: 146,
                decoration: BoxDecoration(
                  color: const Color(0xFFF3EFE4),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.45),
                  ),
                ),
              ),
            ),
          ),
          Transform.rotate(
            angle: -0.055,
            child: Container(
              width: 122,
              height: 150,
              padding: const EdgeInsets.fromLTRB(9, 8, 9, 8),
              decoration: BoxDecoration(
                color: const Color(0xFFFCFCFA),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: const Color(0xFF1E2229), width: 1.4),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.22),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Stack(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text.rich(
                        TextSpan(
                          style: TextStyle(
                            fontSize: 5.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF5B6472),
                          ),
                          children: [
                            TextSpan(text: '2026학년도 '),
                            TextSpan(
                              text: 'ilu',
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                            TextSpan(text: ' 야구능력시험'),
                          ],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 1),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.only(right: 22, bottom: 4),
                        decoration: const BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: Color(0xFF1E2229),
                              width: 1.2,
                            ),
                          ),
                        ),
                        child: Text(
                          '$displayTeam 영역',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 9.2,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.3,
                            color: Color(0xFF14161A),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '1. ${sample.question}',
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 6.7,
                          height: 1.35,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF14161A),
                        ),
                      ),
                      const Spacer(),
                      for (int oi = 0; oi < 2 && oi < sample.options.length; oi++) ...[
                        if (oi > 0) const SizedBox(height: 3),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 2.5,
                          ),
                          decoration: BoxDecoration(
                            color: oi == sample.correctIndex
                                ? accent
                                : const Color(0xFFF3F5F9),
                            borderRadius: BorderRadius.circular(5),
                            border: Border.all(
                              color: oi == sample.correctIndex
                                  ? accent
                                  : const Color(0xFFE2E8F0),
                              width: 0.7,
                            ),
                          ),
                          child: Text(
                            '${oi + 1}. ${sample.options[oi]}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 6.1,
                              fontWeight: FontWeight.w700,
                              color: oi == sample.correctIndex
                                  ? Colors.white
                                  : const Color(0xFF334155),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 4),
                      const Text(
                        '19문항 · 응원가 3곡 포함',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 5.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Transform.rotate(
                      angle: 0.21,
                      child: Container(
                        width: 24,
                        height: 24,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF1F2),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: const Color(0xFFE11D48),
                            width: 1.2,
                          ),
                        ),
                        child: const Text(
                          'NEW\nOPEN',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 5,
                            height: 1.05,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFFE11D48),
                          ),
                        ),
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
}

class _VersionUpdatePromptDialog extends StatelessWidget {
  final String currentVersion;
  final String targetVersion;
  final String storeUrl;
  final bool isForce;
  final String title;
  final String message;
  final String buttonText;
  final String laterButtonText;

  const _VersionUpdatePromptDialog({
    required this.currentVersion,
    required this.targetVersion,
    required this.storeUrl,
    required this.isForce,
    required this.title,
    required this.message,
    required this.buttonText,
    required this.laterButtonText,
  });

  @override
  Widget build(BuildContext context) {
    final teamColor =
        context.read<TeamProvider>().selectedTeam?.color ?? BUTTON;
    final accentColor = context.readableColor(teamColor);
    final selectedTextColor =
        ThemeData.estimateBrightnessForColor(accentColor) == Brightness.dark
        ? WHITE
        : Colors.black;
    final warnColor = context.isDarkMode
        ? const Color(0xFFFBBF24)
        : const Color(0xFFD97706);

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 380),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: context.cardColor,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: context.borderColor),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: warnColor.withValues(
                      alpha: context.isDarkMode ? 0.18 : 0.12,
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    isForce ? 'UPDATE REQUIRED' : 'UPDATE AVAILABLE',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: warnColor,
                    ),
                  ),
                ),
                if (!isForce)
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: IconButton.styleFrom(
                      backgroundColor: context.surfaceAltColor,
                      minimumSize: const Size(30, 30),
                      padding: EdgeInsets.zero,
                    ),
                    icon: Icon(
                      Icons.close,
                      size: 17,
                      color: context.textSecondary,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w900,
                height: 1.32,
                color: context.textPrimary,
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: context.surfaceAltColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: context.borderColor),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '현재 내 버전',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: context.textMuted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'v$currentVersion',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: context.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  Icon(
                    Icons.arrow_forward_rounded,
                    color: context.textMuted,
                    size: 20,
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '최신 버전',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: context.textMuted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'v$targetVersion',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: accentColor,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              message,
              style: TextStyle(
                fontSize: 13,
                height: 1.5,
                color: context.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () async {
                final uri = Uri.tryParse(storeUrl);
                if (uri != null) {
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                }
                if (!isForce && context.mounted) {
                  Navigator.of(context).pop();
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: accentColor,
                foregroundColor: selectedTextColor,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                buttonText,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            if (!isForce) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                style: TextButton.styleFrom(
                  foregroundColor: context.textSecondary,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                ),
                child: Text(
                  laterButtonText,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CarouselArrowButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _CarouselArrowButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.45),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: WHITE, size: 20),
      ),
    );
  }
}

class _AnnouncementVideoSlide extends StatefulWidget {
  final String url;
  final bool isActive;
  final Color accentColor;

  const _AnnouncementVideoSlide({
    required this.url,
    required this.isActive,
    required this.accentColor,
  });

  @override
  State<_AnnouncementVideoSlide> createState() =>
      _AnnouncementVideoSlideState();
}

class _AnnouncementVideoSlideState extends State<_AnnouncementVideoSlide> {
  late VideoPlayerController _controller;
  bool _initialized = false;
  bool _hasError = false;
  bool _isMuted = true;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.url))
      ..setLooping(true)
      ..setVolume(0.0);

    _controller
        .initialize()
        .then((_) {
          if (!mounted) return;
          setState(() => _initialized = true);
          if (widget.isActive) {
            _controller.play();
          }
        })
        .catchError((_) {
          if (!mounted) return;
          setState(() => _hasError = true);
        });
  }

  @override
  void didUpdateWidget(covariant _AnnouncementVideoSlide oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_initialized && oldWidget.isActive != widget.isActive) {
      if (widget.isActive) {
        _controller.play();
      } else {
        _controller.pause();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _togglePlay() {
    if (!_initialized) return;
    setState(() {
      if (_controller.value.isPlaying) {
        _controller.pause();
      } else {
        _controller.play();
      }
    });
  }

  void _toggleMute() {
    if (!_initialized) return;
    setState(() {
      _isMuted = !_isMuted;
      _controller.setVolume(_isMuted ? 0.0 : 1.0);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_hasError) {
      return const Center(
        child: Icon(Icons.videocam_off, color: Colors.white54, size: 40),
      );
    }
    if (!_initialized) {
      return Center(
        child: CircularProgressIndicator(color: widget.accentColor),
      );
    }

    final isPlaying = _controller.value.isPlaying;
    return GestureDetector(
      onTap: _togglePlay,
      child: Stack(
        alignment: Alignment.center,
        children: [
          FittedBox(
            fit: BoxFit.contain,
            child: SizedBox(
              width: _controller.value.size.width,
              height: _controller.value.size.height,
              child: VideoPlayer(_controller),
            ),
          ),
          if (!isPlaying)
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.55),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.play_arrow, color: WHITE, size: 32),
            ),
          Positioned(
            bottom: 10,
            right: 10,
            child: GestureDetector(
              onTap: _toggleMute,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.62),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _isMuted ? Icons.volume_off : Icons.volume_up,
                      color: WHITE,
                      size: 14,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _isMuted ? '음소거' : '소리 켜짐',
                      style: const TextStyle(
                        color: WHITE,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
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
}
