import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/model/post_model.dart';
import 'package:lockerroom/model/team_model.dart';
import 'package:lockerroom/page/myPage/quiz_trophy_page.dart';
import 'package:lockerroom/page/my_post/user_post_page.dart';
import 'package:lockerroom/page/follow/follow_list_page.dart';
import 'package:lockerroom/provider/block_provider.dart';
import 'package:lockerroom/provider/feed_provider.dart';
import 'package:lockerroom/provider/follow_provider.dart';
import 'package:lockerroom/provider/user_provider.dart';
import 'package:lockerroom/widgets/ilu_user_avatar.dart';
import 'package:provider/provider.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:lockerroom/widgets/liquid_glass_ui.dart';

class UserDetailPage extends StatefulWidget {
  final String userId;
  const UserDetailPage({super.key, required this.userId});

  @override
  State<UserDetailPage> createState() => _UserDetailPageState();
}

class _UserDetailPageState extends State<UserDetailPage> {
  String timeAgo(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inSeconds < 60) return '${diff.inSeconds}s 전';
    if (diff.inMinutes < 60) return '${diff.inMinutes}분 전';
    if (diff.inHours < 24) return '${diff.inHours}시간 전';
    if (diff.inDays < 7) return '${diff.inDays}일 전';
    final mm = date.month.toString().padLeft(2, '0');
    final dd = date.day.toString().padLeft(2, '0');
    return date.year == now.year ? '$mm.$dd' : '${date.year}.$mm.$dd';
  }

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => context.read<FollowProvider>().loadFollowingStatus(widget.userId),
    );
  }

  // @override
  // void didUpdateWidget(covariant UserDetailPage oldWidget) {
  //   super.didUpdateWidget(oldWidget);
  //   if (oldWidget.userId != widget.userId) {
  //     Future.microtask(
  //       () => context.read<FollowProvider>().loadFollowingStatus(widget.userId),
  //     );
  //   }
  // }

  @override
  Widget build(BuildContext context) {
    final fp = context.watch<FollowProvider>();
    final tp = context.watch<TeamProvider>();
    final teamColor = tp.selectedTeam?.color;
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;

    if (currentUserId == null || widget.userId.isEmpty) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('로그인이 필요하거나 잘못된 사용자 정보입니다')),
      );
    }

    // 현재 사용자가 이 프로필의 소유자에게 차단당했는지 확인
    return StreamBuilder<bool>(
      stream: context.read<BlockProvider>().getBlockedByStream(
        currentUserId,
        widget.userId,
      ),
      builder: (context, blockedSnapshot) {
        // 차단당했으면 접근 불가 화면 표시
        if (blockedSnapshot.data == true) {
          return Scaffold(
            backgroundColor: context.bgColor,
            appBar: AppBar(
              backgroundColor: context.bgColor,
              foregroundColor: context.textPrimary,
              title: const Text('프로필'),
            ),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.block,
                      size: 64,
                      color: context.textMuted,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      '이 프로필에 접근할 수 없습니다',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: context.textPrimary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '사용자가 회원님을 차단했습니다',
                      style: TextStyle(
                        fontSize: 14,
                        color: context.textSecondary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>?>(
          stream: widget.userId.isEmpty
              ? Stream.value(null)
              : FirebaseFirestore.instance
                    .collection('users')
                    .doc(widget.userId)
                    .snapshots(),
          builder: (context, snap) {
            if (snap.hasError) {
              return Scaffold(
                backgroundColor: context.bgColor,
                appBar: AppBar(
                  backgroundColor: context.bgColor,
                  foregroundColor: context.textPrimary,
                  elevation: 0,
                  scrolledUnderElevation: 0,
                  title: const Text('프로필'),
                ),
                body: Center(
                  child: Text(
                    '프로필을 불러오지 못했어요.',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: context.textSecondary,
                    ),
                  ),
                ),
              );
            }
            if (!snap.hasData) {
              final color =
                  context.read<TeamProvider>().selectedTeam?.color ?? BUTTON;
              return Scaffold(
                backgroundColor: context.bgColor,
                appBar: AppBar(
                  backgroundColor: context.bgColor,
                  foregroundColor: context.textPrimary,
                  elevation: 0,
                  scrolledUnderElevation: 0,
                  title: const Text('프로필'),
                ),
                body: Center(child: CircularProgressIndicator(color: color)),
              );
            }
            if (snap.data == null || !snap.data!.exists) {
              return Scaffold(
                backgroundColor: context.bgColor,
                appBar: AppBar(
                  backgroundColor: context.bgColor,
                  foregroundColor: context.textPrimary,
                  elevation: 0,
                  scrolledUnderElevation: 0,
                  title: const Text('프로필'),
                ),
                body: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: context.surfaceAltColor,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.person_off_outlined,
                            size: 26,
                            color: context.textMuted,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '프로필을 찾을 수 없어요',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: context.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          '탈퇴했거나 삭제된 계정일 수 있어요.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: context.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }
            final data = snap.data!.data() ?? {};
            final nickName = (data['userNickName'] as String?) ?? '';
            final userName = (data['name'] as String?) ?? '';
            final teamName = (data['team'] as String?)?.trim() ?? '';

            final teams = context.read<TeamProvider>().getTeam('team');
            TeamModel? teamModel;
            if (teamName.isNotEmpty) {
              try {
                teamModel = teams.firstWhere(
                  (t) => t.name == teamName || t.symplename == teamName,
                );
              } catch (_) {}
            }
            final birthYear = data['birthYear'] == null
                ? null
                : (data['birthYear'] as num).toInt();
            final imageUrl = (data['profileImage'] as String?) ?? '';
            final activeTeamColor = teamModel?.color ?? teamColor ?? BUTTON;
            final isOtherUser =
                widget.userId != FirebaseAuth.instance.currentUser?.uid &&
                widget.userId.isNotEmpty;

            return DefaultTabController(
              length: 2,
              child: Scaffold(
                backgroundColor: context.bgColor,
                appBar: AppBar(
                  backgroundColor: context.bgColor,
                  foregroundColor: context.textPrimary,
                  scrolledUnderElevation: 0,
                  centerTitle: false,
                  titleSpacing: 0,
                  title: Row(
                    children: [
                      Flexible(
                        child: Text(
                          nickName,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: context.textPrimary,
                            letterSpacing: -0.4,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: activeTeamColor,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: activeTeamColor.withValues(alpha: 0.25),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Text(
                          teamName,
                          style: const TextStyle(
                            color: WHITE,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                body: Column(
                  children: [
                    // 프로필 히어로 라운지 카드 (내 정보 페이지와 통일)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                      child: Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: context.cardColor,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: context.borderColor,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: BLACK.withValues(alpha: 0.04),
                              blurRadius: 16,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(3),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: activeTeamColor.withValues(
                                        alpha: 0.3,
                                      ),
                                      width: 2.2,
                                    ),
                                  ),
                                  child: CircleAvatar(
                                    backgroundColor: context.surfaceAltColor,
                                    radius: 38,
                                    backgroundImage: imageUrl.isNotEmpty
                                        ? NetworkImage(imageUrl)
                                        : null,
                                    child: imageUrl.isEmpty
                                        ? IluInitialAvatar(
                                            name: nickName,
                                            size: 76,
                                            userId: widget.userId,
                                          )
                                        : null,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Flexible(
                                            child: Text(
                                              nickName,
                                              style: TextStyle(
                                                fontSize: 18,
                                                fontWeight: FontWeight.w800,
                                                color: context.textPrimary,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 7,
                                              vertical: 2.5,
                                            ),
                                            decoration: BoxDecoration(
                                              color: activeTeamColor.withValues(
                                                alpha: 0.14,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              teamModel != null
                                                  ? '${teamModel.name} 직관러'
                                                  : 'KBO 직관러',
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w800,
                                                color: context.readableColor(
                                                  activeTeamColor,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        [
                                          if (userName.isNotEmpty) userName,
                                          if (birthYear != null) '$birthYear년생',
                                          teamModel?.stadium ?? 'ILU 라운지',
                                        ].join(' · '),
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: context.textSecondary,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      if (isOtherUser) ...[
                                        const SizedBox(height: 10),
                                        StreamBuilder<bool>(
                                          stream: context
                                              .read<BlockProvider>()
                                              .getBlockedByStream(
                                                FirebaseAuth
                                                        .instance
                                                        .currentUser
                                                        ?.uid ??
                                                    '',
                                                widget.userId,
                                              ),
                                          builder: (context, snapshot) {
                                            final isBlockedByTarget =
                                                snapshot.data ?? false;
                                            if (isBlockedByTarget) {
                                              return Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 10,
                                                      vertical: 6,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color:
                                                      context.surfaceAltColor,
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                ),
                                                child: Text(
                                                  '이 사용자가 회원님을 차단했습니다',
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w700,
                                                    color:
                                                        context.textSecondary,
                                                  ),
                                                ),
                                              );
                                            }
                                            final isFollowing = fp
                                                .isFollowingUser(widget.userId);
                                            return Row(
                                              children: [
                                                Expanded(
                                                  child: InkWell(
                                                    onTap: () {
                                                      fp.toggleFollow(
                                                        widget.userId,
                                                      );
                                                    },
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          10,
                                                        ),
                                                    child: Container(
                                                      padding:
                                                          const EdgeInsets.symmetric(
                                                            vertical: 7,
                                                          ),
                                                      decoration: BoxDecoration(
                                                        color: isFollowing
                                                            ? context
                                                                  .surfaceAltColor
                                                            : activeTeamColor,
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              10,
                                                            ),
                                                        border: isFollowing
                                                            ? Border.all(
                                                                color: context
                                                                    .borderColor,
                                                              )
                                                            : null,
                                                      ),
                                                      child: Center(
                                                        child: Text(
                                                          isFollowing
                                                              ? '팔로잉'
                                                              : '팔로우',
                                                          style: TextStyle(
                                                            fontSize: 12,
                                                            fontWeight:
                                                                FontWeight.w800,
                                                            color: isFollowing
                                                                ? context
                                                                      .textPrimary
                                                                : WHITE,
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                InkWell(
                                                  onTap: () {
                                                    showMenu<String>(
                                                      context: context,
                                                      position:
                                                          const RelativeRect.fromLTRB(
                                                            300,
                                                            220,
                                                            40,
                                                            0,
                                                          ),
                                                      color: context.cardColor,
                                                      shape: RoundedRectangleBorder(
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              14,
                                                            ),
                                                      ),
                                                      items: const [
                                                        PopupMenuItem(
                                                          value: 'report',
                                                          child: Text(
                                                            '사용자 신고',
                                                            style: TextStyle(
                                                              color:
                                                                  RED_DANGER_TEXT_50,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .bold,
                                                            ),
                                                          ),
                                                        ),
                                                        PopupMenuItem(
                                                          value: 'block',
                                                          child: Text(
                                                            '사용자 차단',
                                                            style: TextStyle(
                                                              color:
                                                                  RED_DANGER_TEXT_50,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .bold,
                                                            ),
                                                          ),
                                                        ),
                                                      ],
                                                    ).then((value) {
                                                      if (value == 'block') {
                                                        final uid = FirebaseAuth
                                                            .instance
                                                            .currentUser
                                                            ?.uid;
                                                        if (uid == null) return;
                                                        _showBlockConfirmDialog(
                                                          context,
                                                          nickName,
                                                          widget.userId,
                                                          uid,
                                                        );
                                                      } else if (value ==
                                                          'report') {
                                                        _showUserReportDialog(
                                                          context,
                                                          nickName,
                                                          widget.userId,
                                                        );
                                                      }
                                                    });
                                                  },
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                  child: Container(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 12,
                                                          vertical: 7,
                                                        ),
                                                    decoration: BoxDecoration(
                                                      color: context
                                                          .surfaceAltColor,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            10,
                                                          ),
                                                      border: Border.all(
                                                        color:
                                                            context.borderColor,
                                                      ),
                                                    ),
                                                    child: Text(
                                                      '더보기',
                                                      style: TextStyle(
                                                        fontSize: 12,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color: context
                                                            .textSecondary,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            );
                                          },
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 16),

                            // 정돈된 3열 스탯 박스 (게시물 | 팔로워 | 팔로잉)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                vertical: 12,
                                horizontal: 8,
                              ),
                              decoration: BoxDecoration(
                                color: context.surfaceAltColor,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: context.borderColor,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: StreamBuilder<List<PostModel>>(
                                      stream: context
                                          .read<FeedProvider>()
                                          .listenUserPosts(widget.userId),
                                      builder: (context, snapshot) {
                                        final count =
                                            (snapshot.data ?? const []).length;
                                        return _buildStatColumn(
                                          count: count,
                                          label: '게시물',
                                        );
                                      },
                                    ),
                                  ),
                                  Container(
                                    width: 1,
                                    height: 28,
                                    color: context.dividerColor,
                                  ),
                                  Expanded(
                                    child: StreamBuilder<int>(
                                      stream: fp.getFollowersCountStream(
                                        widget.userId,
                                      ),
                                      builder: (context, snpshot) {
                                        final count = snpshot.data ?? 0;
                                        return GestureDetector(
                                          behavior: HitTestBehavior.opaque,
                                          onTap: () {
                                            Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                settings: const RouteSettings(name: '팔로우_목록'),
                                                builder: (context) =>
                                                    FollowListPage(
                                                      userId: widget.userId,
                                                      initialIndex: 0,
                                                    ),
                                              ),
                                            );
                                          },
                                          child: _buildStatColumn(
                                            count: count,
                                            label: '팔로워',
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                  Container(
                                    width: 1,
                                    height: 28,
                                    color: context.dividerColor,
                                  ),
                                  Expanded(
                                    child: StreamBuilder<int>(
                                      stream: fp.getFollowCountStream(
                                        widget.userId,
                                      ),
                                      builder: (context, snpshot) {
                                        final count = snpshot.data ?? 0;
                                        return GestureDetector(
                                          behavior: HitTestBehavior.opaque,
                                          onTap: () {
                                            Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                settings: const RouteSettings(name: '팔로우_목록'),
                                                builder: (context) =>
                                                    FollowListPage(
                                                      userId: widget.userId,
                                                      initialIndex: 1,
                                                    ),
                                              ),
                                            );
                                          },
                                          child: _buildStatColumn(
                                            count: count,
                                            label: '팔로잉',
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // 세그먼트 캡슐 탭바 (게시글 / 트로피)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Container(
                        height: 46,
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: context.cardColor,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: context.borderColor,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: BLACK.withValues(alpha: 0.03),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: TabBar(
                          indicator: BoxDecoration(
                            color: activeTeamColor,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: activeTeamColor.withValues(alpha: 0.25),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          indicatorSize: TabBarIndicatorSize.tab,
                          dividerColor: Colors.transparent,
                          labelColor: WHITE,
                          unselectedLabelColor: context.textSecondary,
                          labelStyle: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                          unselectedLabelStyle: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                          tabs: const [
                            Tab(text: '게시글'),
                            Tab(text: '트로피'),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 8),

                    Expanded(
                      child: TabBarView(
                        children: [
                          UserPostPage(userId: widget.userId),
                          QuizTrophyPage(userId: widget.userId),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildStatColumn({required int count, required String label}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$count',
          style: GoogleFonts.bebasNeue(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: context.textPrimary,
            height: 1.0,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: context.textSecondary,
          ),
        ),
      ],
    );
  }

  void _showBlockConfirmDialog(
    BuildContext context,
    String userNickName,
    String userId,
    String currentUserId,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              // 상단 바
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: sheetContext.borderColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 24),

              // 제목
              Text(
                '${userNickName}님을\n차단하시겠어요?',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  height: 1.4,
                  color: sheetContext.textPrimary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),

              // 설명 텍스트
              Text(
                '이 사람이 만든 다른 계정과 앞으로 만드는 모든 계정이 함께 차단됩니다. 언제든지 차단을 해제할 수 있습니다.',
                style: TextStyle(
                  fontSize: 13,
                  color: sheetContext.textSecondary,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 20),

              // 차단 효과 설명
              _buildBlockEffectItem(
                icon: Icons.search_off,
                title: '게시물 및 프로필 숨김',
                description: '해당 사용자는 회원님의 프로필과 게시물을 찾을 수 없습니다.',
              ),
              SizedBox(height: 16),

              _buildBlockEffectItem(
                icon: Icons.comment,
                title: '상호작용 차단',
                description: '해당 사용자가 남긴 댓글은 회원님에게 보이지 않습니다.',
              ),
              SizedBox(height: 16),

              _buildBlockEffectItem(
                icon: Icons.mail,
                title: '메시지 차단',
                description: '해당 사용자는 직접 메시지를 보낼 수 없습니다.',
              ),
              SizedBox(height: 16),

              _buildBlockEffectItem(
                icon: Icons.notifications_off,
                title: '상대방에게 알림 없음',
                description: '상대방에게 회원님이 차단했다는 사실을 알리지 않습니다.',
              ),
              SizedBox(height: 28),

              // 버튼
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        padding: EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          border: Border.all(color: context.borderColor),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Center(
                          child: Text(
                            '취소',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: context.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: GestureDetector(
                      onTap: () async {
                        await context.read<BlockProvider>().blockUser(
                          currentUserId: currentUserId,
                          targetUserId: userId,
                        );
                        if (!mounted) return;
                        Navigator.pop(context);
                        Navigator.pop(context);
                        LiquidGlassToast.show(context, '${userNickName}님을 차단했습니다', type: LiquidGlassToastType.success, duration: Duration(seconds: 2));
                      },
                      child: Container(
                        padding: EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          color: RED_DANGER_TEXT_50,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Center(
                          child: Text(
                            '차단',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: WHITE,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBlockEffectItem({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 24, color: context.textSecondary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: context.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                description,
                style: TextStyle(
                  fontSize: 12,
                  color: context.textSecondary,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showUserReportDialog(
    BuildContext context,
    String targetNickName,
    String targetUserId,
  ) {
    final TextEditingController reportController = TextEditingController();
    final List<String> reportReasons = [
      '스팸 및 광고',
      '부적절한 콘텐츠',
      '혐오 표현',
      '욕설 및 음란물',
      '개인정보 침해',
      '기타',
    ];
    String selectedReason = reportReasons[0];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
            left: 20,
            right: 20,
            top: 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: sheetContext.borderColor,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  '사용자 신고',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: sheetContext.textPrimary,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  '신고 사유를 선택해주세요',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: sheetContext.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                ...reportReasons.map((reason) {
                  final accent = sheetContext.readableColor(BUTTON);
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        selectedReason = reason;
                      });
                    },
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: selectedReason == reason
                              ? accent
                              : sheetContext.borderColor,
                          width: selectedReason == reason ? 2 : 1,
                        ),
                        borderRadius: BorderRadius.circular(8),
                        color: selectedReason == reason
                            ? accent.withValues(alpha: 0.12)
                            : Colors.transparent,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              reason,
                              style: TextStyle(color: sheetContext.textPrimary),
                            ),
                          ),
                          if (selectedReason == reason)
                            Icon(Icons.check, color: accent),
                        ],
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 16),
                Text(
                  '추가 설명 (선택사항)',
                  style: TextStyle(
                    fontSize: 12,
                    color: sheetContext.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: reportController,
                  maxLines: 3,
                  style: TextStyle(color: sheetContext.textPrimary),
                  decoration: InputDecoration(
                    hintText: '자세한 내용을 입력해주세요',
                    hintStyle: TextStyle(color: sheetContext.textMuted),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: sheetContext.borderColor),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(
                        color: sheetContext.readableColor(BUTTON),
                      ),
                    ),
                  ),
                ),
                SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          padding: EdgeInsets.symmetric(vertical: 14),
                          decoration: BoxDecoration(
                            border: Border.all(color: GRAYSCALE_LABEL_300),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Center(
                            child: Text(
                              '취소',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: GRAYSCALE_LABEL_900,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: GestureDetector(
                        onTap: () async {
                          final userProvider = context.read<UserProvider>();
                          final currentUser = FirebaseAuth.instance.currentUser;
                          if (currentUser == null) return;

                          try {
                            await userProvider.reportUser(
                              targetUserId: targetUserId,
                              targetUserNickName: targetNickName,
                              reporterUserId: currentUser.uid,
                              reporterUserNickName:
                                  currentUser.displayName ?? '익명',
                              reason: selectedReason,
                              details: reportController.text,
                            );

                            if (context.mounted) {
                              Navigator.pop(context);
                              LiquidGlassToast.show(context, '사용자 신고가 접수되었습니다', type: LiquidGlassToastType.success, duration: Duration(seconds: 2));
                            }
                          } catch (e) {
                            if (context.mounted) {
                              LiquidGlassToast.show(context, '신고 접수 중 오류가 발생했습니다', type: LiquidGlassToastType.error, duration: Duration(seconds: 2));
                            }
                          }
                        },
                        child: Container(
                          padding: EdgeInsets.symmetric(vertical: 14),
                          decoration: BoxDecoration(
                            color: RED_DANGER_TEXT_50,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Center(
                            child: Text(
                              '신고하기',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: WHITE,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
