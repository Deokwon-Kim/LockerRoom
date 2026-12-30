import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/page/follow/follower_list_page.dart';
import 'package:lockerroom/page/follow/following_list_page.dart';
import 'package:lockerroom/provider/follow_provider.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:lockerroom/provider/user_provider.dart';
import 'package:provider/provider.dart';

class FollowListPage extends StatelessWidget {
  final String userId;
  final int initialIndex;

  const FollowListPage({
    super.key,
    required this.userId,
    this.initialIndex = 0,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final bg = isDark ? const Color(0xFF0B1120) : const Color(0xFFF9FAFC);
    final surface = isDark ? const Color(0xFF162138) : Colors.white;
    final border = isDark ? const Color(0xFF2A3A5C) : const Color(0xFFE2E8F0);
    final ink = isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0D1526);
    final muted = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final teamColor =
        context.watch<TeamProvider>().selectedTeam?.color ??
        const Color(0xFF131230);
    final indicatorColor = isDark ? const Color(0xFFF8FAFC) : teamColor;

    final fp = context.watch<FollowProvider>();
    final currentUser = FirebaseAuth.instance.currentUser;
    final isSelf = userId == currentUser?.uid;

    return DefaultTabController(
      length: 2,
      initialIndex: initialIndex.clamp(0, 1),
      child: Scaffold(
        backgroundColor: bg,
        appBar: AppBar(
          backgroundColor: surface,
          foregroundColor: ink,
          scrolledUnderElevation: 0,
          centerTitle: false,
          titleSpacing: 0,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text.rich(
                TextSpan(
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                    color: muted,
                  ),
                  children: const [
                    TextSpan(
                      text: 'ilu',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                    TextSpan(text: ' FRIENDS'),
                  ],
                ),
              ),
              const SizedBox(height: 1),
              if (isSelf)
                Text(
                  context.watch<UserProvider>().nickname ??
                      (currentUser?.displayName ?? '사용자'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                    letterSpacing: -0.3,
                    color: ink,
                  ),
                )
              else
                StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                  stream: FirebaseFirestore.instance
                      .collection('users')
                      .doc(userId)
                      .snapshots(),
                  builder: (context, snap) {
                    final data = snap.data?.data();
                    final name =
                        (data?['userNickName'] as String?)?.trim().isNotEmpty ==
                                true
                            ? data!['userNickName'] as String
                            : (data?['username'] as String? ?? '사용자');
                    return Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                        letterSpacing: -0.3,
                        color: ink,
                      ),
                    );
                  },
                ),
            ],
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(48),
            child: Container(
              decoration: BoxDecoration(
                color: surface,
                border: Border(bottom: BorderSide(color: border)),
              ),
              child: TabBar(
                indicatorColor: indicatorColor,
                indicatorWeight: 3,
                indicatorSize: TabBarIndicatorSize.tab,
                labelColor: ink,
                unselectedLabelColor: muted,
                dividerColor: Colors.transparent,
                tabs: [
                  _buildCountTab(
                    label: '팔로워',
                    stream: fp.getFollowersCountStream(userId),
                  ),
                  _buildCountTab(
                    label: '팔로잉',
                    stream: fp.getFollowCountStream(userId),
                  ),
                ],
              ),
            ),
          ),
        ),
        body: TabBarView(
          children: [
            FollowerListPage(userId: userId),
            FollowingListPage(userId: userId),
          ],
        ),
      ),
    );
  }

  Widget _buildCountTab({
    required String label,
    required Stream<int> stream,
  }) {
    return Tab(
      height: 47,
      child: StreamBuilder<int>(
        stream: stream,
        builder: (context, snapshot) {
          final countText = snapshot.hasData ? '${snapshot.data}' : '-';
          return Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                countText,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
