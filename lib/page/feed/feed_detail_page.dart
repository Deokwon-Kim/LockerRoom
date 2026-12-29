import 'dart:ui';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_link_previewer/flutter_link_previewer.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/model/comment_model.dart';
import 'package:lockerroom/model/meetup_model.dart';
import 'package:lockerroom/model/post_model.dart';
import 'package:lockerroom/widgets/attendance_feed_card.dart';
import 'package:lockerroom/widgets/feed_hashtag_editor.dart';
import 'package:lockerroom/widgets/feed_media_gallery.dart';
import 'package:lockerroom/widgets/feed_share_sheet.dart';
import 'package:lockerroom/widgets/ilu_shared_poll_text.dart';
import 'package:lockerroom/widgets/ilu_user_avatar.dart';
import 'package:lockerroom/widgets/liquid_glass_ui.dart';
import 'package:lockerroom/widgets/sparkle_like_button.dart';
import 'package:lockerroom/page/alert/confirm_diallog.dart';
import 'package:lockerroom/page/feed/feed_edit_page.dart';
import 'package:lockerroom/page/feed/feed_mypage.dart';
import 'package:lockerroom/page/feed/feed_search_page.dart';
import 'package:lockerroom/page/meetup/meetup_detail_page.dart';
import 'package:lockerroom/provider/block_provider.dart';
import 'package:lockerroom/provider/comment_provider.dart';
import 'package:lockerroom/provider/feed_provider.dart';
import 'package:lockerroom/provider/meetup_provider.dart';
import 'package:lockerroom/provider/profile_provider.dart';
import 'package:provider/provider.dart';
import 'package:lockerroom/provider/team_provider.dart';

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
  bool _hasCommentText = false;

  void _onCommentTextChanged() {
    final hasText = _commentsController.text.trim().isNotEmpty;
    if (hasText != _hasCommentText && mounted) {
      setState(() => _hasCommentText = hasText);
    }
  }

  @override
  void initState() {
    super.initState();
    _commentsController.addListener(_onCommentTextChanged);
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
    _commentsController.removeListener(_onCommentTextChanged);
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
        title: Text(
          'ilu',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            fontStyle: FontStyle.italic,
            color: context.textPrimary,
            letterSpacing: -0.7,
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: context.cardColor,
                    borderRadius: BorderRadius.circular(22),
                border: Border.all(color: context.borderColor),
                boxShadow: [
                  BoxShadow(
                    color: BLACK.withValues(alpha: 0.04),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 작성자 + 프로필 (라운지 피드와 동일)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Consumer<ProfileProvider>(
                            builder: (context, profileProvider, child) {
                              final url = profileProvider
                                  .userProfiles[_currentPost.userId];
                              final nickName =
                                  profileProvider.userNicknames[widget
                                      .post
                                      .userId] ??
                                  widget.post.userNickName;
                              final teamName =
                                  profileProvider.userTeams[_currentPost.userId];
                              final userTeam =
                                  teamName != null && teamName.isNotEmpty
                                  ? context
                                      .read<TeamProvider>()
                                      .findTeamByName(teamName)
                                  : null;

                              return GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      settings: const RouteSettings(name: '피드_내글'),
                                      builder: (context) => FeedMypage(
                                        post: _currentPost,
                                        targetUserId: _currentPost.userId,
                                      ),
                                    ),
                                  );
                                },
                                child: Row(
                                  children: [
                                    ClipOval(
                                      child: Container(
                                        width: 38,
                                        height: 38,
                                        color: GRAYSCALE_LABEL_200,
                                        child: (url != null && url.isNotEmpty)
                                            ? CachedNetworkImage(
                                                imageUrl: url,
                                                width: 38,
                                                height: 38,
                                                fit: BoxFit.cover,
                                                memCacheWidth: 120,
                                                memCacheHeight: 120,
                                                fadeInDuration: Duration.zero,
                                                fadeOutDuration: Duration.zero,
                                                useOldImageOnUrlChange: true,
                                                placeholder: (_, _) =>
                                                    IluInitialAvatar(
                                                      name:
                                                          profileProvider
                                                              .userNicknames[
                                                                _currentPost
                                                                    .userId
                                                              ] ??
                                                          _currentPost
                                                              .userNickName,
                                                      size: 38,
                                                      userId:
                                                          _currentPost.userId,
                                                    ),
                                                errorWidget: (_, _, _) =>
                                                    IluInitialAvatar(
                                                      name:
                                                          profileProvider
                                                              .userNicknames[
                                                                _currentPost
                                                                    .userId
                                                              ] ??
                                                          _currentPost
                                                              .userNickName,
                                                      size: 38,
                                                      userId:
                                                          _currentPost.userId,
                                                    ),
                                              )
                                            : IluInitialAvatar(
                                                name:
                                                    profileProvider
                                                        .userNicknames[
                                                          _currentPost.userId
                                                        ] ??
                                                    _currentPost.userNickName,
                                                size: 38,
                                                userId: _currentPost.userId,
                                              ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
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
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    color: context.textPrimary,
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                                ),
                                              ),
                                              if (teamName != null &&
                                                  teamName.isNotEmpty) ...[
                                                const SizedBox(width: 6),
                                                Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 7,
                                                        vertical: 2,
                                                      ),
                                                  decoration: BoxDecoration(
                                                    color:
                                                        (userTeam?.color ??
                                                                selectedColor)
                                                            .withValues(
                                                              alpha: 0.10,
                                                            ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          999,
                                                        ),
                                                  ),
                                                  child: Text(
                                                    userTeam?.symplename ??
                                                        teamName,
                                                    style: TextStyle(
                                                      fontSize: 10,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      color:
                                                          userTeam?.color ??
                                                          selectedColor,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            timeAgo(_currentPost.createdAt),
                                            style: const TextStyle(
                                              color: GRAYSCALE_LABEL_400,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                        InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: () {
                            _showPostOptionBottomSheet(
                              context,
                              _currentPost,
                              feedProvider,
                              isOwner,
                            );
                          },
                          child: const Padding(
                            padding: EdgeInsets.all(6.0),
                            child: Icon(
                              Icons.more_horiz,
                              color: GRAYSCALE_LABEL_500,
                              size: 20,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // 본문
                    IluSharedPollText(
                      rawText: _currentPost.text,
                      postId: _currentPost.id,
                      stripHashtags: _currentPost.hashtags,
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
                              settings: const RouteSettings(name: '피드_검색'),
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
                    const SizedBox(height: 12),
                    // 이미지/동영상 원본 비율 갤러리 (라운지 피드와 동일)
                    if (_currentPost.mediaUrls.isNotEmpty) ...[
                      FeedMediaGallery(
                        post: _currentPost,
                        accentColor: selectedColor,
                        maxSingleHeight: 500,
                        multiItemHeight: 260,
                      ),
                      const SizedBox(height: 14),
                    ],
                    // 좋아요, 댓글, 공유, 저장 버튼 (라운지 피드와 동일한 미니멀 스타일)
                    StreamBuilder<DocumentSnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('posts')
                          .doc(_currentPost.id)
                          .snapshots(),
                      builder: (context, snap) {
                        final currentUserId =
                            FirebaseAuth.instance.currentUser?.uid;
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
                            SparkleLikeButton(
                              isLiked: isLiked,
                              count: likesCount,
                              onTap: currentUserId == null
                                  ? null
                                  : () => feedProvider.toggleLikeAndNotify(
                                      postId: _currentPost.id,
                                      post: _currentPost,
                                      currentUserId: currentUserId,
                                      postOwnerId: _currentPost.userId,
                                    ),
                            ),
                            const SizedBox(width: 14),
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => _commentFocusNode.requestFocus(),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 2,
                                  vertical: 4,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      CupertinoIcons.chat_bubble,
                                      size: 18,
                                      color: context.textSecondary,
                                    ),
                                    const SizedBox(width: 5),
                                    Consumer<CommentProvider>(
                                      builder: (context, cp, _) {
                                        final count = cp
                                            .getComments(_currentPost.id)
                                            .length;
                                        return Text(
                                          '$count',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                            color: context.textSecondary,
                                          ),
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () {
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
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 2,
                                  vertical: 4,
                                ),
                                child: Icon(
                                  Icons.ios_share_rounded,
                                  size: 19,
                                  color: context.textSecondary,
                                ),
                              ),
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
                                return GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () async {
                                    if (currentUserId == null) {
                                      LiquidGlassToast.show(context, '로그인 후 게시물을 저장할 수 있습니다.');
                                      return;
                                    }
                                    try {
                                      final nowSaved = await feedProvider
                                          .toggleSavePost(
                                            postId: _currentPost.id,
                                            userId: currentUserId,
                                          );
                                      if (!context.mounted) return;
                                      LiquidGlassToast.show(context, nowSaved
                                                ? '저장함에 게시물을 담았어요!'
                                                : '저장에서 해제되었습니다.', duration: const Duration(
                                            milliseconds: 1400,
                                          ));
                                    } catch (e) {
                                      if (!context.mounted) return;
                                      LiquidGlassToast.show(context, '저장 처리 실패: $e');
                                    }
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 2,
                                      vertical: 4,
                                    ),
                                    child: Icon(
                                      isSaved
                                          ? Icons.bookmark_rounded
                                          : Icons.bookmark_border_rounded,
                                      size: 20,
                                      color: isSaved
                                          ? context.readableColor(accentColor)
                                          : context.textSecondary,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            // 독립 에디토리얼 댓글 카드
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: context.cardColor,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: context.borderColor),
                boxShadow: [
                  BoxShadow(
                    color: BLACK.withValues(alpha: 0.04),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Consumer<CommentProvider>(
                builder: (context, commentProvider, child) {
                  final comments = commentProvider.getComments(
                    _currentPost.id,
                  );
                  final readableTeam = context.readableColor(selectedColor);
                  final isDark = context.isDarkMode;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            '댓글',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: context.textPrimary,
                              letterSpacing: -0.2,
                            ),
                          ),
                          const SizedBox(width: 7),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: selectedColor.withValues(
                                alpha: isDark ? 0.24 : 0.09,
                              ),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${comments.length}',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: readableTeam,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      if (comments.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 22),
                          child: Center(
                            child: Column(
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: context.surfaceAltColor,
                                    borderRadius: BorderRadius.circular(15),
                                  ),
                                  child: Icon(
                                    CupertinoIcons.chat_bubble,
                                    size: 20,
                                    color: context.textMuted,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  '아직 첫 댓글이 없어요',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                    color: context.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '응원 한마디를 가볍게 남겨보세요.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: context.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      else ...[
                        () {
                          final parentComments = comments
                              .where((c) => c.reComments.isEmpty)
                              .toList();
                          final replyComments = comments
                              .where((c) => c.reComments.isNotEmpty)
                              .toList();
                          return ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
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
                        }(),
                      ],
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
          ],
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
        child: Builder(
          builder: (context) {
            final keyboardOpen = MediaQuery.of(context).viewInsets.bottom > 0;
            final bottomInset = MediaQuery.of(context).padding.bottom;
            final bottomPad = keyboardOpen
                ? 8.0
                : (bottomInset > 0
                      ? (bottomInset * 0.45).clamp(12.0, 18.0)
                      : 12.0);
            return Padding(
              padding: EdgeInsets.fromLTRB(14, 0, 14, bottomPad),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_replyParentId != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: LiquidGlassSurface(
                        borderRadius: 999,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 7,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                _replyToUserName != null
                                    ? '@$_replyToUserName님에게 답글 작성 중'
                                    : '답글 작성 중',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: context.readableColor(selectedColor),
                                ),
                              ),
                            ),
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => setState(() {
                                _replyParentId = null;
                                _replyToUserName = null;
                                _replyToUserId = null;
                              }),
                              child: Icon(
                                Icons.close_rounded,
                                size: 16,
                                color: context.readableColor(selectedColor),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  LiquidGlassSurface(
                    borderRadius: 28,
                    padding: const EdgeInsets.fromLTRB(16, 4, 6, 4),
                    border: Border.all(
                      color: _hasCommentText
                          ? selectedColor.withValues(alpha: 0.55)
                          : WHITE.withValues(
                              alpha: context.isDarkMode ? 0.26 : 0.65,
                            ),
                      width: 1.0,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: TextFormField(
                            focusNode: _commentFocusNode,
                            controller: _commentsController,
                            cursorColor: context.readableColor(selectedColor),
                            cursorHeight: 18,
                            minLines: 1,
                            maxLines: 4,
                            keyboardType: TextInputType.multiline,
                            textInputAction: TextInputAction.newline,
                            enableIMEPersonalizedLearning: true,
                            style: TextStyle(
                              fontSize: 13.5,
                              height: 1.4,
                              color: context.textPrimary,
                              decoration: TextDecoration.none,
                            ),
                            decoration: InputDecoration(
                              isDense: true,
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 8,
                              ),
                              hintText: _replyParentId == null
                                  ? '따뜻한 댓글을 남겨보세요'
                                  : (_replyToUserName != null
                                        ? '@$_replyToUserName님에게 답글'
                                        : '답글을 입력하세요'),
                              hintStyle: TextStyle(
                                color: context.textMuted,
                                fontSize: 13.5,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        GestureDetector(
                              onTap: !_hasCommentText
                                  ? null
                                  : () async {
                                      final text = _commentsController.text
                                          .trim();
                                      if (text.isEmpty) return;
                                      HapticFeedback.lightImpact();
                                      final currentUser =
                                          FirebaseAuth.instance.currentUser!;
                                      final comment = CommentModel(
                                        id: '',
                                        postId: _currentPost.id,
                                        userId: currentUser.uid,
                                        userName:
                                            currentUser.displayName ?? '익명',
                                        text: text,
                                        reComments: _replyParentId ?? '',
                                        createdAt: DateTime.now(),
                                        likesCount: 0,
                                      );
                                      await context
                                          .read<CommentProvider>()
                                          .addCommentAndNotify(
                                            postId: _currentPost.id,
                                            comment: comment,
                                            currentUserId: currentUser.uid,
                                            postOwnerId: _currentPost.userId,
                                            parentCommentOwnerId:
                                                _replyParentId == null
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
                                    },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                width: 34,
                                height: 34,
                                margin: const EdgeInsets.only(bottom: 1),
                                decoration: BoxDecoration(
                                  color: _hasCommentText
                                      ? selectedColor
                                      : (context.isDarkMode
                                            ? WHITE.withValues(alpha: 0.16)
                                            : const Color(0xFFCBD5E1)),
                                  shape: BoxShape.circle,
                                  boxShadow: _hasCommentText
                                      ? [
                                          BoxShadow(
                                            color: selectedColor.withValues(
                                              alpha: 0.28,
                                            ),
                                            blurRadius: 10,
                                            offset: const Offset(0, 3),
                                          ),
                                        ]
                                      : null,
                                ),
                                child: const Icon(
                                  Icons.arrow_upward_rounded,
                                  color: WHITE,
                                  size: 18,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
      ),
    );
  }

  Widget _buildCommentAvatar(String userId, double size) {
    return Consumer<ProfileProvider>(
      builder: (context, profileProvider, child) {
        profileProvider.subscribeUserProfile(userId);
        final url = profileProvider.userProfiles[userId];
        return ClipOval(
          child: Container(
            width: size,
            height: size,
            color: context.surfaceAltColor,
            child: (url != null && url.isNotEmpty)
                ? CachedNetworkImage(
                    imageUrl: url,
                    width: size,
                    height: size,
                    fit: BoxFit.cover,
                    memCacheWidth: (size * 3).round(),
                    memCacheHeight: (size * 3).round(),
                    fadeInDuration: Duration.zero,
                    fadeOutDuration: Duration.zero,
                    useOldImageOnUrlChange: true,
                    placeholder: (_, _) => IluInitialAvatar(
                      name: profileProvider.userNicknames[userId] ?? '',
                      size: size,
                      userId: userId,
                    ),
                    errorWidget: (_, _, _) => IluInitialAvatar(
                      name: profileProvider.userNicknames[userId] ?? '',
                      size: size,
                      userId: userId,
                    ),
                  )
                : IluInitialAvatar(
                    name: profileProvider.userNicknames[userId] ?? '',
                    size: size,
                    userId: userId,
                  ),
          ),
        );
      },
    );
  }

  Widget _commentsWidgets(
    CommentModel c,
    List<CommentModel> replies,
    String? currentUserId,
    CommentProvider commentProvider,
    BuildContext context,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildCommentAvatar(c.userId, 32),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 닉네임 · 시간 + 우측 좋아요 / 더보기
                Row(
                  children: [
                    Flexible(
                      child: Consumer<ProfileProvider>(
                        builder: (context, profileProvider, child) {
                          profileProvider.subscribeUserProfile(c.userId);
                          final nickname =
                              profileProvider.userNicknames[c.userId] ??
                              c.userName;
                          return Text(
                            nickname,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: context.textPrimary,
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      timeAgo(c.createdAt),
                      style: TextStyle(fontSize: 11, color: context.textMuted),
                    ),
                    const Spacer(),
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
                        return SparkleLikeButton(
                          isLiked: isLiked,
                          count: updatedComment.likesCount ?? 0,
                          iconSize: 15,
                          fontSize: 11,
                          hideZeroCount: true,
                          burstRadius: 13.5,
                          inactiveColor: context.textMuted,
                          onTap: currentUserId != null
                              ? () => commentProvider.commentLikeAndNotify(
                                  commentId: c.id,
                                  comment: updatedComment,
                                  currentUserId: currentUserId,
                                  commentOwnerId: c.userId,
                                )
                              : null,
                        );
                      },
                    ),
                    if (currentUserId != null)
                      PopupMenuButton<String>(
                        padding: EdgeInsets.zero,
                        color: context.cardColor,
                        child: Padding(
                          padding: const EdgeInsets.only(left: 6, top: 2, bottom: 2),
                          child: Icon(
                            Icons.more_horiz,
                            size: 16,
                            color: context.textMuted,
                          ),
                        ),
                        onSelected: (value) async {
                          if (value == 'delete') {
                            showDialog(
                              context: context,
                              builder: (context) => ConfirmationDialog(
                                title: '댓글 삭제',
                                content: '댓글을 삭제 하시겠습니까?',
                                onConfirm: () async {
                                  await commentProvider.deleteCommentCascade(c);
                                },
                              ),
                            );
                          } else if (value == 'report') {
                            final reporter = FirebaseAuth.instance.currentUser;
                            if (reporter == null) {
                              LiquidGlassToast.show(context, '로그인이 필요합니다', type: LiquidGlassToastType.error, duration: const Duration(seconds: 2));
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
                            return const [
                              PopupMenuItem(
                                value: 'delete',
                                child: Text(
                                  '삭제하기',
                                  style: TextStyle(color: Colors.red),
                                ),
                              ),
                            ];
                          }
                          return [
                            PopupMenuItem(
                              value: 'report',
                              child: Text(
                                '신고하기',
                                style: TextStyle(color: context.textPrimary),
                              ),
                            ),
                            const PopupMenuItem(
                              value: 'block',
                              child: Text(
                                '사용자 차단',
                                style: TextStyle(color: RED_DANGER_TEXT_50),
                              ),
                            ),
                          ];
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  c.text,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.45,
                    color: context.textPrimary,
                  ),
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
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
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Text(
                          '답글 달기',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: context.textMuted,
                          ),
                        ),
                      ),
                    ),
                    if (replies.isNotEmpty) ...[
                      const SizedBox(width: 14),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          setState(() {
                            _replyVisibility[c.id] =
                                !(_replyVisibility[c.id] ?? true);
                          });
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                (_replyVisibility[c.id] ?? true)
                                    ? Icons.keyboard_arrow_up_rounded
                                    : Icons.keyboard_arrow_down_rounded,
                                size: 15,
                                color: context.textMuted,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                (_replyVisibility[c.id] ?? true)
                                    ? '답글 숨기기'
                                    : '답글 ${replies.length}개 보기',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: context.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                // 답글 목록 (YouTube · Instagram 스타일: 1단 고정 들여쓰기 + @멘션 표시)
                if (replies.isNotEmpty && (_replyVisibility[c.id] ?? true))
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Column(
                      children: () {
                        final all = commentProvider.getComments(
                          _currentPost.id,
                        );
                        final List<CommentModel> flatReplies = [];
                        void collectDescendants(String parentId) {
                          final children = all
                              .where((r) => r.reComments == parentId)
                              .toList();
                          for (final child in children) {
                            flatReplies.add(child);
                            collectDescendants(child.id);
                          }
                        }

                        collectDescendants(c.id);

                        final commentById = {
                          c.id: c,
                          for (final r in flatReplies) r.id: r,
                        };

                        return flatReplies.map((reply) {
                          final parent = commentById[reply.reComments];
                          final showMention =
                              parent != null && parent.id != c.id;
                          return _buildReply(
                            reply,
                            commentProvider,
                            currentUserId,
                            mentionUserId: showMention ? parent.userId : null,
                            mentionFallbackName: showMention
                                ? parent.userName
                                : null,
                          );
                        }).toList();
                      }(),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReply(
    CommentModel reply,
    CommentProvider commentProvider,
    String? currentUserId, {
    String? mentionUserId,
    String? mentionFallbackName,
  }) {
    final bool isOwner = currentUserId != null && reply.userId == currentUserId;
    final teamColor =
        context.read<TeamProvider>().selectedTeam?.color ?? BUTTON;
    final readableTeam = context.readableColor(teamColor);

    return KeyedSubtree(
      key: ValueKey(reply.id),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildCommentAvatar(reply.userId, 26),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Consumer<ProfileProvider>(
                          builder: (context, profileProvider, child) {
                            profileProvider.subscribeUserProfile(reply.userId);
                            final nickname =
                                profileProvider.userNicknames[reply.userId] ??
                                reply.userName;
                            return Text(
                              nickname,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: context.textPrimary,
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        timeAgo(reply.createdAt),
                        style: TextStyle(
                          fontSize: 10.5,
                          color: context.textMuted,
                        ),
                      ),
                      const Spacer(),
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
                          return SparkleLikeButton(
                            isLiked: isLiked,
                            count: updatedReply.likesCount ?? 0,
                            iconSize: 14,
                            fontSize: 10.5,
                            hideZeroCount: true,
                            burstRadius: 12.5,
                            inactiveColor: context.textMuted,
                            onTap: currentUserId != null
                                ? () => commentProvider.commentLikeAndNotify(
                                    commentId: reply.id,
                                    comment: updatedReply,
                                    currentUserId: currentUserId,
                                    commentOwnerId: reply.userId,
                                  )
                                : null,
                          );
                        },
                      ),
                      if (isOwner)
                        PopupMenuButton<String>(
                          padding: EdgeInsets.zero,
                          color: context.cardColor,
                          child: Padding(
                            padding: const EdgeInsets.only(left: 6, top: 2, bottom: 2),
                            child: Icon(
                              Icons.more_horiz,
                              size: 15,
                              color: context.textMuted,
                            ),
                          ),
                          onSelected: (value) async {
                            showDialog(
                              context: context,
                              builder: (context) => ConfirmationDialog(
                                title: '답글 삭제',
                                content: '답글을 삭제 하시겠습니까?',
                                onConfirm: () async {
                                  await commentProvider.deleteCommentCascade(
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
                    ],
                  ),
                  const SizedBox(height: 2),
                  Consumer<ProfileProvider>(
                    builder: (context, profileProvider, _) {
                      String? mentionName;
                      if (mentionUserId != null) {
                        profileProvider.subscribeUserProfile(mentionUserId);
                        mentionName =
                            profileProvider.userNicknames[mentionUserId] ??
                            mentionFallbackName;
                      }
                      return Text.rich(
                        TextSpan(
                          children: [
                            if (mentionName != null && mentionName.isNotEmpty)
                              TextSpan(
                                text: '@$mentionName ',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: readableTeam,
                                ),
                              ),
                            TextSpan(
                              text: reply.text,
                              style: TextStyle(
                                fontSize: 13,
                                height: 1.42,
                                color: context.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 4),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      final profileProvider = context.read<ProfileProvider>();
                      final nickname =
                          profileProvider.userNicknames[reply.userId] ??
                          reply.userName;
                      setState(() {
                        _replyParentId = reply.id;
                        _replyToUserName = nickname;
                        _replyToUserId = reply.userId;
                      });
                      _commentFocusNode.requestFocus();
                    },
                    child: Text(
                      '답글 달기',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: context.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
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
                        settings: const RouteSettings(name: '피드_수정'),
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
                            LiquidGlassToast.show(pageContext, '게시물을 삭제했습니다', type: LiquidGlassToastType.success, duration: const Duration(seconds: 2));
                            Navigator.of(pageContext).pop();
                          } catch (_) {
                            if (!mounted) return;
                            LiquidGlassToast.show(pageContext, '게시물 삭제에 실패했습니다', type: LiquidGlassToastType.error, duration: const Duration(seconds: 2));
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
                      LiquidGlassToast.show(context, '로그인이 필요합니다', type: LiquidGlassToastType.error, duration: Duration(seconds: 2));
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
                            Navigator.pop(context);
                            LiquidGlassToast.show(context, '신고 중 오류가 발생했습니다', type: LiquidGlassToastType.error, duration: Duration(seconds: 2));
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
                  LiquidGlassToast.show(context, '로그인이 필요합니다', type: LiquidGlassToastType.error, duration: Duration(seconds: 2));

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
}
