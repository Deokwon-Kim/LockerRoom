import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/page/intution_record/analysis_page.dart';
import 'package:lockerroom/page/intution_record/intution_record_list_page.dart';
import 'package:lockerroom/page/intution_record/win_rate_page.dart';
import 'package:lockerroom/page/seat_view/seat_view_feed_page.dart';
import 'package:lockerroom/provider/intution_record_list_provider.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:lockerroom/widgets/liquid_glass_tab_bar.dart';
import 'package:lockerroom/widgets/svg_icon.dart';
import 'package:provider/provider.dart';

class IntutionTabBar extends StatefulWidget {
  final int initialIndex;
  const IntutionTabBar({super.key, this.initialIndex = 0});

  @override
  State<IntutionTabBar> createState() => _IntutionTabBarState();
}

class _IntutionTabBarState extends State<IntutionTabBar> {
  int _selectedIndex = 0;
  bool _isBottomBarVisible = true;

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialIndex;
  }

  void _onItemTapped(int index) {
    HapticFeedback.selectionClick();
    setState(() {
      _selectedIndex = index;
      _isBottomBarVisible = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final initialStadium = context.read<TeamProvider>().selectedTeam?.stadium;
    final pages = [
      WinRatePage(),
      IntutionRecordListPage(),
      AnalysisPage(),
      SeatViewFeedPage(initialStadium: initialStadium),
    ];

    final isDark = context.isDarkMode;
    final activeIconColor = isDark ? WHITE : const Color(0xFF111827);
    final inactiveIconColor = isDark
        ? WHITE.withValues(alpha: 0.68)
        : const Color(0xFF64748B);

    return ChangeNotifierProvider(
      create: (_) => IntutionRecordListProvider()..subscribe(),
      child: Scaffold(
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
              unselectedIcon: CupertinoIcons.graph_circle,
              selectedIcon: CupertinoIcons.graph_circle_fill,
              activeColor: activeIconColor,
              inactiveColor: inactiveIconColor,
              size: 24,
            ),
            _buildIconItem(
              index: 3,
              unselectedIcon: Icons.photo_camera_front_outlined,
              selectedIcon: Icons.photo_camera_front_rounded,
              activeColor: activeIconColor,
              inactiveColor: inactiveIconColor,
              size: 24,
            ),
          ],
        ),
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
