import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_link_previewer/flutter_link_previewer.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/model/comment_model.dart';
import 'package:lockerroom/model/meetup_model.dart';
import 'package:lockerroom/model/post_model.dart';
import 'package:lockerroom/widgets/attendance_feed_card.dart';
import 'package:lockerroom/widgets/feed_hashtag_editor.dart';
import 'package:lockerroom/widgets/feed_share_sheet.dart';
import 'package:lockerroom/page/alert/confirm_diallog.dart';
import 'package:lockerroom/page/feed/feed_edit_page.dart';
import 'package:lockerroom/page/feed/feed_mypage.dart';
import 'package:lockerroom/page/feed/feed_search_page.dart';
import 'package:lockerroom/page/feed/fullscreen_image_viewer.dart';
import 'package:lockerroom/page/feed/fullscreen_video_player.dart';
import 'package:lockerroom/page/meetup/meetup_detail_page.dart';
import 'package:lockerroom/provider/block_provider.dart';
import 'package:lockerroom/provider/comment_provider.dart';
import 'package:lockerroom/provider/feed_provider.dart';
import 'package:lockerroom/provider/meetup_provider.dart';
import 'package:lockerroom/provider/profile_provider.dart';
import 'package:lockerroom/utils/media_utils.dart';
import 'package:lockerroom/widgets/network_video_player.dart';
import 'package:provider/provider.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:toastification/toastification.dart';

class FeedDetailPage extends StatefulWidget {
  final PostModel post;
  final CommentModel? comment;
  const FeedDetailPage({super.key, required this.post, this.comment});

  @override
  State<FeedDetailPage> createState() => _FeedDetailPageState();
}

class _FeedDetailPageState extends State<FeedDetailPage> {
  final TextEditingController _commentsController = TextEditingController();
  late final CommentProvider _commentProvider;
  late final FeedProvider _feedProvider;
  BlockProvider? _blockProvider;
  VoidCallback? _blockListener;
  final FocusNode _commentFocusNode = FocusNode();
  String? _replyParentId;
  String? _replyToUserName;
  String? _replyToUserId;
  final Map<String, bool> _replyVisibility = {}; // 답글 표시/ 숨김 상태관리
  late PostModel _currentPost; // 현재 게시물 상태 관리

  @override
  void initState() {
    super.initState();
    _feedProvider = context.read<FeedProvider>();
    // 현재 게시물 초기화
    _currentPost = widget.post;
    // final userId = FirebaseAuth.instance.currentUser?.uid ?? '';
    _feedProvider.postStream(widget.post.userId);
    // Provider 참조를 보관해 두고 사용 (dispose에서 context 조회 방지)
    _commentProvider = context.read<CommentProvider>();
    // postId별 구독 시작
    _commentProvider.subscribeComments(widget.post.id);
    // 작성자 프로필은 빌드 외부에서 1회만 구독
    context.read<ProfileProvider>().subscribeUserProfile(widget.post.userId);

    // 조회수 증가
    _feedProvider.incrementViewCount(widget.post.id);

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
    _commentsController.dispose();
    super.dispose();
  }

  String timeAgo(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inSeconds < 60) {
      return '${difference.inSeconds}s 전';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}분 전';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}시간 전';
    } else {
      return '${difference.inDays}일 전';
    }
  }

  String? extractUrl(String text) {
    final urlPattern = RegExp(r'(https?://[^\s,]+)', caseSensitive: false);

    final match = urlPattern.firstMatch(text);
    return match?.group(0);
  }

  @override
  Widget build(BuildContext context) {
    final selectedColor =
        Provider.of<TeamProvider>(context).selectedTeam?.color ?? BUTTON;
    final feedProvider = Provider.of<FeedProvider>(context, listen: true);
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    Provider.of<CommentProvider>(context, listen: false);
    final isOwner =
        currentUserId != null && _currentPost.userId == currentUserId;

    // FeedProvider에서 최신 게시물 가져오기
    final latestPost =
        feedProvider.getPostById(_currentPost.id) ?? _currentPost;
    if (latestPost != _currentPost) {
      // 최신 게시물로 업데이트
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {
            _currentPost = latestPost;
          });
        }
      });
    }

    return Scaffold(
      backgroundColor: context.bgColor,
      appBar: AppBar(
        backgroundColor: context.bgColor,
        title: Padding(
          padding: const EdgeInsets.only(top: 10.0),
          child: Column(
            children: [
              Image.asset(context.appLogoAsset, height: 36),
            ],
          ),
        ),
        centerTitle: true,
        scrolledUnderElevation: 0,
        actions: [
          // 조회수 표시
          StreamBuilder<DocumentSnapshot>(
            stream: FirebaseFirestore.instance
                .collection('posts')
                .doc(_currentPost.id)
                .snapshots(),
            builder: (context, snapshot) {
              int? viewCount = _currentPost.viewCount;
              if (snapshot.hasData && snapshot.data!.exists) {
                final data = snapshot.data!.data() as Map<String, dynamic>;
                viewCount = data['viewCount'] ?? 0;
              }
              return Padding(
                padding: const EdgeInsets.only(right: 16.0),
                child: Text(
                  '${viewCount}조회',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                ),
              );
            },
          ),
        ],
      ),
      body: GestureDetector(
        behavior: HitTestBehavior.deferToChild,
        onTap: () => FocusScope.of(context).unfocus(),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.only(
              left: 15.0,
              right: 15.0,
              bottom: 15.0,
            ),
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
                        GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => FeedMypage(
                                  post: _currentPost,
                                  targetUserId: _currentPost.userId,
                                ),
                              ),
                            );
                          },
                          child: Consumer<ProfileProvider>(
                            builder: (context, profileProvider, child) {
                              final url = profileProvider
                                  .userProfiles[_currentPost.userId];
                              final nickName =
                                  profileProvider.userNicknames[widget
                                      .post
                                      .userId] ??
                                  widget.post.userNickName;

                              return Row(
                                children: [
                                  GestureDetector(
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) => FeedMypage(
                                            post: _currentPost,
                                            targetUserId: _currentPost.userId,
                                          ),
                                        ),
                                      );
                                    },
                                    child: CircleAvatar(
                                      radius: 25,
                                      backgroundImage: url != null
                                          ? NetworkImage(url)
                                          : null,
                                      backgroundColor: GRAYSCALE_LABEL_300,
                                      child: url == null
                                          ? const Icon(
                                              Icons.person,
                                              color: Colors.black,
                                              size: 25,
                                            )
                                          : null,
                                    ),
                                  ),
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          left: 10,
                                          top: 8,
                                        ),
                                        child: Text(
                                          nickName,
                                          style: TextStyle(
                                            color: context.textPrimary,
                                            fontSize: 15,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          left: 10.0,
                                        ),
                                        child: Text(
                                          timeAgo(_currentPost.createdAt),
                                          style: TextStyle(
                                            color: context.textMuted,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              );
                            },
                          ),
                        ),

                        Spacer(),

                        IconButton(
                          onPressed: () {
                            _showPostOptionBottomSheet(
                              context,
                              _currentPost,
                              feedProvider,
                              isOwner,
                            );
                          },
                          icon: Icon(
                            Icons.more_horiz,
                            color: context.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    // 본문
                    Text(
                      _currentPost.text,
                      style: TextStyle(color: context.textPrimary),
                    ),
                    if (_currentPost.hashtags.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      FeedHashtagChips(
                        hashtags: _currentPost.hashtags,
                        accentColor:
                            context.read<TeamProvider>().selectedTeam?.color ??
                            BUTTON,
                        onTapTag: (tag) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  FeedSearchPage(initialQuery: '#$tag'),
                            ),
                          );
                        },
                      ),
                    ],
                    if (_currentPost.attendanceSummary != null) ...[
                      const SizedBox(height: 10),
                      AttendanceFeedCard(
                        summary: _currentPost.attendanceSummary!,
                      ),
                    ],
                    const SizedBox(height: 8),
                    if (widget.post.meetupId != null) ...[
                      FutureBuilder<MeetupModel?>(
                        future: context.read<MeetupProvider>().getMeetupById(
                          widget.post.meetupId!,
                        ),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return Container(
                              height: 80,
                              margin: const EdgeInsets.symmetric(vertical: 8.0),
                              decoration: BoxDecoration(
                                color: GRAYSCALE_LABEL_100,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Center(
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            );
                          }
                          if (!snapshot.hasData || snapshot.data == null) {
                            return SizedBox.shrink();
                          }
                          final meetup = snapshot.data!;
                          final teamProvider = context.read<TeamProvider>();
                          final homeTeamColor =
                              teamProvider
                                  .findTeamByName(meetup.homeTeam)
                                  ?.color ??
                              BUTTON;
                          return GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  settings: const RouteSettings(
                                    name: 'MeetupDetailPage',
                                  ),
                                  builder: (context) =>
                                      MeetupDetailPage(meetup: meetup),
                                ),
                              );
                            },
                            child: Container(
                              margin: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: WHITE,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: GRAYSCALE_LABEL_200,
                                  width: 1,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.03),
                                    blurRadius: 10,
                                    offset: Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: IntrinsicHeight(
                                  child: Row(
                                    children: [
                                      Container(width: 8, color: homeTeamColor),
                                      Expanded(
                                        child: Padding(
                                          padding: const EdgeInsets.all(16.0),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Container(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 8,
                                                          vertical: 4,
                                                        ),
                                                    decoration: BoxDecoration(
                                                      color: homeTeamColor
                                                          .withOpacity(0.1),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            6,
                                                          ),
                                                    ),
                                                    child: Text(
                                                      '직관모임',
                                                      style: TextStyle(
                                                        color: homeTeamColor,
                                                        fontSize: 10,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                      ),
                                                    ),
                                                  ),
                                                  Spacer(),
                                                  Icon(
                                                    Icons.arrow_forward_ios,
                                                    size: 14,
                                                    color: homeTeamColor,
                                                  ),
                                                ],
                                              ),
                                              SizedBox(height: 10),
                                              Text(
                                                meetup.title,
                                                style: TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.bold,
                                                  height: 1.2,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                              SizedBox(height: 8),
                                              Row(
                                                children: [
                                                  Icon(
                                                    Icons.sports_baseball,
                                                    color: homeTeamColor,
                                                    size: 14,
                                                  ),
                                                  SizedBox(width: 4),
                                                  Text(
                                                    '${meetup.homeTeam} vs ${meetup.awayTeam}',
                                                    style: TextStyle(
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              SizedBox(height: 4),
                                              Row(
                                                children: [
                                                  Icon(
                                                    Icons.calendar_today,
                                                    size: 14,
                                                    color: homeTeamColor,
                                                  ),
                                                  SizedBox(width: 4),
                                                  Text(
                                                    '${meetup.gameDate} ${meetup.gameTime}',
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      color:
                                                          GRAYSCALE_LABEL_500,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              SizedBox(height: 4),
                                              Row(
                                                children: [
                                                  Icon(
                                                    Icons.location_on_rounded,
                                                    color: homeTeamColor,
                                                    size: 14,
                                                  ),
                                                  SizedBox(width: 4),
                                                  Text(
                                                    meetup.stadium,
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      color: homeTeamColor,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                                  ),
                                                ],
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
                          );
                        },
                      ),
                    ],
                    // URL프리뷰 표시
                    if (extractUrl(_currentPost.text) != null) ...[
                      SizedBox(height: 10),
                      Container(
                        decoration: BoxDecoration(
                          color: WHITE,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.grey.withOpacity(0.2),
                              blurRadius: 8,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            LinkPreview(
                              enableAnimation: true,
                              text: extractUrl(_currentPost.text)!,
                              onLinkPreviewDataFetched: (data) {
                                print('Preview data fetched: ${data.title}');
                              },
                            ),
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(color: WHITE),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.link,
                                    size: 16,
                                    color: Colors.blue,
                                  ),
                                  SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      extractUrl(_currentPost.text)!,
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
                    SizedBox(height: 8),
                    // 이미지/ 영상 슬라이드
                    if (_currentPost.mediaUrls.isNotEmpty)
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final bool isSingle =
                              _currentPost.mediaUrls.length == 1;
                          final double availableWidth = constraints.maxWidth;

                          // 싱글 이미지: 원본 비율 유지
                          if (isSingle) {
                            final url = _currentPost.mediaUrls[0];
                            final isVideo = MediaUtils.isVideoFromPost(
                              _currentPost,
                              0,
                            );

                            return ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: isVideo
                                  ? AspectRatio(
                                      aspectRatio: 16 / 9,
                                      child: GestureDetector(
                                        onTap: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) =>
                                                  FullscreenVideoPlayer(
                                                    videoUrl: url,
                                                  ),
                                            ),
                                          );
                                        },
                                        child: NetworkVideoPlayer(
                                          videoUrl: url,
                                          width: availableWidth,
                                          height: availableWidth * 9 / 16,
                                          fit: BoxFit.contain,
                                          autoPlay: true,
                                          muted: true,
                                          showControls: false,
                                        ),
                                      ),
                                    )
                                  : GestureDetector(
                                      onTap: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) =>
                                                FullscreenImageViewer(
                                                  imageUrls:
                                                      _currentPost.mediaUrls,
                                                  initialIndex: 0,
                                                ),
                                          ),
                                        );
                                      },
                                      child: ConstrainedBox(
                                        constraints: BoxConstraints(
                                          maxHeight: 500, // 최대 높이 제한
                                        ),
                                        child: Image.network(
                                          url,
                                          width: availableWidth,
                                          fit: BoxFit.contain,
                                          loadingBuilder:
                                              (
                                                context,
                                                child,
                                                loadingProgress,
                                              ) {
                                                if (loadingProgress == null)
                                                  return child;
                                                return Container(
                                                  height: 200,
                                                  child: Center(
                                                    child:
                                                        CircularProgressIndicator(
                                                          color: selectedColor,
                                                        ),
                                                  ),
                                                );
                                              },
                                          errorBuilder:
                                              (context, error, stackTrace) {
                                                return Container(
                                                  height: 200,
                                                  color: GRAYSCALE_LABEL_200,
                                                  child: Center(
                                                    child: Icon(
                                                      Icons.broken_image,
                                                      color:
                                                          GRAYSCALE_LABEL_500,
                                                    ),
                                                  ),
                                                );
                                              },
                                        ),
                                      ),
                                    ),
                            );
                          } else {
                            // 멀티 이미지: 슬라이더 형태
                            final double listHeight = availableWidth * 0.7;
                            final double itemWidth = availableWidth * 0.7;

                            return SizedBox(
                              height: listHeight,
                              child: ListView.builder(
                                scrollDirection: Axis.horizontal,
                                itemCount: _currentPost.mediaUrls.length,
                                itemBuilder: (_, i) {
                                  final url = _currentPost.mediaUrls[i];
                                  final isVideo = MediaUtils.isVideoFromPost(
                                    _currentPost,
                                    i,
                                  );
                                  return Padding(
                                    padding: EdgeInsets.only(right: 8),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: isVideo
                                          ? GestureDetector(
                                              onTap: () {
                                                Navigator.push(
                                                  context,
                                                  MaterialPageRoute(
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
                                                fit: BoxFit.cover,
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
                                                    builder: (context) =>
                                                        FullscreenImageViewer(
                                                          imageUrls:
                                                              _currentPost
                                                                  .mediaUrls,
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
                                                      if (loadingProgress ==
                                                          null)
                                                        return child;
                                                      return SizedBox(
                                                        height: listHeight,
                                                        width: itemWidth,
                                                        child: Center(
                                                          child:
                                                              CircularProgressIndicator(
                                                                color:
                                                                    selectedColor,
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
                          }
                        },
                      ),
                    // 좋아요, 댓글버튼 (실시간 반영)
                    StreamBuilder<DocumentSnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('posts')
                          .doc(_currentPost.id)
                          .snapshots(),
                      builder: (context, snap) {
                        final currentUserId =
                            FirebaseAuth.instance.currentUser?.uid;
                        // 스냅샷 데이터가 준비되지 않은 경우 기존 값 사용
                        List<String> likedBy = _currentPost.likedBy;
                        int likesCount = _currentPost.likesCount;
                        if (snap.hasData && snap.data!.exists) {
                          final data =
                              snap.data!.data() as Map<String, dynamic>;
                          likedBy = List<String>.from(
                            data['likedBy'] ?? const [],
                          );
                          likesCount = (data['likesCount'] ?? 0) as int;
                        }
                        final bool isLiked =
                            currentUserId != null &&
                            likedBy.contains(currentUserId);

                        return Row(
                          children: [
                            IconButton(
                              onPressed: () => feedProvider.toggleLikeAndNotify(
                                postId: _currentPost.id,
                                post: _currentPost,
                                currentUserId: currentUserId!,
                                postOwnerId: _currentPost.userId,
                              ),
                              icon: Icon(
                                isLiked
                                    ? Icons.favorite
                                    : Icons.favorite_border,
                                color: isLiked ? Colors.red : null,
                              ),
                            ),
                            Transform.translate(
                              offset: Offset(-10, 0),
                              child: Text('$likesCount'),
                            ),
                            Row(
                              children: [
                                IconButton(
                                  onPressed: () {},
                                  icon: Icon(CupertinoIcons.chat_bubble),
                                ),
                                Consumer<CommentProvider>(
                                  builder: (context, cp, _) {
                                    final count = cp
                                        .getComments(_currentPost.id)
                                        .length;
                                    return Transform.translate(
                                      offset: Offset(-5, 0),
                                      child: Text('$count'),
                                    );
                                  },
                                ),
                              ],
                            ),
                            IconButton(
                              onPressed: () {
                                final teamColor =
                                    context
                                        .read<TeamProvider>()
                                        .selectedTeam
                                        ?.color ??
                                    BUTTON;
                                showFeedShareSheet(
                                  context,
                                  _currentPost,
                                  accentColor: teamColor,
                                );
                              },
                              icon: const Icon(Icons.ios_share_rounded),
                            ),
                            const Spacer(),
                            Builder(
                              builder: (context) {
                                final isSaved = feedProvider.isSaved(
                                  _currentPost.id,
                                );
                                final accentColor =
                                    context
                                        .read<TeamProvider>()
                                        .selectedTeam
                                        ?.color ??
                                    BUTTON;
                                return IconButton(
                                  onPressed: () async {
                                    if (currentUserId == null) {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            '로그인 후 게시물을 저장할 수 있습니다.',
                                          ),
                                        ),
                                      );
                                      return;
                                    }
                                    try {
                                      final nowSaved = await feedProvider
                                          .toggleSavePost(
                                            postId: _currentPost.id,
                                            userId: currentUserId,
                                          );
                                      if (!context.mounted) return;
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            nowSaved
                                                ? '저장함에 게시물을 담았어요!'
                                                : '저장에서 해제되었습니다.',
                                          ),
                                          duration: const Duration(
                                            milliseconds: 1400,
                                          ),
                                        ),
                                      );
                                    } catch (e) {
                                      if (!context.mounted) return;
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(content: Text('저장 처리 실패: $e')),
                                      );
                                    }
                                  },
                                  icon: Icon(
                                    isSaved
                                        ? Icons.bookmark_rounded
                                        : Icons.bookmark_border_rounded,
                                    color: isSaved ? accentColor : null,
                                  ),
                                );
                              },
                            ),
                          ],
                        );
                      },
                    ),
                    if (_currentPost.mediaUrls.isNotEmpty)
                      Builder(
                        builder: (context) {
                          int videoCount = 0;
                          int imageCount = 0;

                          for (
                            int i = 0;
                            i < _currentPost.mediaUrls.length;
                            i++
                          ) {
                            if (MediaUtils.isVideoFromPost(_currentPost, i)) {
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
                    SizedBox(height: 10),
                    Consumer<CommentProvider>(
                      builder: (context, cp, _) {
                        final count = cp.getComments(_currentPost.id).length;
                        return Text(
                          '$count개의 댓글',
                          style: TextStyle(fontWeight: FontWeight.w500),
                        );
                      },
                    ),
                    SizedBox(height: 10),
                    Consumer<CommentProvider>(
                      builder: (context, commentProvider, child) {
                        final comments = commentProvider.getComments(
                          _currentPost.id,
                        );
                        if (comments.isEmpty) {
                          return Center(child: Text('댓글이 없습니다.'));
                        }

                        // 댓글과 답글을 구분
                        final parentComments = comments
                            .where((c) => c.reComments.isEmpty)
                            .toList();
                        final replyComments = comments
                            .where((c) => c.reComments.isNotEmpty)
                            .toList();
                        return ListView.builder(
                          shrinkWrap: true,
                          physics: NeverScrollableScrollPhysics(),

                          itemCount: parentComments.length,
                          itemBuilder: (context, index) {
                            final c = parentComments[index];
                            final replies = replyComments
                                .where((r) => r.reComments == c.id)
                                .toList();
                            return _commentsWidgets(
                              c,
                              replies,
                              currentUserId,
                              commentProvider,
                              context,
                            );
                          },
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: AnimatedPadding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 15.0, vertical: 0),
            child: Row(
              children: [
                Expanded(
                  child: TextFormField(
                    focusNode: _commentFocusNode,
                    controller: _commentsController,
                    cursorColor: BUTTON,
                    cursorHeight: 18,
                    minLines: 1,
                    maxLines: 3,
                    keyboardType: TextInputType.multiline,
                    textInputAction: TextInputAction.newline,
                    enableIMEPersonalizedLearning: true,
                    style: TextStyle(decoration: TextDecoration.none),
                    decoration: InputDecoration(
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 10,
                      ),
                      labelText: _replyParentId == null
                          ? '댓글을 입력해주세요'
                          : (_replyToUserName != null
                                ? '${_replyToUserName}님에게 답글'
                                : '답글을 입력하세요'),
                      labelStyle: TextStyle(color: Colors.grey, fontSize: 13),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: GRAYSCALE_LABEL_400),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: GRAYSCALE_LABEL_400),
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 10),
                GestureDetector(
                  onTap: () async {
                    final text = _commentsController.text.trim();
                    if (text.isEmpty) return;
                    final currentUser = FirebaseAuth.instance.currentUser!;
                    final comment = CommentModel(
                      id: '', // Firestore에서 자동생성
                      postId: _currentPost.id,
                      userId: currentUser.uid,
                      userName: currentUser.displayName ?? '익명',
                      text: text,
                      reComments: _replyParentId ?? '',
                      createdAt: DateTime.now(),
                      likesCount: 0,
                    );
                    await context.read<CommentProvider>().addCommentAndNotify(
                      postId: _currentPost.id,
                      comment: comment,
                      currentUserId: currentUser.uid,
                      postOwnerId: _currentPost.userId,
                      parentCommentOwnerId: _replyParentId == null
                          ? null
                          : _replyToUserId,
                    );
                    if (!mounted) return;
                    _commentsController.clear();
                    setState(() {
                      _replyParentId = null;
                      _replyToUserName = null;
                      _replyToUserId = null;
                    });
                    // 전송 후에도 맨 아래로 스크롤
                    // Future.delayed(const Duration(milliseconds: 80), () {
                    //   if (!_scrollController.hasClients) return;
                    //   _scrollController.animateTo(
                    //     _scrollController.position.maxScrollExtent,
                    //     duration: const Duration(milliseconds: 250),
                    //     curve: Curves.easeOut,
                    //   );
                    // });
                  },
                  child: Container(
                    padding: EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                    decoration: BoxDecoration(
                      color: BUTTON,
                      borderRadius: BorderRadius.circular(50),
                    ),
                    child: Icon(Icons.send, color: WHITE),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _commentsWidgets(
    CommentModel c,
    List<CommentModel> replies,
    String? currentUserId,
    CommentProvider commentProvider,
    BuildContext context,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Consumer<ProfileProvider>(
                  builder: (context, profileProvider, child) {
                    profileProvider.subscribeUserProfile(c.userId);

                    final url = profileProvider.userProfiles[c.userId];
                    return CircleAvatar(
                      radius: 15,
                      backgroundImage: url != null ? NetworkImage(url) : null,
                      backgroundColor: GRAYSCALE_LABEL_300,
                      child: url == null
                          ? const Icon(
                              Icons.person,
                              color: Colors.black,
                              size: 20,
                            )
                          : null,
                    );
                  },
                ),
                SizedBox(width: 10),
                Consumer<ProfileProvider>(
                  builder: (context, profileProvider, child) {
                    profileProvider.subscribeUserProfile(c.userId);
                    final nickname =
                        profileProvider.userNicknames[c.userId] ?? c.userName;
                    return Text(
                      nickname,
                      style: TextStyle(fontWeight: FontWeight.bold),
                    );
                  },
                ),
                SizedBox(width: 20),
                Consumer<CommentProvider>(
                  builder: (context, commentProvider, _) {
                    final updatedComment = commentProvider
                        .getComments(_currentPost.id)
                        .firstWhere(
                          (comment) => comment.id == c.id,
                          orElse: () => c,
                        );
                    final bool isLiked =
                        currentUserId != null &&
                        updatedComment.likedBy.contains(currentUserId);

                    return Row(
                      children: [
                        IconButton(
                          onPressed: currentUserId != null
                              ? () => commentProvider.commentLikeAndNotify(
                                  commentId: c.id,
                                  comment: updatedComment,
                                  currentUserId: currentUserId,
                                  commentOwnerId: c.userId,
                                )
                              : null,
                          icon: Icon(
                            isLiked ? Icons.favorite : Icons.favorite_border,
                            color: isLiked ? Colors.red : null,
                            size: 20,
                          ),
                        ),
                        Text('${updatedComment.likesCount}'),
                      ],
                    );
                  },
                ),
                SizedBox(width: 5),

                if (currentUserId != null)
                  PopupMenuTheme(
                    data: PopupMenuThemeData(color: BACKGROUND_COLOR),
                    child: PopupMenuButton<String>(
                      icon: Icon(Icons.more_horiz),
                      onSelected: (value) async {
                        if (value == 'delete') {
                          showDialog(
                            context: context,
                            builder: (context) => ConfirmationDialog(
                              title: '댓글 삭제',
                              content: '댓글을 삭제 하시겠습니까?',
                              onConfirm: () async {
                                await commentProvider.deleteComment(c);
                              },
                            ),
                          );
                        } else if (value == 'report') {
                          final reporter = FirebaseAuth.instance.currentUser;
                          if (reporter == null) {
                            toastification.show(
                              context: context,
                              type: ToastificationType.error,
                              alignment: Alignment.bottomCenter,
                              autoCloseDuration: Duration(seconds: 2),
                              title: Text('로그인이 필요합니다'),
                            );
                            return;
                          }
                          _showCommentReportDialog(
                            context,
                            c,
                            commentProvider,
                            currentUserId,
                          );
                        } else if (value == 'block') {
                          final uid = FirebaseAuth.instance.currentUser?.uid;
                          if (uid == null) return;
                          final profileProvider = context
                              .read<ProfileProvider>();
                          final nickname =
                              profileProvider.userNicknames[c.userId] ??
                              c.userName;
                          _showBlockConfirmDialog(
                            context,
                            nickname,
                            c.userId,
                            currentUserId,
                          );
                        }
                      },
                      itemBuilder: (context) {
                        final isOwner = c.userId == currentUserId;
                        if (isOwner) {
                          return [
                            PopupMenuItem(
                              value: 'delete',
                              child: Text(
                                '삭제하기',
                                style: TextStyle(color: Colors.red),
                              ),
                            ),
                          ];
                        } else {
                          return [
                            PopupMenuItem(
                              value: 'report',
                              child: Text(
                                '신고하기',
                                style: TextStyle(color: Colors.black),
                              ),
                            ),
                            PopupMenuItem(
                              value: 'block',
                              child: Text(
                                '사용자 차단',
                                style: TextStyle(color: RED_DANGER_TEXT_50),
                              ),
                            ),
                          ];
                        }
                      },
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(left: 40.0),
              child: Transform.translate(
                offset: Offset(0, -10),
                child: Text(
                  c.text,
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w400),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 0.0),
              child: Transform.translate(
                offset: Offset(0, -5),
                child: Column(
                  children: [
                    TextButton(
                      onPressed: () {
                        final profileProvider = context.read<ProfileProvider>();
                        final nickname =
                            profileProvider.userNicknames[c.userId] ??
                            c.userName;
                        setState(() {
                          _replyParentId = c.id;
                          _replyToUserName = nickname;
                          _replyToUserId = c.userId;
                        });
                        _commentFocusNode.requestFocus();
                      },
                      child: Text(
                        '답글달기',
                        style: TextStyle(
                          fontSize: 14,
                          color: GRAYSCALE_LABEL_500,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    if (replies.isNotEmpty) ...[
                      SizedBox(width: 10),
                      TextButton(
                        onPressed: () {
                          setState(() {
                            _replyVisibility[c.id] =
                                !(_replyVisibility[c.id] ?? true);
                          });
                        },
                        child: Transform.translate(
                          offset: Offset(15, -15),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                (_replyVisibility[c.id] ?? true)
                                    ? Icons.keyboard_arrow_down
                                    : Icons.keyboard_arrow_right,
                                size: 16,
                                color: GRAYSCALE_LABEL_500,
                              ),
                              SizedBox(width: 4),
                              Text(
                                (_replyVisibility[c.id] ?? true)
                                    ? '답글 숨기기'
                                    : '답글${replies.length}개 보기',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: GRAYSCALE_LABEL_500,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
        // 답글들
        if (replies.isNotEmpty && (_replyVisibility[c.id] ?? true))
          AnimatedContainer(
            duration: Duration(milliseconds: 300),
            curve: Curves.easeInOut,
            margin: EdgeInsets.only(top: 10),
            child: Column(
              children: replies
                  .map(
                    (reply) =>
                        _buildReply(reply, commentProvider, currentUserId, 1),
                  )
                  .toList(),
            ),
          ),
      ],
    );
  }

  Widget _buildReply(
    CommentModel reply,
    CommentProvider commentProvider,
    String? currentUserId,
    int depth,
  ) {
    final bool isOwner = currentUserId != null && reply.userId == currentUserId;
    final int effectiveDepth = depth > 4 ? 4 : depth;
    final double leftPadding = effectiveDepth * 20.0;

    return KeyedSubtree(
      key: ValueKey(reply.id),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: leftPadding),
              Container(
                width: 24,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(width: 2, height: 28, color: GRAYSCALE_LABEL_300),
                    Container(width: 18, height: 2, color: GRAYSCALE_LABEL_300),
                  ],
                ),
              ),
              SizedBox(width: 4),
              Consumer<ProfileProvider>(
                builder: (context, profileProvider, child) {
                  profileProvider.subscribeUserProfile(reply.userId);
                  final url = profileProvider.userProfiles[reply.userId];
                  return CircleAvatar(
                    radius: 12,
                    backgroundImage: url != null ? NetworkImage(url) : null,
                    backgroundColor: GRAYSCALE_LABEL_300,
                    child: url == null
                        ? const Icon(
                            Icons.person,
                            color: Colors.black,
                            size: 16,
                          )
                        : null,
                  );
                },
              ),
              SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            reply.userName,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Consumer<CommentProvider>(
                          builder: (context, commentProvider, _) {
                            final updatedReply = commentProvider
                                .getComments(_currentPost.id)
                                .firstWhere(
                                  (comment) => comment.id == reply.id,
                                  orElse: () => reply,
                                );
                            final bool isLiked =
                                currentUserId != null &&
                                updatedReply.likedBy.contains(currentUserId);

                            return Transform.translate(
                              offset: Offset(0, -10),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    onPressed: currentUserId != null
                                        ? () => commentProvider
                                              .commentLikeAndNotify(
                                                commentId: reply.id,
                                                comment: updatedReply,
                                                currentUserId: currentUserId,
                                                commentOwnerId: reply.userId,
                                              )
                                        : null,
                                    icon: Icon(
                                      isLiked
                                          ? Icons.favorite
                                          : Icons.favorite_border,
                                      color: isLiked ? Colors.red : null,
                                    ),
                                  ),
                                  SizedBox(width: 2),
                                  Text(
                                    '${updatedReply.likesCount}',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                  SizedBox(width: 5),
                                  Visibility(
                                    visible: isOwner,
                                    maintainSize: true,
                                    maintainAnimation: true,
                                    maintainState: true,
                                    child: PopupMenuTheme(
                                      data: PopupMenuThemeData(
                                        color: BACKGROUND_COLOR,
                                      ),
                                      child: PopupMenuButton<String>(
                                        icon: Icon(Icons.more_horiz, size: 16),
                                        onSelected: (value) async {
                                          showDialog(
                                            context: context,
                                            builder: (context) =>
                                                ConfirmationDialog(
                                                  title: '답글 삭제',
                                                  content: '답글을 삭제 하시겠습니까?',
                                                  onConfirm: () async {
                                                    await commentProvider
                                                        .deleteCommentCascade(
                                                          reply,
                                                        );
                                                    if (!mounted) return;
                                                  },
                                                ),
                                          );
                                        },
                                        itemBuilder: (context) => const [
                                          PopupMenuItem(
                                            value: 'delete',
                                            child: Text(
                                              '삭제하기',
                                              style: TextStyle(
                                                color: Colors.red,
                                                fontSize: 12,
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
                          },
                        ),
                      ],
                    ),
                    Transform.translate(
                      offset: Offset(0, -20),
                      child: Text(
                        reply.text,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ),
                    Transform.translate(
                      offset: Offset(0, -20),
                      child: TextButton(
                        onPressed: () {
                          setState(() {
                            _replyParentId = reply.id;
                            _replyToUserName = reply.userName;
                            _replyToUserId = reply.userId;
                          });
                          _commentFocusNode.requestFocus();
                        },
                        child: Text(
                          '답글달기',
                          style: TextStyle(
                            fontSize: 13,
                            color: GRAYSCALE_LABEL_500,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Builder(
            builder: (context) {
              final all = commentProvider.getComments(_currentPost.id);
              final childReplies = all
                  .where((c) => c.reComments == reply.id)
                  .toList();
              if (childReplies.isEmpty) return SizedBox(height: 8);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_replyVisibility[reply.id] ?? true)
                    AnimatedContainer(
                      duration: Duration(milliseconds: 300),
                      curve: Curves.easeInOut,
                      child: Column(
                        children: childReplies
                            .map(
                              (child) => _buildReply(
                                child,
                                commentProvider,
                                currentUserId,
                                depth + 1,
                              ),
                            )
                            .toList(),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  void _showPostOptionBottomSheet(
    BuildContext context,
    PostModel post,
    FeedProvider feedProvider,
    bool isOwner,
  ) {
    final isAdmin =
        FirebaseAuth.instance.currentUser?.email?.toLowerCase() ==
        'kdw0032@gmail.com';
    showModalBottomSheet(
      isScrollControlled: true,
      context: context,
      backgroundColor: context.bgColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: EdgeInsets.all(20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 상단 바
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: GRAYSCALE_LABEL_400,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              SizedBox(height: 20),
              if (isOwner) ...[
                GestureDetector(
                  onTap: () async {
                    Navigator.pop(context); // 바텀시트 닫기
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => FeedEditPage(post: post),
                      ),
                    );
                    // 편집 페이지에서 돌아온 후 최신 게시물 정보 가져오기
                    if (mounted) {
                      final updatedPost = _feedProvider.getPostById(post.id);
                      if (updatedPost != null) {
                        setState(() {
                          _currentPost = updatedPost;
                        });
                      }
                    }
                  },
                  child: Container(
                    padding: EdgeInsets.all(10),
                    width: double.infinity,
                    height: 50,
                    decoration: BoxDecoration(
                      color: context.cardColor,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '게시물 수정',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: context.textPrimary,
                          ),
                        ),
                        Icon(Icons.edit_outlined, color: context.textPrimary),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: 10),
              ],
              if (isOwner || isAdmin) ...[
                GestureDetector(
                  onTap: () {
                    final pageContext = this.context;
                    Navigator.pop(context); // 바텀시트 닫기
                    showDialog(
                      context: pageContext,
                      builder: (dialogContext) => ConfirmationDialog(
                        title: '삭제 확인',
                        content: '게시물을 삭제 하시겠습니까?',
                        onConfirm: () async {
                          try {
                            await feedProvider.deletePost(_currentPost);
                            if (!mounted) return;
                            toastification.show(
                              context: pageContext,
                              type: ToastificationType.success,
                              alignment: Alignment.bottomCenter,
                              autoCloseDuration: const Duration(seconds: 2),
                              title: const Text('게시물을 삭제했습니다'),
                            );
                            Navigator.of(pageContext).pop();
                          } catch (_) {
                            if (!mounted) return;
                            toastification.show(
                              context: pageContext,
                              type: ToastificationType.error,
                              alignment: Alignment.bottomCenter,
                              autoCloseDuration: const Duration(seconds: 2),
                              title: const Text('게시물 삭제에 실패했습니다'),
                            );
                          }
                        },
                      ),
                    );
                  },
                  child: Container(
                    padding: EdgeInsets.all(10),
                    width: double.infinity,
                    height: 50,
                    decoration: BoxDecoration(
                      color: context.cardColor,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '게시물 삭제',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: RED_DANGER_TEXT_50,
                          ),
                        ),
                        Icon(
                          CupertinoIcons.delete_solid,
                          color: RED_DANGER_TEXT_50,
                        ),
                      ],
                    ),
                  ),
                ),
                if (!isOwner) SizedBox(height: 10),
              ],
              if (!isOwner) ...[
                GestureDetector(
                  onTap: () {
                    final reporter = FirebaseAuth.instance.currentUser;
                    if (reporter == null) {
                      toastification.show(
                        context: context,
                        type: ToastificationType.error,
                        alignment: Alignment.bottomCenter,
                        autoCloseDuration: Duration(seconds: 2),
                        title: Text('로그인이 필요합니다'),
                      );
                      return;
                    }
                    Navigator.pop(context); // 바텀시트 닫기
                    _showFeedReportDialog(
                      context,
                      post,
                      feedProvider,
                      reporter.uid,
                    );
                  },
                  child: Container(
                    padding: EdgeInsets.all(10),
                    width: double.infinity,
                    height: 50,
                    decoration: BoxDecoration(
                      color: context.cardColor,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '게시물 신고',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: RED_DANGER_TEXT_50,
                          ),
                        ),
                        Icon(Icons.report_outlined, color: RED_DANGER_TEXT_50),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: 10),
                GestureDetector(
                  onTap: () {
                    final uid = FirebaseAuth.instance.currentUser?.uid;
                    if (uid == null) return;
                    Navigator.pop(context); // 바텀시트 닫기
                    _showBlockConfirmDialog(
                      context,
                      _currentPost.userNickName,
                      _currentPost.userId,
                      uid,
                    );
                  },
                  child: Container(
                    padding: EdgeInsets.all(10),
                    width: double.infinity,
                    height: 50,
                    decoration: BoxDecoration(
                      color: context.cardColor,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '사용자 차단',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: RED_DANGER_TEXT_50,
                          ),
                        ),
                        Icon(
                          Icons.person_off_outlined,
                          color: RED_DANGER_TEXT_50,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // 피드 신고 다이얼로그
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

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.bgColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 20,
            right: 20,
            top: 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 상단 바
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: GRAYSCALE_LABEL_400,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                SizedBox(height: 20),
                Text(
                  '게시물 신고',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 16),
                Text(
                  '신고 사유를 선택해주세요',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
                SizedBox(height: 12),
                ...reportReasons.map((reason) {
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
                          final description = reportController.text.trim();
                          final reason =
                              selectedReason +
                              (description.isNotEmpty ? '\n$description' : '');

                          try {
                            final user = FirebaseAuth.instance.currentUser;
                            if (user == null) {
                              Navigator.pop(context);
                              toastification.show(
                                context: context,
                                type: ToastificationType.error,
                                alignment: Alignment.bottomCenter,
                                autoCloseDuration: Duration(seconds: 2),
                                title: Text('로그인이 필요합니다'),
                              );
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
                            toastification.show(
                              context: context,
                              type: ToastificationType.success,
                              alignment: Alignment.bottomCenter,
                              autoCloseDuration: Duration(seconds: 2),
                              title: Text('신고가 접수되었습니다'),
                            );
                          } catch (e) {
                            Navigator.pop(context);
                            toastification.show(
                              context: context,
                              type: ToastificationType.error,
                              alignment: Alignment.bottomCenter,
                              autoCloseDuration: Duration(seconds: 2),
                              title: Text('신고 중 오류가 발생했습니다'),
                            );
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

  // 사용자 차단 다이얼로그
  void _showBlockConfirmDialog(
    BuildContext context,
    String userNickName,
    String userId,
    String currentUserId,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.bgColor,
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
                        Navigator.pop(context); // 다이얼로그 닫기
                        if (!mounted) return;
                        Navigator.pop(context); // 피드 상세 페이지 닫기
                        if (!mounted) return;
                        toastification.show(
                          context: context,
                          type: ToastificationType.success,
                          alignment: Alignment.bottomCenter,
                          autoCloseDuration: Duration(seconds: 2),
                          title: Text('${userNickName}님을 차단했습니다'),
                        );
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

  // 댓글 신고 다이얼로그
  void _showCommentReportDialog(
    BuildContext context,
    CommentModel comment,
    CommentProvider commentProvider,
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
        backgroundColor: context.bgColor,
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
            child: Text('취소'),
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
                  toastification.show(
                    context: context,
                    type: ToastificationType.error,
                    alignment: Alignment.bottomCenter,
                    autoCloseDuration: Duration(seconds: 2),
                    title: Text('로그인이 필요합니다'),
                  );

                  return;
                }

                await commentProvider.reportComment(
                  comment: comment,
                  reporterUserId: user.uid,
                  reporterUserName: user.displayName ?? '익명',
                  reason: reason,
                );

                if (!mounted) return;
                Navigator.pop(context);
                toastification.show(
                  context: context,
                  type: ToastificationType.success,
                  alignment: Alignment.bottomCenter,
                  autoCloseDuration: Duration(seconds: 2),
                  title: Text('신고가 접수되었습니다'),
                );
              } catch (e) {
                if (!mounted) return;
                Navigator.pop(context);
                toastification.show(
                  context: context,
                  type: ToastificationType.error,
                  alignment: Alignment.bottomCenter,
                  autoCloseDuration: Duration(seconds: 2),
                  title: Text('신고 중 오류가 발생했습니다'),
                );
              }
            },
            child: Text('신고하기', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
