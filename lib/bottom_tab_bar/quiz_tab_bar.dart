import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/page/quiz/my_badge_page.dart';
import 'package:lockerroom/page/quiz/quiz_loby_page.dart';
import 'package:lockerroom/page/quiz/quiz_ranking_page.dart';
import 'package:lockerroom/page/quiz/quiz_record_page.dart';
import 'package:lockerroom/services/analytics_screen_service.dart';
import 'package:lockerroom/widgets/liquid_glass_tab_bar.dart';
import 'package:lockerroom/widgets/svg_icon.dart';

class QuizTabBar extends StatefulWidget {
  final int initialIndex;
  const QuizTabBar({super.key, this.initialIndex = 0});

  @override
  State<QuizTabBar> createState() => _QuizTabBarState();
}

class _QuizTabBarState extends State<QuizTabBar> {
  int _selectedIndex = 0;
  bool _isBottomBarVisible = true;

  static const List<String> _screenNames = [
    '퀴즈_로비',
    '퀴즈_기록',
    '퀴즈_뱃지',
    '퀴즈_랭킹',
  ];

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialIndex;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      AppScreenAnalytics.logScreen(
        _screenNames[_selectedIndex.clamp(0, _screenNames.length - 1)],
        screenClass: 'QuizTabBar',
      );
    });
  }

  void _onItemTapped(int index) {
    HapticFeedback.selectionClick();
    setState(() {
      _selectedIndex = index;
      _isBottomBarVisible = true;
    });
    AppScreenAnalytics.logScreen(
      _screenNames[index.clamp(0, _screenNames.length - 1)],
      screenClass: 'QuizTabBar',
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      QuizLobyPage(isBottomBarVisible: _isBottomBarVisible),
      QuizRecordPage(),
      MyBadgePage(),
      QuizRankingPage(),
    ];

    final isDark = context.isDarkMode;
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
              _isBottomBarVisible) {
            setState(() => _isBottomBarVisible = false);
          } else if (notification.direction == ScrollDirection.forward &&
              !_isBottomBarVisible) {
            setState(() => _isBottomBarVisible = true);
          }
          return false;
        },
        child: pages[_selectedIndex],
      ),
      bottomNavigationBar: LiquidGlassCapsuleBar(
        selectedIndex: _selectedIndex,
        isVisible: _isBottomBarVisible,
        items: [
          Expanded(
            child: LiquidGlassPressScale(
              onTap: () => _onItemTapped(0),
              child: Center(
                child: LiquidGlassTabPopBounce(
                  active: _selectedIndex == 0,
                  child: LiquidGlassHomeIcon(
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
          _buildSvgItem(
            index: 1,
            unselectedSvgPath: AppIcons.person,
            selectedSvgPath: AppIcons.personFill,
            activeColor: activeIconColor,
            inactiveColor: inactiveIconColor,
          ),
          _buildIconItem(
            index: 2,
            unselectedIcon: Icons.military_tech_outlined,
            selectedIcon: Icons.military_tech_rounded,
            activeColor: activeIconColor,
            inactiveColor: inactiveIconColor,
            size: 25,
          ),
          _buildIconItem(
            index: 3,
            unselectedIcon: CupertinoIcons.chart_bar,
            selectedIcon: CupertinoIcons.chart_bar_fill,
            activeColor: activeIconColor,
            inactiveColor: inactiveIconColor,
            size: 23,
          ),
        ],
      ),
    );
  }

  Widget _buildIconItem({
    required int index,
    required IconData unselectedIcon,
    required IconData selectedIcon,
    required Color activeColor,
    required Color inactiveColor,
    double size = 24,
  }) {
    final isSelected = _selectedIndex == index;
    return Expanded(
      child: LiquidGlassPressScale(
        onTap: () => _onItemTapped(index),
        child: Center(
          child: LiquidGlassTabPopBounce(
            active: isSelected,
            child: Icon(
              isSelected ? selectedIcon : unselectedIcon,
              color: isSelected ? activeColor : inactiveColor,
              size: size,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSvgItem({
    required int index,
    required String unselectedSvgPath,
    required String selectedSvgPath,
    required Color activeColor,
    required Color inactiveColor,
  }) {
    final isSelected = _selectedIndex == index;
    return Expanded(
      child: LiquidGlassPressScale(
        onTap: () => _onItemTapped(index),
        child: Center(
          child: LiquidGlassTabPopBounce(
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
}
