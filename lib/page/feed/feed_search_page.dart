import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_link_previewer/flutter_link_previewer.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/model/post_model.dart';
import 'package:lockerroom/page/alert/confirm_diallog.dart';
import 'package:lockerroom/page/feed/feed_detail_page.dart';
import 'package:lockerroom/page/feed/feed_page.dart' as feed_page;
import 'package:lockerroom/page/feed/feed_mypage.dart';
import 'package:lockerroom/page/feed/fullscreen_image_viewer.dart';
import 'package:lockerroom/page/feed/fullscreen_video_player.dart';
import 'package:lockerroom/page/myPage/user_detail_page.dart';
import 'package:lockerroom/provider/comment_provider.dart';
import 'package:lockerroom/provider/feed_provider.dart';
import 'package:lockerroom/provider/profile_provider.dart';
import 'package:lockerroom/provider/block_provider.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:lockerroom/utils/media_utils.dart';
import 'package:lockerroom/widgets/feed_hashtag_editor.dart';
import 'package:lockerroom/widgets/network_video_player.dart';
import 'package:provider/provider.dart';
import 'package:lockerroom/widgets/ilu_shared_poll_text.dart';
import 'package:lockerroom/widgets/ilu_user_avatar.dart';
import 'package:lockerroom/widgets/liquid_glass_ui.dart';

class FeedSearchPage extends StatefulWidget {
  final String? initialQuery;
  const FeedSearchPage({super.key, this.initialQuery});

  @override
  State<FeedSearchPage> createState() => _FeedSearchPageState();
}

class _FeedSearchPageState extends State<FeedSearchPage> {
  late FeedProvider _feedProvider;
  BlockProvider? _blockProvider;
  VoidCallback? _blockListener;

  @override
  void initState() {
    super.initState();
    final uid = FirebaseAuth.instance.currentUser!.uid;
    _feedProvider = context.read<FeedProvider>();

    _feedProvider.postStream(uid);
    _feedProvider.loadAllUsers();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _blockProvider = context.read<BlockProvider>();
      // 초기 동기화
      _feedProvider.setBlockedUsers(_blockProvider!.blockedUserIds);
      _feedProvider.setBlockedByUsers(_blockProvider!.blockedByUserIds);
      // 차단 목록 변경 리스너
      _blockListener = () {
        if (mounted) {
          _feedProvider.setBlockedUsers(_blockProvider!.blockedUserIds);
          _feedProvider.setBlockedByUsers(_blockProvider!.blockedByUserIds);
        }
      };
      _blockProvider!.addListener(_blockListener!);

      final initial = widget.initialQuery?.trim() ?? '';
      if (initial.isNotEmpty) {
        _isSearching = true;
        _searchController.text = initial;
        context.read<FeedProvider>().setQuery(initial);
      } else {
        _isSearching = false;
        _searchController.clear();
        context.read<FeedProvider>().setQuery('');
      }
      setState(() {});
    });
  }

  @override
  void dispose() {
    // dispose에서는 저장된 참조를 직접 사용 (context.read() 사용 금지!)
    if (_blockProvider != null && _blockListener != null) {
      _blockProvider!.removeListener(_blockListener!);
    }
    _searchController.dispose();
    super.dispose();
  }

  bool _isSearching = false;
  bool get isSearching => _isSearching;
  int _selectedTab = 0;
  final TextEditingController _searchController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final rawTeamColor =
        Provider.of<TeamProvider>(context).selectedTeam?.color ?? BUTTON;
    final accentColor = context.readableColor(rawTeamColor);
    final activeTabFg =
        ThemeData.estimateBrightnessForColor(accentColor) == Brightness.dark
        ? Colors.white
        : Colors.black;
    final feedProvider = context.watch<FeedProvider>();
    final userCount = feedProvider.filteredUsers.length;
    final postCount = feedProvider.filteredPosts.length;

    return Scaffold(
      backgroundColor: context.bgColor,
      appBar: AppBar(
        backgroundColor: context.bgColor,
        foregroundColor: context.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          '검색',
          style: TextStyle(
            fontSize: 16.5,
            fontWeight: FontWeight.w800,
            color: context.textPrimary,
          ),
        ),
      ),
      body: Column(
        children: [
          // 라운드 필 검색바
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
            child: TextField(
              controller: _searchController,
              cursorColor: accentColor,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: context.textPrimary,
              ),
              onChanged: (value) {
                setState(() {
                  _isSearching = value.isNotEmpty;
                });
                context.read<FeedProvider>().setQuery(value);
              },
              decoration: InputDecoration(
                isDense: true,
                filled: true,
                fillColor: context.cardColor,
                hintText: '닉네임, 내용, 해시태그 검색',
                hintStyle: TextStyle(
                  color: context.textMuted,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                ),
                prefixIcon: Icon(
                  Icons.search_rounded,
                  size: 20,
                  color: context.textMuted,
                ),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _isSearching = false);
                          context.read<FeedProvider>().setQuery('');
                        },
                        icon: Container(
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            color: context.surfaceAltColor,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.close_rounded,
                            size: 13,
                            color: context.textSecondary,
                          ),
                        ),
                      )
                    : null,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: context.borderColor),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: accentColor, width: 1.5),
                ),
              ),
            ),
          ),
          // 세그먼트 캡슐 탭바 (실시간 건수 표시)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: context.cardColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: context.borderColor),
              ),
              child: Row(
                children: [
                  for (final item in [
                    (idx: 0, label: '사용자 $userCount'),
                    (idx: 1, label: '게시물 $postCount'),
                  ]) ...[
                    if (item.idx == 1) const SizedBox(width: 4),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _selectedTab = item.idx),
                        child: Container(
                          height: 36,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: _selectedTab == item.idx
                                ? accentColor
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            item.label,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: _selectedTab == item.idx
                                  ? FontWeight.w800
                                  : FontWeight.w700,
                              color: _selectedTab == item.idx
                                  ? activeTabFg
                                  : context.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Expanded(
            child: _selectedTab == 0
                ? _userResult(feedProvider)
                : _postResult(feedProvider),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 56),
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
                Icons.search_off_rounded,
                size: 26,
                color: context.textMuted,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              '검색 결과가 없어요',
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
                color: context.textPrimary,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              '다른 키워드로 검색해 보세요.',
              style: TextStyle(
                fontSize: 12.5,
                color: context.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _userResult(FeedProvider feedProvider) {
    final filteredUser = feedProvider.filteredUsers;

    if (filteredUser.isEmpty) {
      return _buildEmptyState();
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 28),
      children: [
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: context.cardColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: context.borderColor),
            boxShadow: [
              BoxShadow(
                color: BLACK.withValues(alpha: 0.03),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              for (int i = 0; i < filteredUser.length; i++) ...[
                if (i > 0)
                  Padding(
                    padding: const EdgeInsets.only(left: 68, right: 14),
                    child: Divider(
                      height: 1,
                      thickness: 1,
                      color: context.borderColor.withValues(alpha: 0.65),
                    ),
                  ),
                Builder(
                  builder: (_) {
                    final u = filteredUser[i];
                    final hasSubName =
                        u.name.trim().isNotEmpty &&
                        u.name.trim() != u.userNickName.trim();
                    final hasImage =
                        u.profileImage != null && u.profileImage!.isNotEmpty;
                    return InkWell(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            settings: const RouteSettings(name: '유저_프로필'),
                            builder: (context) => UserDetailPage(userId: u.uid),
                          ),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                        child: Row(
                          children: [
                            ClipOval(
                              child: SizedBox(
                                width: 42,
                                height: 42,
                                child: hasImage
                                    ? CachedNetworkImage(
                                        imageUrl: u.profileImage!,
                                        fit: BoxFit.cover,
                                        errorWidget: (_, _, _) =>
                                            IluInitialAvatar(
                                              name: u.userNickName,
                                              size: 42,
                                              userId: u.uid,
                                            ),
                                      )
                                    : IluInitialAvatar(
                                        name: u.userNickName,
                                        size: 42,
                                        userId: u.uid,
                                      ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    u.userNickName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      color: context.textPrimary,
                                    ),
                                  ),
                                  if (hasSubName) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      u.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w500,
                                        color: context.textMuted,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            Icon(
                              Icons.chevron_right_rounded,
                              size: 18,
                              color: context.textMuted.withValues(alpha: 0.6),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _postResult(FeedProvider feedProvider) {
    final allPosts = feedProvider.filteredPosts;

    if (allPosts.isEmpty) {
      return _buildEmptyState();
    }

    return ListView.builder(
      padding: const EdgeInsets.only(top: 2, bottom: 24),
      itemCount: allPosts.length,
      itemBuilder: (context, index) => feed_page.PostWidget(
        post: allPosts[index],
        feedProvider: feedProvider,
      ),
    );
  }
}

// 개별 포스트 위젯
class PostWidget extends StatefulWidget {
  final PostModel post;
  final FeedProvider feedProvider;

  const PostWidget({required this.post, required this.feedProvider, super.key});

  @override
  State<PostWidget> createState() => _PostWidgetState();
}

class _PostWidgetState extends State<PostWidget> {
  late final CommentProvider _commentProvider;
  BlockProvider? _blockProvider;
  VoidCallback? _blockListener;

  String timeAgo(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inSeconds < 60) {
      return '${difference.inSeconds}s 전';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}분 전';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}시간 전';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}일 전';
    } else {
      final mm = date.month.toString().padLeft(2, '0');
      final dd = date.day.toString().padLeft(2, '0');
      return date.year == now.year ? '$mm.$dd' : '${date.year}.$mm.$dd';
    }
  }

  String? extractUrl(String text) {
    final urlPattern = RegExp(r'(https?://[^\s,]+)', caseSensitive: false);
    final match = urlPattern.firstMatch(text);
    return match?.group(0);
  }

  @override
  void initState() {
    super.initState();
    _commentProvider = context.read<CommentProvider>();
    _commentProvider.subscribeComments(widget.post.id);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _blockProvider = context.read<BlockProvider>();
      // 초기 동기화
      _commentProvider.setBlockedUsers(_blockProvider!.blockedUserIds);
      _commentProvider.setBlockedByUsers(_blockProvider!.blockedByUserIds);
      // 차단 목록 변경 리스너
      _blockListener = () {
        _commentProvider.setBlockedUsers(_blockProvider!.blockedUserIds);
        _commentProvider.setBlockedByUsers(_blockProvider!.blockedByUserIds);
      };
      _blockProvider!.addListener(_blockListener!);
    });
  }

  @override
  void dispose() {
    _commentProvider.cancelSubscription(widget.post.id);
    if (_blockProvider != null && _blockListener != null) {
      _blockProvider!.removeListener(_blockListener!);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    final isOwner =
        currentUserId != null && widget.post.userId == currentUserId;
    final selectedColor =
        Provider.of<TeamProvider>(context).selectedTeam?.color ?? BUTTON;
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            settings: const RouteSettings(name: '피드_상세'),
            builder: (context) => FeedDetailPage(post: widget.post),
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.only(left: 15, right: 15, bottom: 15),
        child: Card(
          color: context.cardColor,

          child: Padding(
            padding: const EdgeInsets.all(15.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 작성자 + 프로필
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Consumer<ProfileProvider>(
                      builder: (context, profileProvider, child) {
                        profileProvider.subscribeUserProfile(
                          widget.post.userId,
                        );

                        final url =
                            profileProvider.userProfiles[widget.post.userId];
                        return GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                settings: const RouteSettings(name: '피드_내글'),
                                builder: (context) => FeedMypage(
                                  post: widget.post,
                                  targetUserId: widget.post.userId,
                                ),
                              ),
                            );
                          },
                          child: CircleAvatar(
                            radius: 25,
                            backgroundImage: url != null
                                ? NetworkImage(url)
                                : null,
                            backgroundColor: context.surfaceAltColor,
                            child: url == null
                                ? IluInitialAvatar(
                                    name:
                                        profileProvider
                                            .userNicknames[widget.post.userId] ??
                                        widget.post.userNickName,
                                    size: 50,
                                  )
                                : null,
                          ),
                        );
                      },
                    ),

                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Consumer<ProfileProvider>(
                          builder: (context, profileProvider, child) {
                            profileProvider.subscribeUserProfile(
                              widget.post.userId,
                            );
                            final nickname =
                                profileProvider.userNicknames[widget
                                    .post
                                    .userId] ??
                                widget.post.userNickName;

                            return Padding(
                              padding: const EdgeInsets.only(left: 10, top: 8),
                              child: Text(
                                nickname,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w500,
                                  color: context.textPrimary,
                                ),
                              ),
                            );
                          },
                        ),
                        Padding(
                          padding: const EdgeInsets.only(left: 10.0),
                          child: Text(
                            timeAgo(widget.post.createdAt),
                            style: TextStyle(
                              color: context.textMuted,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),

                    PopupMenuTheme(
                      data: PopupMenuThemeData(color: context.cardColor),
                      child: PopupMenuButton<String>(
                        icon: const Icon(Icons.more_horiz),
                        onSelected: (value) async {
                          final isAdmin =
                              FirebaseAuth.instance.currentUser?.email
                                  ?.toLowerCase() ==
                              'kdw0032@gmail.com';
                          if (value == 'delete' && (isOwner || isAdmin)) {
                            // 삭제 확인 다이얼로그 추가
                            showDialog(
                              context: context,
                              builder: (context) => ConfirmationDialog(
                                title: '삭제 확인',
                                content: '게시글을 삭제 하시겠습니까?',
                                onConfirm: () async {
                                  await widget.feedProvider.deletePost(
                                    widget.post,
                                  );
                                  LiquidGlassToast.show(context, '게시물을 삭제했습니다', type: LiquidGlassToastType.success, duration: Duration(seconds: 2));
                                },
                              ),
                            );
                          } else if (value == 'report') {
                            final reporter = FirebaseAuth.instance.currentUser;
                            if (reporter == null) {
                              LiquidGlassToast.show(context, '로그인이 필요합니다', type: LiquidGlassToastType.error, duration: Duration(seconds: 2));
                              return;
                            }
                            _showFeedReportDialog(
                              context,
                              widget.post,
                              widget.feedProvider,
                              reporter.uid,
                            );
                          } else if (value == 'block') {
                            final uid = FirebaseAuth.instance.currentUser?.uid;
                            if (uid == null) return;
                            final profileProvider = context
                                .read<ProfileProvider>();
                            final nickname =
                                profileProvider.userNicknames[widget
                                    .post
                                    .userId] ??
                                widget.post.userNickName;
                            _showBlockConfirmDialog(
                              context,
                              nickname,
                              widget.post.userId,
                              uid,
                            );
                          }
                        },
                        itemBuilder: (context) {
                          final isAdmin =
                              FirebaseAuth.instance.currentUser?.email
                                  ?.toLowerCase() ==
                              'kdw0032@gmail.com';
                          return [
                            if (isOwner || isAdmin)
                              PopupMenuItem(
                                value: 'delete',
                                child: Text(
                                  '삭제하기',
                                  style: TextStyle(color: RED_DANGER_TEXT_50),
                                ),
                              ),
                            if (!isOwner) ...[
                              PopupMenuItem(
                                value: 'report',
                                child: Text(
                                  '신고',
                                  style: TextStyle(
                                    color: BLACK,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              PopupMenuItem(
                                value: 'block',
                                child: Text(
                                  '사용자 차단',
                                  style: TextStyle(
                                    color: BLACK,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ];
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                // 본문
                if (widget.post.text.trim().isNotEmpty)
                  IluSharedPollText(
                    rawText: widget.post.text,
                    postId: widget.post.id,
                    stripHashtags: widget.post.hashtags,
                  ),
                if (widget.post.hashtags.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  FeedHashtagChips(
                    hashtags: widget.post.hashtags,
                    accentColor:
                        context.read<TeamProvider>().selectedTeam?.color ??
                        BUTTON,
                    onTapTag: (tag) {
                      context.read<FeedProvider>().setQuery('#$tag');
                    },
                  ),
                ],
                const SizedBox(height: 8),
                if (extractUrl(widget.post.text) != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    decoration: BoxDecoration(
                      color: context.surfaceAltColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: context.borderColor),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        LinkPreview(
                          enableAnimation: true,
                          text: extractUrl(widget.post.text)!,
                          onLinkPreviewDataFetched: (data) {
                            print('Preview data fetched: ${data.title}');
                          },
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(color: context.cardColor),
                          child: Row(
                            children: [
                              Icon(Icons.link, size: 16, color: Colors.blue),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  extractUrl(widget.post.text)!,
                                  style: TextStyle(
                                    color: Colors.blue,
                                    fontSize: 13,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // 이미지/영상 슬라이드
                if (widget.post.mediaUrls.isNotEmpty)
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final bool inSingle = widget.post.mediaUrls.length == 1;
                      final double availableWidth = constraints.maxWidth;

                      // 싱글일 때는 16:9 비율, 멀티일 때는 정사각형
                      final double aspectRatio = inSingle ? 16 / 9 : 1.0;
                      final double listHeight = (availableWidth / aspectRatio)
                          .clamp(160.0, 400.0);
                      final double itemWidth = inSingle
                          ? availableWidth
                          : (availableWidth * 0.48).clamp(
                              140.0,
                              availableWidth,
                            );

                      return SizedBox(
                        height: listHeight,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: widget.post.mediaUrls.length,
                          itemBuilder: (_, i) {
                            final url = widget.post.mediaUrls[i];
                            final isVideo = MediaUtils.isVideoFromPost(
                              widget.post,
                              i,
                            );
                            return Padding(
                              padding: EdgeInsets.only(
                                left: 0,
                                right: inSingle ? 0 : 8,
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: isVideo
                                    ? GestureDetector(
                                        onTap: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              settings: const RouteSettings(name: '비디오_플레이어'),
                                              builder: (context) =>
                                                  FullscreenVideoPlayer(
                                                    videoUrl: url,
                                                  ),
                                            ),
                                          );
                                        },
                                        child: NetworkVideoPlayer(
                                          videoUrl: url,
                                          width: itemWidth,
                                          height: listHeight,
                                          fit: BoxFit.contain,
                                          autoPlay: true,
                                          muted: true,
                                          showControls: false,
                                        ),
                                      )
                                    : GestureDetector(
                                        onTap: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              settings: const RouteSettings(name: '이미지_뷰어'),
                                              builder: (context) =>
                                                  FullscreenImageViewer(
                                                    imageUrls:
                                                        widget.post.mediaUrls,
                                                    initialIndex: i,
                                                  ),
                                            ),
                                          );
                                        },
                                        child: Image.network(
                                          url,
                                          height: listHeight,
                                          width: itemWidth,
                                          fit: BoxFit.cover,
                                          loadingBuilder:
                                              (
                                                context,
                                                child,
                                                loadingProgress,
                                              ) {
                                                if (loadingProgress == null) {
                                                  return child;
                                                }
                                                return SizedBox(
                                                  height: listHeight,
                                                  width: itemWidth,
                                                  child: Center(
                                                    child:
                                                        CircularProgressIndicator(
                                                          color: selectedColor,
                                                        ),
                                                  ),
                                                );
                                              },
                                        ),
                                      ),
                              ),
                            );
                          },
                        ),
                      );
                    },
                  ),
                // 좋아요 버튼
                Row(
                  children: [
                    IconButton(
                      onPressed: () => widget.feedProvider.toggleLikeAndNotify(
                        postId: widget.post.id,
                        post: widget.post,
                        currentUserId: currentUserId!,
                        postOwnerId: widget.post.userId,
                      ),
                      icon: Icon(
                        (FirebaseAuth.instance.currentUser?.uid != null &&
                                widget.post.likedBy.contains(
                                  FirebaseAuth.instance.currentUser!.uid,
                                ))
                            ? Icons.favorite
                            : Icons.favorite_border,
                        color:
                            (FirebaseAuth.instance.currentUser?.uid != null &&
                                widget.post.likedBy.contains(
                                  FirebaseAuth.instance.currentUser!.uid,
                                ))
                            ? Colors.red
                            : null,
                      ),
                    ),
                    Transform.translate(
                      offset: Offset(-10, 0),
                      child: Text('${widget.post.likesCount}'),
                    ),
                    Row(
                      children: [
                        IconButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                settings: const RouteSettings(name: '피드_상세'),
                                builder: (context) =>
                                    FeedDetailPage(post: widget.post),
                              ),
                            );
                          },
                          icon: Icon(CupertinoIcons.chat_bubble),
                        ),
                        Consumer<CommentProvider>(
                          builder: (context, commentProvider, child) {
                            final comment = commentProvider.getComments(
                              widget.post.id,
                            );
                            return Transform.translate(
                              offset: Offset(-5, 0),
                              child: Text('${comment.length}'),
                            );
                          },
                        ),
                      ],
                    ),
                  ],
                ),
                Builder(
                  builder: (context) {
                    int videoCount = 0;
                    int imageCount = 0;

                    for (int i = 0; i < widget.post.mediaUrls.length; i++) {
                      if (MediaUtils.isVideoFromPost(widget.post, i)) {
                        videoCount++;
                      } else {
                        imageCount++;
                      }
                    }

                    String mediaText;
                    if (videoCount > 0 && imageCount > 0) {
                      mediaText = '이미지 $imageCount개, 동영상 $videoCount개';
                    } else if (videoCount > 0) {
                      mediaText = '$videoCount개의 동영상';
                    } else {
                      mediaText = '$imageCount개의 이미지';
                    }

                    return Text(
                      mediaText,
                      style: TextStyle(
                        color: GRAYSCALE_LABEL_500,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showFeedReportDialog(
    BuildContext context,
    PostModel post,
    FeedProvider feedProvider,
    String currentUserId,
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

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: BACKGROUND_COLOR,
        title: Text('댓글 신고'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '신고 사유를 선택해주세요',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 12),
              StatefulBuilder(
                builder: (context, setState) {
                  return Column(
                    children: reportReasons.map((reason) {
                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            selectedReason = reason;
                          });
                        },
                        child: Container(
                          margin: EdgeInsets.symmetric(vertical: 4),
                          padding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: selectedReason == reason
                                  ? BUTTON
                                  : GRAYSCALE_LABEL_400,
                              width: selectedReason == reason ? 2 : 1,
                            ),
                            borderRadius: BorderRadius.circular(8),
                            color: selectedReason == reason
                                ? BUTTON.withOpacity(0.1)
                                : Colors.transparent,
                          ),
                          child: Row(
                            children: [
                              Expanded(child: Text(reason)),
                              if (selectedReason == reason)
                                Icon(Icons.check, color: BUTTON),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
              SizedBox(height: 16),
              Text(
                '추가 설명 (선택사항)',
                style: TextStyle(fontSize: 12, color: GRAYSCALE_LABEL_500),
              ),
              SizedBox(height: 8),
              TextField(
                controller: reportController,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: '자세한 내용을 입력해주세요',
                  hintStyle: TextStyle(color: GRAYSCALE_LABEL_400),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: GRAYSCALE_LABEL_400),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: BUTTON),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('취소', style: TextStyle(color: Colors.black)),
          ),
          TextButton(
            onPressed: () async {
              final description = reportController.text.trim();
              final reason =
                  selectedReason +
                  (description.isNotEmpty ? '\n$description' : '');

              try {
                final user = FirebaseAuth.instance.currentUser;
                if (user == null) {
                  if (!mounted) return;
                  LiquidGlassToast.show(context, '로그인이 필요합니다', type: LiquidGlassToastType.error, duration: Duration(seconds: 2));

                  return;
                }

                await feedProvider.reportPost(
                  post: post,
                  reporterUserId: user.uid,
                  reporterUserName: user.displayName ?? '익명',
                  reason: reason,
                );

                if (!mounted) return;
                Navigator.pop(context);
                LiquidGlassToast.show(context, '신고가 접수되었습니다', type: LiquidGlassToastType.success, duration: Duration(seconds: 2));
              } catch (e) {
                if (!mounted) return;
                Navigator.pop(context);
                LiquidGlassToast.show(context, '신고 중 오류가 발생했습니다', type: LiquidGlassToastType.error, duration: Duration(seconds: 2));
              }
            },
            child: Text('신고하기', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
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
      backgroundColor: BACKGROUND_COLOR,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(height: 8),
              // 상단 바
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: GRAYSCALE_LABEL_400,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              SizedBox(height: 24),

              // 제목
              Text(
                '${userNickName}님을\n차단하시겠어요?',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  height: 1.4,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 16),

              // 설명 텍스트
              Text(
                '이 사람이 만든 다른 계정과 앞으로 만드는 모든 계정이 함께 차단됩니다. 언제든지 차단을 해제할 수 있습니다.',
                style: TextStyle(
                  fontSize: 13,
                  color: GRAYSCALE_LABEL_600,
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
                icon: Icons.notifications_none,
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
                        await context.read<BlockProvider>().blockUser(
                          currentUserId: currentUserId,
                          targetUserId: userId,
                        );
                        if (!mounted) return;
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
        Icon(icon, size: 24, color: GRAYSCALE_LABEL_600),
        SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: GRAYSCALE_LABEL_900,
                ),
              ),
              SizedBox(height: 4),
              Text(
                description,
                style: TextStyle(
                  fontSize: 12,
                  color: GRAYSCALE_LABEL_600,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
