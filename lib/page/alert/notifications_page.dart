import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/model/market_post_model.dart';
import 'package:lockerroom/model/meetup_model.dart';
import 'package:lockerroom/model/notification_model.dart';
import 'package:lockerroom/model/post_model.dart';
import 'package:lockerroom/model/team_news_model.dart';
import 'package:lockerroom/page/afterMarket/after_market_detail_page.dart';
import 'package:lockerroom/page/feed/feed_detail_page.dart';
import 'package:lockerroom/page/intution_record/intution_record_detail_page.dart';
import 'package:lockerroom/page/meetup/meetup_detail_page.dart';
import 'package:lockerroom/page/myPage/user_detail_page.dart';
import 'package:lockerroom/page/news/team_news_detail_page.dart';
import 'package:lockerroom/page/seat_view/seat_view_feed_page.dart';
import 'package:lockerroom/provider/notification_provider.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:lockerroom/widgets/liquid_glass_ui.dart';
import 'package:provider/provider.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  static const _filters = <({String id, String label})>[
    (id: 'all', label: '전체'),
    (id: 'like', label: '좋아요'),
    (id: 'comment', label: '댓글'),
    (id: 'social', label: '모임·팔로우'),
    (id: 'news', label: '뉴스'),
  ];

  String _selectedFilter = 'all';

  @override
  void initState() {
    super.initState();
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        context.read<NotificationProvider>().listen(userId);
        // 페이지 진입시 모든 알림을 읽음 처리
        context.read<NotificationProvider>().markAllAsRead(userId);
      });
    }
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  String _formatRelative(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);
    if (diff.inSeconds < 60) {
      return '방금 전';
    }
    if (diff.inMinutes < 60) {
      return '${diff.inMinutes}분 전';
    }
    if (diff.inHours < 24) {
      return '${diff.inHours}시간 전';
    }
    if (diff.inDays < 7) return '${diff.inDays}일 전';
    final mm = date.month.toString().padLeft(2, '0');
    final dd = date.day.toString().padLeft(2, '0');
    return date.year == now.year ? '$mm.$dd' : '${date.year}.$mm.$dd';
  }

  String _categoryOf(String type) {
    if (type == 'feedLike' || type == 'commentLike') return 'like';
    if (type == 'comment' ||
        type == 'marketComment' ||
        type == 'seatViewComment' ||
        type == 'attendanceComment') {
      return 'comment';
    }
    if (type == 'follow' || type.startsWith('meetup_')) return 'social';
    if (type == 'team_news' || type == 'quiz_ranking') return 'news';
    return 'other';
  }

  List<AppNotification> _applyFilter(List<AppNotification> all) {
    if (_selectedFilter == 'all') return all;
    return all.where((n) => _categoryOf(n.type) == _selectedFilter).toList();
  }

  List<({String label, List<AppNotification> items})> _groupByDate(
    List<AppNotification> list,
  ) {
    final groups = <({String label, DateTime day, List<AppNotification> items})>[];
    for (final n in list) {
      final dt = n.createdAt ?? DateTime.now();
      if (groups.isEmpty || !_isSameDay(groups.last.day, dt)) {
        groups.add((label: _formatRelative(dt), day: dt, items: [n]));
      } else {
        groups.last.items.add(n);
      }
    }
    return groups.map((g) => (label: g.label, items: g.items)).toList();
  }

  ({Color bg, Color fg, IconData icon}) _badgeSpecForType(String type) {
    if (type == 'feedLike' || type == 'commentLike') {
      return (
        bg: const Color(0xFFFFE4E6),
        fg: const Color(0xFFE11D48),
        icon: Icons.favorite_rounded,
      );
    }
    if (type == 'comment' ||
        type == 'marketComment' ||
        type == 'seatViewComment' ||
        type == 'attendanceComment') {
      return (
        bg: const Color(0xFFE0F2FE),
        fg: const Color(0xFF0284C7),
        icon: Icons.chat_bubble_rounded,
      );
    }
    if (type == 'follow') {
      return (
        bg: const Color(0xFFEDE9FE),
        fg: const Color(0xFF7C3AED),
        icon: Icons.person_add_alt_1_rounded,
      );
    }
    if (type.startsWith('meetup_')) {
      return (
        bg: const Color(0xFFDCFCE7),
        fg: const Color(0xFF15803D),
        icon: Icons.groups_rounded,
      );
    }
    if (type == 'team_news' || type == 'quiz_ranking') {
      return (
        bg: const Color(0xFFFEF3C7),
        fg: const Color(0xFFB45309),
        icon: type == 'quiz_ranking'
            ? Icons.emoji_events_rounded
            : Icons.campaign_rounded,
      );
    }
    return (
      bg: const Color(0xFFFEE2E2),
      fg: const Color(0xFFDC2626),
      icon: Icons.report_outlined,
    );
  }

  ({Color bg, Color fg}) _initialPalette(String seed) {
    const palettes = <({Color bg, Color fg})>[
      (bg: Color(0xFFE2E8F0), fg: Color(0xFF1E293B)),
      (bg: Color(0xFFDBEAFE), fg: Color(0xFF1E40AF)),
      (bg: Color(0xFFE0F2FE), fg: Color(0xFF075985)),
      (bg: Color(0xFFEDE9FE), fg: Color(0xFF5B21B6)),
      (bg: Color(0xFFDCFCE7), fg: Color(0xFF166534)),
      (bg: Color(0xFFFCE7F3), fg: Color(0xFF9D174D)),
    ];
    final code = seed.isEmpty ? 0 : seed.codeUnitAt(0);
    return palettes[code % palettes.length];
  }

  String _actionTextFor(AppNotification n) {
    switch (n.type) {
      case 'follow':
        return '님이 팔로우하기 시작했어요.';
      case 'feedLike':
        return '님이 게시글을 좋아해요.';
      case 'comment':
        return '님이 게시글에 댓글을 남겼어요.';
      case 'commentLike':
        return '님이 댓글을 좋아해요.';
      case 'marketComment':
        return '님이 마켓 글에 댓글을 남겼어요.';
      case 'seatViewComment':
        return '님이 좌석 시야에 댓글을 남겼어요.';
      case 'attendanceComment':
        return '님이 직관기록에 댓글을 남겼어요.';
      case 'meetup_request':
        return '님이 모임 참여를 신청했어요.';
      case 'meetup_approved':
        return ' 모임 참여가 승인되었어요.';
      case 'meetup_rejected':
        return ' 모임 참여가 거절되었어요.';
      case 'meetup_joined':
        return '님이 모임에 참여했어요.';
      case 'market_post_report':
        return '마켓 게시글 신고가 접수되었어요.';
      case 'report':
        return '게시글 신고가 접수되었어요.';
      case 'market_comment_report':
        return '마켓 댓글 신고가 접수되었어요.';
      case 'comment_report':
      case 'coment_report':
        return '피드 댓글 신고가 접수되었어요.';
      default:
        return n.preview ?? '새 알림이 도착했어요.';
    }
  }

  String _previewTextFor(AppNotification n) {
    if (n.type == 'team_news') {
      return (n.preview ?? n.articleTitle ?? '구단 속보가 도착했습니다.').trim();
    }
    if (n.type == 'comment' ||
        n.type == 'marketComment' ||
        n.type == 'seatViewComment' ||
        n.type == 'attendanceComment' ||
        n.type == 'meetup_request' ||
        n.type == 'meetup_approved' ||
        n.type == 'meetup_rejected') {
      return (n.preview ?? '').trim();
    }
    return '';
  }

  Future<void> _handleTapNotification(
    BuildContext context,
    AppNotification n,
  ) async {
    final isFeedLike = n.type == 'feedLike';
    final commentLike = n.type == 'commentLike';
    final isComment = n.type == 'comment';
    final isMarketComment = n.type == 'marketComment';
    final isSeatViewComment = n.type == 'seatViewComment';
    final isAttendanceComment = n.type == 'attendanceComment';
    final isTeamNews = n.type == 'team_news';

    if (isTeamNews && n.articleUrl != null && n.articleUrl!.isNotEmpty) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => TeamNewsDetailPage.fromUrl(
            url: n.articleUrl!,
            title: n.articleTitle ?? n.preview ?? n.userNickName,
            source: '야구 뉴스',
            category: NewsCategory.transfer,
          ),
        ),
      );
      return;
    }

    if (n.postId != null && n.postId!.isNotEmpty) {
      if (isFeedLike || isComment) {
        try {
          final postDoc = await FirebaseFirestore.instance
              .collection('posts')
              .doc(n.postId)
              .get();
          if (postDoc.exists) {
            final post = PostModel.fromDoc(postDoc);
            if (!context.mounted) return;
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => FeedDetailPage(post: post),
              ),
            );
          } else {
            if (!context.mounted) return;
            LiquidGlassToast.show(
              context,
              '게시물을 찾을 수 없습니다',
              type: LiquidGlassToastType.error,
              duration: const Duration(seconds: 2),
            );
          }
        } catch (_) {
          if (!context.mounted) return;
          LiquidGlassToast.show(
            context,
            '오류가 발생했습니다',
            type: LiquidGlassToastType.error,
            duration: const Duration(seconds: 2),
          );
        }
      } else if (isSeatViewComment) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const SeatViewFeedPage()),
        );
      } else if (isAttendanceComment) {
        final parts = n.postId!.split('_');
        if (parts.length >= 2) {
          final ownerUid = parts.first;
          final gameId = parts.sublist(1).join('_');
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => IntutionRecordDetailPage(
                gameId: gameId,
                ownerUserId: ownerUid,
              ),
            ),
          );
        }
      } else if (isMarketComment) {
        try {
          final marketPostDoc = await FirebaseFirestore.instance
              .collection('market_posts')
              .doc(n.postId)
              .get();
          if (marketPostDoc.exists) {
            final marketPost = MarketPostModel.fromDoc(marketPostDoc);
            if (!context.mounted) return;
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => AfterMarketDetailPage(
                  marketPost: marketPost,
                  postId: n.postId!,
                ),
              ),
            );
          } else {
            if (!context.mounted) return;
            LiquidGlassToast.show(
              context,
              '게시물을 찾을 수 없습니다',
              type: LiquidGlassToastType.error,
              duration: const Duration(seconds: 2),
            );
          }
        } catch (_) {
          if (!context.mounted) return;
          LiquidGlassToast.show(
            context,
            '오류가 발생했습니다',
            type: LiquidGlassToastType.error,
            duration: const Duration(seconds: 2),
          );
        }
      }
      return;
    }

    if (commentLike && n.commentId != null && n.commentId!.isNotEmpty) {
      try {
        final commentDoc = await FirebaseFirestore.instance
            .collection('comments')
            .doc(n.commentId)
            .get();
        if (commentDoc.exists) {
          final commentPostId = commentDoc.data()?['postId'] as String?;
          if (commentPostId != null && commentPostId.isNotEmpty) {
            final postDoc = await FirebaseFirestore.instance
                .collection('posts')
                .doc(commentPostId)
                .get();
            if (postDoc.exists) {
              final post = PostModel.fromDoc(postDoc);
              if (!context.mounted) return;
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => FeedDetailPage(post: post),
                ),
              );
            }
          }
        } else {
          if (!context.mounted) return;
          LiquidGlassToast.show(
            context,
            '댓글을 찾을 수 없습니다',
            type: LiquidGlassToastType.error,
            duration: const Duration(seconds: 2),
          );
        }
      } catch (_) {
        if (!context.mounted) return;
        LiquidGlassToast.show(
          context,
          '오류가 발생했습니다',
          type: LiquidGlassToastType.error,
          duration: const Duration(seconds: 2),
        );
      }
      return;
    }

    if (n.meetupId != null && n.meetupId!.isNotEmpty) {
      try {
        final meetupDoc = await FirebaseFirestore.instance
            .collection('meetups')
            .doc(n.meetupId)
            .get();
        if (meetupDoc.exists) {
          final meetup = MeetupModel.fromFirestore(meetupDoc);
          if (!context.mounted) return;
          Navigator.push(
            context,
            MaterialPageRoute(
              settings: const RouteSettings(name: 'MeetupDetailPage'),
              builder: (context) =>
                  MeetupDetailPage(meetup: meetup, meetupId: n.meetupId!),
            ),
          );
        } else {
          if (!context.mounted) return;
          LiquidGlassToast.show(
            context,
            '모임을 찾을 수 없습니다',
            type: LiquidGlassToastType.error,
            duration: const Duration(seconds: 2),
          );
        }
      } catch (_) {
        if (!context.mounted) return;
        LiquidGlassToast.show(
          context,
          '오류가 발생했습니다',
          type: LiquidGlassToastType.error,
          duration: const Duration(seconds: 2),
        );
      }
      return;
    }

    if (n.type == 'follow' && n.fromUserId.isNotEmpty) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => UserDetailPage(userId: n.fromUserId),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<NotificationProvider>();
    final rawTeamColor =
        context.watch<TeamProvider>().selectedTeam?.color ?? BUTTON;
    final accentColor = context.readableColor(rawTeamColor);
    final selectedChipFg =
        ThemeData.estimateBrightnessForColor(accentColor) == Brightness.dark
        ? Colors.white
        : Colors.black;

    final filtered = _applyFilter(provider.notifications);
    final groups = _groupByDate(filtered);

    return Scaffold(
      backgroundColor: context.bgColor,
      appBar: AppBar(
        title: Text(
          '알림',
          style: TextStyle(
            fontSize: 16.5,
            fontWeight: FontWeight.w800,
            color: context.textPrimary,
          ),
        ),
        backgroundColor: context.bgColor,
        foregroundColor: context.textPrimary,
        scrolledUnderElevation: 0,
        elevation: 0,
      ),
      body: provider.isLoading
          ? Center(child: CircularProgressIndicator(color: accentColor))
          : Column(
              children: [
                // 카테고리 필터 칩
                SizedBox(
                  height: 46,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                    itemCount: _filters.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 7),
                    itemBuilder: (_, idx) {
                      final f = _filters[idx];
                      final isSelected = _selectedFilter == f.id;
                      return GestureDetector(
                        onTap: () => setState(() => _selectedFilter = f.id),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: isSelected ? accentColor : context.cardColor,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: isSelected
                                  ? Colors.transparent
                                  : context.borderColor,
                            ),
                          ),
                          child: Text(
                            f.label,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: isSelected
                                  ? FontWeight.w800
                                  : FontWeight.w700,
                              color: isSelected
                                  ? selectedChipFg
                                  : context.textSecondary,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                // 목록 또는 빈 상태
                Expanded(
                  child: groups.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 48),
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
                                    Icons.notifications_none_rounded,
                                    color: context.textMuted,
                                    size: 26,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  '아직 도착한 알림이 없어요',
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w800,
                                    color: context.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  _selectedFilter == 'all'
                                      ? '좋아요, 댓글, 모임 소식이 여기에 모여요.'
                                      : '선택한 카테고리의 소식이 여기에 모여요.',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: context.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                          itemCount: groups.length,
                          itemBuilder: (_, gIdx) {
                            final group = groups[gIdx];
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: EdgeInsets.fromLTRB(
                                    4,
                                    gIdx == 0 ? 6 : 16,
                                    4,
                                    8,
                                  ),
                                  child: Text(
                                    group.label,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                      color: context.textSecondary,
                                    ),
                                  ),
                                ),
                                Container(
                                  clipBehavior: Clip.antiAlias,
                                  decoration: BoxDecoration(
                                    color: context.cardColor,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: context.borderColor,
                                    ),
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
                                      for (
                                        int i = 0;
                                        i < group.items.length;
                                        i++
                                      ) ...[
                                        if (i > 0)
                                          Padding(
                                            padding: const EdgeInsets.only(
                                              left: 68,
                                              right: 14,
                                            ),
                                            child: Divider(
                                              height: 1,
                                              thickness: 1,
                                              color: context.borderColor
                                                  .withValues(alpha: 0.65),
                                            ),
                                          ),
                                        _buildNotificationRow(
                                          context,
                                          provider,
                                          group.items[i],
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }

  Widget _buildNotificationRow(
    BuildContext context,
    NotificationProvider provider,
    AppNotification n,
  ) {
    final isTeamNews = n.type == 'team_news';
    final badge = _badgeSpecForType(n.type);
    final createdAt = n.createdAt ?? DateTime.now();
    final preview = _previewTextFor(n);

    return Slidable(
      key: ValueKey(n.id),
      endActionPane: ActionPane(
        motion: const ScrollMotion(),
        extentRatio: 0.22,
        children: [
          SlidableAction(
            onPressed: (ctx) async {
              try {
                await provider.deleteNotification(n.id);
                if (!mounted) return;
                LiquidGlassToast.show(
                  context,
                  '알림이 삭제되었습니다',
                  type: LiquidGlassToastType.success,
                  duration: const Duration(seconds: 2),
                );
              } catch (_) {
                if (!mounted) return;
                LiquidGlassToast.show(
                  context,
                  '알림 삭제에 실패했습니다',
                  type: LiquidGlassToastType.error,
                  duration: const Duration(seconds: 2),
                );
              }
            },
            backgroundColor: const Color(0xFFF43F5E),
            icon: Icons.delete_outline_rounded,
            foregroundColor: Colors.white,
          ),
        ],
      ),
      child: FutureBuilder<DocumentSnapshot<Map<String, dynamic>>?>(
        future: (n.fromUserId.isEmpty || n.fromUserId == 'system')
            ? Future.value(null)
            : FirebaseFirestore.instance
                  .collection('users')
                  .doc(n.fromUserId)
                  .get(),
        builder: (context, snap) {
          final data = snap.data?.data() ?? {};
          final fetchedName = (data['userNickName'] as String?)?.trim();
          final name =
              (n.userNickName.isNotEmpty
                      ? n.userNickName
                      : (fetchedName ?? '알 수 없음'))
                  .trim();
          final imageUrl = (data['profileImage'] as String?) ?? '';
          final initial = name.isNotEmpty ? name.characters.first : '?';
          final palette = _initialPalette(name);
          final teamLogo = isTeamNews
              ? context
                    .read<TeamProvider>()
                    .findTeamByName(n.teamSymple ?? '')
                    ?.logoPath
              : null;

          return InkWell(
            onTap: () => _handleTapNotification(context, n),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // 아바타 + 유형 미니 배지
                  GestureDetector(
                    onTap: (!isTeamNews &&
                            n.fromUserId.isNotEmpty &&
                            n.fromUserId != 'system')
                        ? () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  UserDetailPage(userId: n.fromUserId),
                            ),
                          )
                        : null,
                    child: SizedBox(
                      width: 44,
                      height: 44,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isTeamNews ? Colors.white : palette.bg,
                              border: isTeamNews
                                  ? Border.all(color: context.borderColor)
                                  : null,
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: isTeamNews
                                ? (teamLogo != null
                                      ? Image.asset(
                                          teamLogo,
                                          fit: BoxFit.contain,
                                        )
                                      : Icon(
                                          Icons.campaign_rounded,
                                          color: badge.fg,
                                          size: 20,
                                        ))
                                : (imageUrl.isNotEmpty
                                      ? CachedNetworkImage(
                                          imageUrl: imageUrl,
                                          fit: BoxFit.cover,
                                          errorWidget: (_, __, ___) => Center(
                                            child: Text(
                                              initial.toUpperCase(),
                                              style: TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w800,
                                                color: palette.fg,
                                              ),
                                            ),
                                          ),
                                        )
                                      : Center(
                                          child: Text(
                                            initial.toUpperCase(),
                                            style: TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w800,
                                              color: palette.fg,
                                            ),
                                          ),
                                        )),
                          ),
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: Container(
                              width: 18,
                              height: 18,
                              decoration: BoxDecoration(
                                color: badge.bg,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: context.cardColor,
                                  width: 2,
                                ),
                              ),
                              child: Icon(
                                badge.icon,
                                size: 9.5,
                                color: badge.fg,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 11),
                  // 본문 + 미리보기 + 시간
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (isTeamNews)
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: context.textSecondary,
                            ),
                          )
                        else
                          Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: name,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: context.textPrimary,
                                  ),
                                ),
                                TextSpan(
                                  text: _actionTextFor(n),
                                  style: TextStyle(
                                    fontWeight: FontWeight.w500,
                                    color: context.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13, height: 1.38),
                          ),
                        if (preview.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            preview,
                            maxLines: isTeamNews ? 2 : 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: isTeamNews ? 13 : 12,
                              fontWeight: isTeamNews
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                              height: 1.38,
                              color: isTeamNews
                                  ? context.textPrimary
                                  : context.textSecondary,
                            ),
                          ),
                        ],
                        const SizedBox(height: 3),
                        Text(
                          _formatRelative(createdAt),
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: context.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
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
    );
  }
}
