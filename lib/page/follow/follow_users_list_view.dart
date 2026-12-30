import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/model/user_model.dart';
import 'package:lockerroom/page/myPage/user_detail_page.dart';
import 'package:lockerroom/provider/block_provider.dart';
import 'package:lockerroom/provider/follow_provider.dart';
import 'package:lockerroom/provider/profile_provider.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:lockerroom/widgets/ilu_user_avatar.dart';
import 'package:provider/provider.dart';

class FollowUsersListView extends StatefulWidget {
  final String userId;
  final bool isFollowers;

  const FollowUsersListView({
    super.key,
    required this.userId,
    required this.isFollowers,
  });

  @override
  State<FollowUsersListView> createState() => _FollowUsersListViewState();
}

class _FollowUsersListViewState extends State<FollowUsersListView>
    with AutomaticKeepAliveClientMixin {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  BlockProvider? _blockProvider;
  VoidCallback? _blockListener;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final followProvider = context.read<FollowProvider>();
      _blockProvider = context.read<BlockProvider>();
      followProvider.setBlockedUsers(_blockProvider!.blockedUserIds);
      _blockListener = () {
        if (mounted) {
          context.read<FollowProvider>().setBlockedUsers(
            _blockProvider!.blockedUserIds,
          );
        }
      };
      _blockProvider!.addListener(_blockListener!);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    if (_blockListener != null && _blockProvider != null) {
      _blockProvider!.removeListener(_blockListener!);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final isDark = context.isDarkMode;
    final bg = isDark ? const Color(0xFF0B1120) : const Color(0xFFF9FAFC);
    final surface = isDark ? const Color(0xFF162138) : Colors.white;
    final surfaceAlt = isDark ? const Color(0xFF1F2D4A) : const Color(0xFFF1F5F9);
    final border = isDark ? const Color(0xFF2A3A5C) : const Color(0xFFE2E8F0);
    final ink = isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0D1526);
    final sub = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final muted = isDark ? const Color(0xFF64748B) : const Color(0xFF94A3B8);
    final accent =
        context.watch<TeamProvider>().selectedTeam?.color ??
        const Color(0xFF131230);
    final labelBase = widget.isFollowers ? '팔로워' : '팔로잉';
    final stream = widget.isFollowers
        ? context.read<FollowProvider>().followersUsers(widget.userId)
        : context.read<FollowProvider>().followingUsers(widget.userId);
    final blockedIds = context.watch<BlockProvider>().blockedUserIds;

    return ColoredBox(
      color: bg,
      child: StreamBuilder<List<UserModel>>(
        stream: stream,
        builder: (context, snapshot) {
          final isLoading = !snapshot.hasData;
          final rawUsers = snapshot.data ?? const <UserModel>[];
          final visibleUsers = rawUsers
              .where((u) => !blockedIds.contains(u.uid))
              .toList();
          final trimmedQuery = _query.trim().toLowerCase();
          final profileProvider = context.watch<ProfileProvider>();
          final filtered = trimmedQuery.isEmpty
              ? visibleUsers
              : visibleUsers.where((u) {
                  final team =
                      (profileProvider.userTeams[u.uid] ?? '').toLowerCase();
                  return u.userNickName.toLowerCase().contains(trimmedQuery) ||
                      team.contains(trimmedQuery);
                }).toList();

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 검색창
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                child: TextField(
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  cursorColor: ink,
                  onChanged: (value) => setState(() => _query = value),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: ink,
                  ),
                  decoration: InputDecoration(
                    hintText: '닉네임으로 검색',
                    hintStyle: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: muted,
                    ),
                    filled: true,
                    fillColor: surface,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      size: 20,
                      color: muted,
                    ),
                    suffixIcon: trimmedQuery.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                            icon: Container(
                              width: 20,
                              height: 20,
                              decoration: BoxDecoration(
                                color: surfaceAlt,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.close_rounded,
                                size: 13,
                                color: sub,
                              ),
                            ),
                          )
                        : null,
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: ink, width: 1.4),
                    ),
                  ),
                ),
              ),
              // 섹션 헤더
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 6, 18, 8),
                child: Text(
                  trimmedQuery.isNotEmpty
                      ? '검색 결과 ${filtered.length}명'
                      : '전체 $labelBase ${visibleUsers.length}명',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: sub,
                  ),
                ),
              ),
              // 리스트 / 로딩 / 빈 상태
              Expanded(
                child: isLoading
                    ? Center(
                        child: CircularProgressIndicator(
                          color: isDark ? Colors.white : accent,
                          strokeWidth: 2.5,
                        ),
                      )
                    : filtered.isEmpty
                    ? _buildEmptyState(
                        isSearch: trimmedQuery.isNotEmpty,
                        labelBase: labelBase,
                        surface: surface,
                        border: border,
                        ink: ink,
                        sub: sub,
                        muted: muted,
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                        children: [
                          Container(
                            clipBehavior: Clip.antiAlias,
                            decoration: BoxDecoration(
                              color: surface,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: border),
                            ),
                            child: Column(
                              children: [
                                for (int i = 0; i < filtered.length; i++) ...[
                                  if (i > 0)
                                    Divider(
                                      height: 1,
                                      thickness: 1,
                                      color: border,
                                    ),
                                  _FollowUserRow(
                                    user: filtered[i],
                                    ink: ink,
                                    sub: sub,
                                    muted: muted,
                                    border: border,
                                    surfaceAlt: surfaceAlt,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildEmptyState({
    required bool isSearch,
    required String labelBase,
    required Color surface,
    required Color border,
    required Color ink,
    required Color sub,
    required Color muted,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: border),
              ),
              child: Icon(
                isSearch ? Icons.search_off_rounded : Icons.group_outlined,
                size: 22,
                color: muted,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              isSearch ? '검색 결과가 없어요' : '아직 $labelBase가 없어요',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: ink,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              isSearch
                  ? '다른 닉네임으로 다시 검색해 보세요'
                  : '라운지에서 같은 팀 팬을 만나보세요',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: sub,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FollowUserRow extends StatelessWidget {
  final UserModel user;
  final Color ink;
  final Color sub;
  final Color muted;
  final Color border;
  final Color surfaceAlt;

  const _FollowUserRow({
    required this.user,
    required this.ink,
    required this.sub,
    required this.muted,
    required this.border,
    required this.surfaceAlt,
  });

  @override
  Widget build(BuildContext context) {
    final profileProvider = context.read<ProfileProvider>();
    profileProvider.subscribeUserProfile(user.uid);
    final teamName =
        context.select<ProfileProvider, String?>(
          (p) => p.userTeams[user.uid],
        )?.trim() ??
        '';
    final imageUrl = user.profileImage?.trim() ?? '';
    final hasPhoto = imageUrl.isNotEmpty;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              settings: const RouteSettings(name: '유저_프로필'),
              builder: (_) => UserDetailPage(userId: user.uid),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: border),
                  color: surfaceAlt,
                ),
                child: ClipOval(
                  child: hasPhoto
                      ? CachedNetworkImage(
                          imageUrl: imageUrl,
                          width: 44,
                          height: 44,
                          fit: BoxFit.cover,
                          memCacheWidth: 140,
                          fadeInDuration: Duration.zero,
                          fadeOutDuration: Duration.zero,
                          placeholder: (_, _) => IluInitialAvatar(
                            name: user.userNickName,
                            size: 44,
                            userId: user.uid,
                          ),
                          errorWidget: (_, _, _) => IluInitialAvatar(
                            name: user.userNickName,
                            size: 44,
                            userId: user.uid,
                          ),
                        )
                      : IluInitialAvatar(
                          name: user.userNickName,
                          size: 44,
                          userId: user.uid,
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.userNickName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                        color: ink,
                      ),
                    ),
                    if (teamName.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        teamName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: sub,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, size: 22, color: muted),
            ],
          ),
        ),
      ),
    );
  }
}
