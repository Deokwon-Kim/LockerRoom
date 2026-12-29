import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/page/feed/feed_page.dart';
import 'package:lockerroom/page/home/home_at_a_glance_page.dart';
import 'package:lockerroom/page/home/home_page.dart';
import 'package:lockerroom/page/meetup/meetup_page.dart';
import 'package:lockerroom/page/myPage/mypage.dart';
import 'package:lockerroom/page/feed/feed_upload_page.dart';
import 'package:lockerroom/provider/profile_provider.dart';
import 'package:lockerroom/provider/tab_provider.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:lockerroom/model/team_model.dart';
import 'package:lockerroom/utils/version_check.dart';
import 'package:lockerroom/widgets/svg_icon.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:lockerroom/provider/schdule_Provider.dart';
import 'package:lockerroom/page/schedule/schedule.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:shared_preferences/shared_preferences.dart';

class BottomTabBar extends StatefulWidget {
  final int initialIndex;
  const BottomTabBar({super.key, this.initialIndex = 0});

  @override
  State<BottomTabBar> createState() => _BottomTabBarState();
}

class _BottomTabBarState extends State<BottomTabBar> {
  int _selectedIndex = 0;
  bool _isBarVisible = true;
  late TeamProvider _teamProvider;
  late TabProvider _tabProvider;
  TeamModel? _previousSelectedTeam;

  final List<String> _screenNames = [
    '홈_메인',
    '피드_목록',
    '피드_업로드',
    '모임_목록',
    '마이페이지',
  ];

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialIndex;
    // Delay provider access until after first frame to ensure context is ready
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _teamProvider = context.read<TeamProvider>();
      _previousSelectedTeam = _teamProvider.selectedTeam;
      _teamProvider.addListener(_handleTeamProviderChange);

      _tabProvider = context.read<TabProvider>();
      _tabProvider.setSelectedIndex(widget.initialIndex);
      _tabProvider.addListener(_handleTabProviderChange);
      _selectedIndex = widget.initialIndex;

      // 초기 앱 진입 탭 추적
      FirebaseAnalytics.instance.logScreenView(
        screenName: _screenNames[_selectedIndex],
        screenClass: 'BottomTabBar',
      );
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null && uid.isNotEmpty) {
        context.read<ProfileProvider>().subscribeMyProfileImage(uid);
      }
      VersionCheck.checkVersion(context);
    });
  }

  void _handleTabProviderChange() {
    if (!mounted) return;
    final index = _tabProvider.selectedIndex;
    if (_selectedIndex != index) {
      setState(() => _selectedIndex = index);
      // 프로바이더를 통한 탭 변경 시도 추적
      FirebaseAnalytics.instance.logScreenView(
        screenName: _screenNames[index],
        screenClass: 'BottomTabBar',
      );
    }
  }

  void _handleTeamProviderChange() {
    final TeamModel? currentTeam = _teamProvider.selectedTeam;
    if (currentTeam != _previousSelectedTeam) {
      _previousSelectedTeam = currentTeam;
      if (mounted) {
        setState(() {
          _selectedIndex = 0; // 팀 변경 시 홈 탭으로 이동
        });
        FirebaseAnalytics.instance.logScreenView(
          screenName: '홈_메인',
          screenClass: 'BottomTabBar',
        );
      }
    }
  }

  @override
  void dispose() {
    try {
      _teamProvider.removeListener(_handleTeamProviderChange);
    } catch (_) {}
    try {
      _tabProvider.removeListener(_handleTabProviderChange);
    } catch (_) {}
    super.dispose();
  }

  void _onItemTapped(int index) {
    if (index == 2) {
      HapticFeedback.lightImpact();
    } else if (_selectedIndex != index) {
      HapticFeedback.selectionClick();
    }
    context.read<TabProvider>().setSelectedIndex(index);
    setState(() {
      _selectedIndex = index;
      _isBarVisible = true;
    });

    // 애널리틱스 탭 추적 추가
    FirebaseAnalytics.instance.logScreenView(
      screenName: _screenNames[index],
      screenClass: 'BottomTabBar',
    );

    if (index == 4) {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        context.read<TeamProvider>().loadTeam(user.uid);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final teamProvider = Provider.of<TeamProvider>(context, listen: false);
    final pages = [
      Consumer<TeamProvider>(
        builder: (context, teamProvider, _) => HomeAtAGlancePage(
          // 기존 홈으로 되돌리려면 HomePage(...) 로 교체
          teamModel:
              teamProvider.selectedTeam ?? teamProvider.getTeam('team')[0],
          onTabTab: (i) {
            _tabProvider.setSelectedIndex(i);
            setState(() => _selectedIndex = i);
          },
          selectedTeam:
              teamProvider.selectedTeam ?? teamProvider.getTeam('team')[0],
        ),
      ),
      FeedPage(),
      FeedUploadPage(
        onUploaded: () {
          // UI 상태 충돌을 방지하기 위해 지연 실행
          Future.delayed(Duration(milliseconds: 100), () {
            if (mounted) {
              _tabProvider.setSelectedIndex(1);
              setState(() {
                _selectedIndex = 1; // 업로드 후 Feed 탭으로 이동
              });
            }
          });
        },
      ),
      MeetupPage(),
      Mypage(userId: FirebaseAuth.instance.currentUser?.uid ?? ''),
    ];

    final teamColor = teamProvider.selectedTeam?.color ?? BUTTON;
    final activeTabColor =
        (context.isDarkMode && teamColor.computeLuminance() < 0.22)
        ? ACCENT_CORAL
        : teamColor;

    final isDark = context.isDarkMode;
    final bottomInset = MediaQuery.of(context).padding.bottom;
    final floatingBottomMargin = bottomInset > 0
        ? (bottomInset * 0.42).clamp(12.0, 18.0)
        : 12.0;
    final glassBg = isDark
        ? const Color(0xFF1A1A1A).withValues(alpha: 0.10)
        : WHITE.withValues(alpha: 0.08);
    final glassBorder = WHITE.withValues(alpha: isDark ? 0.26 : 0.65);
    final pillColor = isDark
        ? WHITE.withValues(alpha: 0.14)
        : const Color(0xFF0F172A).withValues(alpha: 0.07);
    final activeIconColor = isDark ? WHITE : const Color(0xFF111827);
    final inactiveIconColor = isDark
        ? WHITE.withValues(alpha: 0.68)
        : const Color(0xFF64748B);

    return Scaffold(
      extendBody: true,
      body: NotificationListener<UserScrollNotification>(
        onNotification: (notification) {
          if (notification.metrics.axis != Axis.vertical) return false;
          if (notification.direction == ScrollDirection.reverse &&
              _isBarVisible) {
            setState(() => _isBarVisible = false);
          } else if (notification.direction == ScrollDirection.forward &&
              !_isBarVisible) {
            setState(() => _isBarVisible = true);
          }
          return false;
        },
        child: pages[_selectedIndex],
      ),
      bottomNavigationBar: IgnorePointer(
        ignoring: !_isBarVisible,
        child: AnimatedSlide(
          offset: _isBarVisible ? Offset.zero : const Offset(0, 1.5),
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          child: Padding(
            padding: EdgeInsets.fromLTRB(22, 0, 22, floatingBottomMargin),
              child: RepaintBoundary(
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(
                          0xFF0F172A,
                        ).withValues(alpha: isDark ? 0.42 : 0.12),
                        blurRadius: 24,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                      child: Container(
                        height: 58,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: glassBg,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: glassBorder, width: 1.0),
                        ),
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final slotWidth = constraints.maxWidth / 5;
                            final showPill = _selectedIndex != 2;
                            return Stack(
                              children: [
                                if (showPill)
                                  AnimatedPositioned(
                                    duration: const Duration(milliseconds: 320),
                                    curve: Curves.easeOutBack,
                                    left: slotWidth * _selectedIndex,
                                    top: 0,
                                    bottom: 0,
                                    width: slotWidth,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: const Color(0xFF0F172A)
                                                .withValues(
                                                  alpha: isDark ? 0.28 : 0.08,
                                                ),
                                            blurRadius: 10,
                                            offset: const Offset(0, 3),
                                          ),
                                        ],
                                      ),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                        child: BackdropFilter(
                                          filter: ImageFilter.blur(
                                            sigmaX: 8,
                                            sigmaY: 8,
                                          ),
                                          child: Container(
                                            decoration: BoxDecoration(
                                              color: isDark
                                                  ? WHITE.withValues(
                                                      alpha: 0.12,
                                                    )
                                                  : WHITE.withValues(
                                                      alpha: 0.18,
                                                    ),
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                              border: Border.all(
                                                color: WHITE.withValues(
                                                  alpha: isDark ? 0.34 : 0.90,
                                                ),
                                                width: 1.1,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _PressScale(
                                        pressedScale: 0.86,
                                        onTap: () => _onItemTapped(0),
                                        child: Center(
                                          child: _TabPopBounce(
                                            active: _selectedIndex == 0,
                                            child: _ThreadsHomeIcon(
                                              filled: _selectedIndex == 0,
                                              color: _selectedIndex == 0
                                                  ? activeIconColor
                                                  : inactiveIconColor,
                                              size: 24,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    _buildThreadsSvgItem(
                                      index: 1,
                                      unselectedSvgPath: AppIcons.lounge,
                                      selectedSvgPath: AppIcons.loungeFill,
                                      activeColor: activeIconColor,
                                      inactiveColor: inactiveIconColor,
                                    ),
                                    Expanded(
                                      child: _PressScale(
                                        pressedScale: 0.84,
                                        onTap: () => _onItemTapped(2),
                                        child: Center(
                                          child: _SlantedPlusIcon(
                                            color: activeIconColor,
                                            size: 22,
                                          ),
                                        ),
                                      ),
                                    ),
                                    _buildThreadsIconItem(
                                      index: 3,
                                      unselectedIcon: Icons.group_outlined,
                                      selectedIcon: Icons.group_rounded,
                                      activeColor: activeIconColor,
                                      inactiveColor: inactiveIconColor,
                                    ),
                                    _buildProfileTabItem(
                                      index: 4,
                                      teamColor: teamColor,
                                      isDark: isDark,
                                      activeColor: activeIconColor,
                                      inactiveColor: inactiveIconColor,
                                    ),
                                  ],
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
    );
  }

  Widget _buildProfileTabItem({
    required int index,
    required Color teamColor,
    required bool isDark,
    required Color activeColor,
    required Color inactiveColor,
  }) {
    final isSelected = _selectedIndex == index;
    final profileUrl = context.watch<ProfileProvider>().myProfileImage;
    final hasPhoto = profileUrl != null && profileUrl.trim().isNotEmpty;
    final ringColor = isSelected
        ? (isDark ? WHITE : teamColor)
        : (isDark ? WHITE.withValues(alpha: 0.45) : const Color(0xFFCBD5E1));

    return Expanded(
      child: _PressScale(
        pressedScale: 0.86,
        onTap: () => _onItemTapped(index),
        child: Center(
          child: _TabPopBounce(
            active: isSelected,
            child: hasPhoto
                ? Container(
                    width: 27,
                    height: 27,
                    padding: EdgeInsets.all(isSelected ? 1.8 : 0.8),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: ringColor,
                        width: isSelected ? 2.0 : 1.4,
                      ),
                    ),
                    child: ClipOval(
                      child: Image.network(
                        profileUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => SvgIcon(
                          assetPath: isSelected
                              ? AppIcons.personFill
                              : AppIcons.person,
                          width: 20,
                          height: 20,
                          color: isSelected ? activeColor : inactiveColor,
                        ),
                      ),
                    ),
                  )
                : SvgIcon(
                    assetPath: isSelected
                        ? AppIcons.personFill
                        : AppIcons.person,
                    width: 24,
                    height: 24,
                    color: isSelected ? activeColor : inactiveColor,
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildThreadsSvgItem({
    required int index,
    required String unselectedSvgPath,
    required String selectedSvgPath,
    required Color activeColor,
    required Color inactiveColor,
  }) {
    final isSelected = _selectedIndex == index;
    return Expanded(
      child: _PressScale(
        pressedScale: 0.86,
        onTap: () => _onItemTapped(index),
        child: Center(
          child: _TabPopBounce(
            active: isSelected,
            child: SvgIcon(
              assetPath: isSelected ? selectedSvgPath : unselectedSvgPath,
              width: 24,
              height: 24,
              color: isSelected ? activeColor : inactiveColor,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildThreadsIconItem({
    required int index,
    required IconData unselectedIcon,
    required IconData selectedIcon,
    required Color activeColor,
    required Color inactiveColor,
  }) {
    final isSelected = _selectedIndex == index;
    return Expanded(
      child: _PressScale(
        pressedScale: 0.86,
        onTap: () => _onItemTapped(index),
        child: Center(
          child: _TabPopBounce(
            active: isSelected,
            child: Icon(
              isSelected ? selectedIcon : unselectedIcon,
              size: 25,
              color: isSelected ? activeColor : inactiveColor,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFloatingSvgItem({
    required int index,
    required String label,
    required String unselectedSvgPath,
    required String selectedSvgPath,
    required Color activeColor,
  }) {
    final isSelected = _selectedIndex == index;
    final inactiveColor = context.isDarkMode
        ? GRAYSCALE_LABEL_400
        : const Color(0xFF94A3B8);
    final color = isSelected ? activeColor : inactiveColor;
    return Expanded(
      child: _PressScale(
        pressedScale: 0.90,
        onTap: () => _onItemTapped(index),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _TabPopBounce(
              active: isSelected,
              child: SvgIcon(
                assetPath: isSelected ? selectedSvgPath : unselectedSvgPath,
                width: 22,
                height: 22,
                color: color,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFloatingIconItem({
    required int index,
    required String label,
    required IconData unselectedIcon,
    required IconData selectedIcon,
    required Color activeColor,
  }) {
    final isSelected = _selectedIndex == index;
    final inactiveColor = context.isDarkMode
        ? GRAYSCALE_LABEL_400
        : const Color(0xFF94A3B8);
    final color = isSelected ? activeColor : inactiveColor;
    return Expanded(
      child: _PressScale(
        pressedScale: 0.90,
        onTap: () => _onItemTapped(index),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _TabPopBounce(
              active: isSelected,
              child: Icon(
                isSelected ? selectedIcon : unselectedIcon,
                size: 23,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ConvexTabBarPainter extends CustomPainter {
  final Color backgroundColor;
  final Color shadowColor;

  ConvexTabBarPainter({
    required this.backgroundColor,
    required this.shadowColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    const bumpWidth = 76.0;
    const bumpHeight = 13.0;
    final left = cx - bumpWidth / 2;
    final right = cx + bumpWidth / 2;

    final path = Path();
    path.moveTo(0, 0);
    path.lineTo(left, 0);
    path.cubicTo(
      left + bumpWidth * 0.25,
      0,
      cx - bumpWidth * 0.22,
      -bumpHeight,
      cx,
      -bumpHeight,
    );
    path.cubicTo(
      cx + bumpWidth * 0.22,
      -bumpHeight,
      right - bumpWidth * 0.25,
      0,
      right,
      0,
    );
    path.lineTo(w, 0);
    path.lineTo(w, h);
    path.lineTo(0, h);
    path.close();

    // 상단 그림자
    final shadowPaint = Paint()
      ..color = shadowColor
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    canvas.save();
    canvas.translate(0, -2);
    canvas.drawPath(path, shadowPaint);
    canvas.restore();

    // 본체 배경
    final fillPaint = Paint()
      ..color = backgroundColor
      ..style = PaintingStyle.fill;
    canvas.drawPath(path, fillPaint);
  }

  @override
  bool shouldRepaint(covariant ConvexTabBarPainter oldDelegate) =>
      oldDelegate.backgroundColor != backgroundColor ||
      oldDelegate.shadowColor != shadowColor;
}

class _PressScale extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  final double pressedScale;

  const _PressScale({
    required this.child,
    required this.onTap,
    this.pressedScale = 0.90,
  });

  @override
  State<_PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<_PressScale> {
  bool _pressing = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressing = true),
      onTapUp: (_) => setState(() => _pressing = false),
      onTapCancel: () => setState(() => _pressing = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressing ? widget.pressedScale : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

class _TabPopBounce extends StatefulWidget {
  final bool active;
  final Widget child;

  const _TabPopBounce({required this.active, required this.child});

  @override
  State<_TabPopBounce> createState() => _TabPopBounceState();
}

class _TabPopBounceState extends State<_TabPopBounce>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
    );
    _scale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(
          begin: 0.86,
          end: 1.18,
        ).chain(CurveTween(curve: Curves.easeOut)),
        weight: 45,
      ),
      TweenSequenceItem(
        tween: Tween(
          begin: 1.18,
          end: 1.0,
        ).chain(CurveTween(curve: Curves.easeOutCubic)),
        weight: 55,
      ),
    ]).animate(_controller);
  }

  @override
  void didUpdateWidget(covariant _TabPopBounce oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.active && widget.active) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Transform.scale(
          scale: _controller.isAnimating ? _scale.value : 1.0,
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

class _ThreadsHomeIcon extends StatelessWidget {
  final bool filled;
  final Color color;
  final double size;

  const _ThreadsHomeIcon({
    required this.filled,
    required this.color,
    this.size = 24,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _ThreadsHomePainter(filled: filled, color: color),
      ),
    );
  }
}

class _ThreadsHomePainter extends CustomPainter {
  final bool filled;
  final Color color;

  const _ThreadsHomePainter({required this.filled, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    // Pixel-matched proportions from reference silhouette (aspect w/h ≈ 1.03)
    final double iconW = size.width * 0.80;
    final double iconH = iconW / 1.03;
    final double dx = filled ? iconW * 0.12 : 0.0;
    final double dy = filled ? iconH * 0.12 : 0.0;
    final double ox = (size.width - iconW - dx) / 2;
    final double oy = (size.height - iconH - dy) / 2;

    Offset p(double nx, double ny, [double tx = 0, double ty = 0]) =>
        Offset(ox + tx + nx * iconW, oy + ty + ny * iconH);

    Path buildHousePath(double tx, double ty) {
      final path = Path();
      final start = p(0.394, 0.0, tx, ty);
      path.moveTo(start.dx, start.dy);

      // Broad rounded roof apex (y=0.00, x=0.394..0.606)
      final topR = p(0.606, 0.0, tx, ty);
      final topMidCtrl = p(0.50, -0.025, tx, ty);
      path.quadraticBezierTo(topMidCtrl.dx, topMidCtrl.dy, topR.dx, topR.dy);

      // Right roof slope curving into rounded shoulder (y=0.00..0.44)
      final rightRoofCtrl1 = p(0.73, 0.08, tx, ty);
      final rightRoofCtrl2 = p(0.92, 0.25, tx, ty);
      final rightShoulder = p(0.985, 0.34, tx, ty);
      path.cubicTo(
        rightRoofCtrl1.dx,
        rightRoofCtrl1.dy,
        rightRoofCtrl2.dx,
        rightRoofCtrl2.dy,
        rightShoulder.dx,
        rightShoulder.dy,
      );

      // Smooth shoulder transition into vertical right wall (y=0.34..0.44)
      final rightWallStart = p(1.0, 0.44, tx, ty);
      final rightShoulderCtrl = p(1.0, 0.38, tx, ty);
      path.quadraticBezierTo(
        rightShoulderCtrl.dx,
        rightShoulderCtrl.dy,
        rightWallStart.dx,
        rightWallStart.dy,
      );

      // Straight vertical right wall (y=0.44..0.75)
      final rightWallEnd = p(1.0, 0.75, tx, ty);
      path.lineTo(rightWallEnd.dx, rightWallEnd.dy);

      // Generous rounded bottom-right corner (y=0.75..1.00, x=1.00..0.788)
      final bottomR = p(0.788, 1.0, tx, ty);
      final brCtrl1 = p(1.0, 0.895, tx, ty);
      final brCtrl2 = p(0.915, 1.0, tx, ty);
      path.cubicTo(
        brCtrl1.dx,
        brCtrl1.dy,
        brCtrl2.dx,
        brCtrl2.dy,
        bottomR.dx,
        bottomR.dy,
      );

      // Flat bottom edge (x=0.788..0.212)
      final bottomL = p(0.212, 1.0, tx, ty);
      path.lineTo(bottomL.dx, bottomL.dy);

      // Generous rounded bottom-left corner (y=1.00..0.75, x=0.212..0.00)
      final leftWallEnd = p(0.0, 0.75, tx, ty);
      final blCtrl1 = p(0.085, 1.0, tx, ty);
      final blCtrl2 = p(0.0, 0.895, tx, ty);
      path.cubicTo(
        blCtrl1.dx,
        blCtrl1.dy,
        blCtrl2.dx,
        blCtrl2.dy,
        leftWallEnd.dx,
        leftWallEnd.dy,
      );

      // Straight vertical left wall (y=0.75..0.44)
      final leftWallStart = p(0.0, 0.44, tx, ty);
      path.lineTo(leftWallStart.dx, leftWallStart.dy);

      // Smooth shoulder transition into left roof slope (y=0.44..0.34)
      final leftShoulder = p(0.015, 0.34, tx, ty);
      final leftShoulderCtrl = p(0.0, 0.38, tx, ty);
      path.quadraticBezierTo(
        leftShoulderCtrl.dx,
        leftShoulderCtrl.dy,
        leftShoulder.dx,
        leftShoulder.dy,
      );

      // Left roof slope back to broad apex
      final leftRoofCtrl1 = p(0.08, 0.25, tx, ty);
      final leftRoofCtrl2 = p(0.27, 0.08, tx, ty);
      path.cubicTo(
        leftRoofCtrl1.dx,
        leftRoofCtrl1.dy,
        leftRoofCtrl2.dx,
        leftRoofCtrl2.dy,
        start.dx,
        start.dy,
      );
      path.close();
      return path;
    }

    if (filled) {
      final strokePaint = Paint()
        ..color = const Color(0xFF0E1014)
        ..isAntiAlias = true
        ..style = PaintingStyle.stroke
        ..strokeWidth = iconW * 0.055
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      // Back offset yellow layer
      final backPath = buildHousePath(dx, dy);
      canvas.drawPath(
        backPath,
        Paint()
          ..color = const Color(0xFFC3B734)
          ..isAntiAlias = true
          ..style = PaintingStyle.fill,
      );
      canvas.drawPath(backPath, strokePaint);

      // Front solid layer with thin crisp outline
      final frontPath = buildHousePath(0, 0);
      canvas.drawPath(
        frontPath,
        Paint()
          ..color = color
          ..isAntiAlias = true
          ..style = PaintingStyle.fill,
      );
      canvas.drawPath(frontPath, strokePaint);
    } else {
      final outlinePath = buildHousePath(0, 0);
      canvas.drawPath(
        outlinePath,
        Paint()
          ..color = color
          ..isAntiAlias = true
          ..style = PaintingStyle.stroke
          ..strokeWidth = iconW * 0.095
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ThreadsHomePainter oldDelegate) {
    return oldDelegate.filled != filled || oldDelegate.color != color;
  }
}

class _SlantedPlusIcon extends StatelessWidget {
  final Color color;
  final double size;

  const _SlantedPlusIcon({required this.color, this.size = 22});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _SlantedPlusPainter(color: color)),
    );
  }
}

class _SlantedPlusPainter extends CustomPainter {
  final Color color;

  const _SlantedPlusPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final thickness = w * 0.125;
    final armLength = w * 0.82;
    final r = Radius.circular(thickness * 0.18);

    canvas.save();
    canvas.translate(w / 2, h / 2);
    // Subtle italic skew matching the reference upload '+' glyph
    canvas.transform(Matrix4.skewX(-0.18).storage);

    final paint = Paint()
      ..color = color
      ..isAntiAlias = true
      ..style = PaintingStyle.fill;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset.zero,
          width: armLength,
          height: thickness,
        ),
        r,
      ),
      paint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset.zero,
          width: thickness,
          height: armLength,
        ),
        r,
      ),
      paint,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SlantedPlusPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
