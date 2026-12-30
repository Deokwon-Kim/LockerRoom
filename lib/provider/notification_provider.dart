import 'dart:async';

import 'package:app_badge_plus/app_badge_plus.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:lockerroom/model/notification_model.dart';
import 'package:toastification/toastification.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:lockerroom/services/navigation_service.dart';
import 'package:lockerroom/services/notification_service.dart';
import 'package:lockerroom/model/post_model.dart';
import 'package:lockerroom/page/feed/feed_detail_page.dart';
import 'package:lockerroom/model/meetup_model.dart';
import 'package:lockerroom/page/meetup/meetup_detail_page.dart';
import 'package:lockerroom/widgets/ilu_user_avatar.dart';
import 'package:lockerroom/widgets/liquid_glass_ui.dart';
import 'package:provider/provider.dart';

class NotificationProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;

  List<AppNotification> _notifications = [];
  List<AppNotification> get notifications => _notifications;
  bool isLoading = true;
  int get unreadCount => _notifications.where((n) => !n.isRead).length;
  final Map<String, String> _userNameCache = {};
  final Map<String, Map<String, dynamic>> _rawNotificationData = {};
  bool? _badgeSupported;

  Future<void> _syncAppBadge(int count) async {
    try {
      _badgeSupported ??= await AppBadgePlus.isSupported();
      if (_badgeSupported != true) return;
      await AppBadgePlus.updateBadge(count > 0 ? count : 0);
    } catch (e) {
      debugPrint('앱 아이콘 뱃지 동기화 오류: $e');
    }
  }

  void listen(String userId) {
    _sub?.cancel();
    isLoading = true;
    _notifications = [];
    notifyListeners();

    try {
      _sub = _firestore
          .collection('notifications')
          .where('toUserId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .snapshots()
          .listen(
            (snap) {
              final next = snap.docs
                  .map((d) {
                    try {
                      _rawNotificationData[d.id] = d.data();
                      return AppNotification.fromDoc(d);
                    } catch (e) {
                      return null;
                    }
                  })
                  .whereType<AppNotification>()
                  .toList();

              // 새로 추가된 알림만 탐지
              if (_notifications.isNotEmpty &&
                  next.length > _notifications.length) {
                final newItems = next
                    .where((n) => _notifications.every((o) => o.id != n.id))
                    .toList();
                for (final n in newItems) {
                  _showNotificationToast(n);
                }
              }

              _notifications = next;
              isLoading = false;
              _syncAppBadge(unreadCount);
              notifyListeners();
            },
            onError: (e) {
              isLoading = false;
              _notifications = [];
              notifyListeners();
            },
          );
    } catch (e) {
      // 인덱스가 없는 경우를 대비해 orderBy 없이 시도
      try {
        _sub = _firestore
            .collection('notifications')
            .where('toUserId', isEqualTo: userId)
            .snapshots()
            .listen(
              (snap) {
                final next = snap.docs
                    .map((d) {
                      try {
                        return AppNotification.fromDoc(d);
                      } catch (e) {
                        return null;
                      }
                    })
                    .whereType<AppNotification>()
                    .toList();

                // 메모리에서 정렬
                next.sort((a, b) {
                  final aTime = a.createdAt ?? DateTime(0);
                  final bTime = b.createdAt ?? DateTime(0);
                  return bTime.compareTo(aTime);
                });

                if (_notifications.isNotEmpty &&
                    next.length > _notifications.length) {
                  final newItems = next
                      .where((n) => _notifications.every((o) => o.id != n.id))
                      .toList();
                  for (final n in newItems) {
                    _showNotificationToast(n);
                  }
                }

                _notifications = next;
                isLoading = false;
                _syncAppBadge(unreadCount);
                notifyListeners();
              },
              onError: (e) {
                isLoading = false;
                _notifications = [];
                notifyListeners();
              },
            );
      } catch (e2) {
        isLoading = false;
        _notifications = [];
        notifyListeners();
      }
    }
  }

  void cancel() {
    _sub?.cancel();
    _sub = null;
    _syncAppBadge(0);
  }

  Future<void> markAsRead(String userId, String notificationId) async {
    await _firestore.collection('notifications').doc(notificationId).update({
      'isRead': true,
    });
    _syncAppBadge(unreadCount);
  }

  Future<void> markAllAsRead(String userId) async {
    try {
      // 로컬 리스트가 아니라 Firestore에서 직접 조회
      final snapshot = await _firestore
          .collection('notifications')
          .where('toUserId', isEqualTo: userId)
          .where('isRead', isEqualTo: false) // 읽지 않은 것만
          .get();

      if (snapshot.docs.isEmpty) return;

      final batch = _firestore.batch();
      for (final doc in snapshot.docs) {
        batch.update(doc.reference, {'isRead': true});
      }

      await batch.commit();

      // 로컬 리스트도 업데이트 (Stream이 업데이트하기 전에)
      _notifications = _notifications.map((n) {
        if (!n.isRead) {
          return AppNotification(
            id: n.id,
            type: n.type,
            fromUserId: n.fromUserId,
            userNickName: n.userNickName,
            createdAt: n.createdAt,
            isRead: true,
            postId: n.postId,
            commentId: n.commentId,
            preview: n.preview,
          );
        }
        return n;
      }).toList();

      _syncAppBadge(0);
      notifyListeners();
    } catch (e) {
      debugPrint('모든 알림 읽음 처리 오류: $e');
    }
  }

  Future<void> deleteNotification(String notificationId) async {
    try {
      await _firestore.collection('notifications').doc(notificationId).delete();
    } catch (e) {
      rethrow;
    }
  }

  Future<String> fetchUserName(String userId) async {
    if (userId.isEmpty) return '알 수 없음';
    if (_userNameCache.containsKey(userId)) {
      return _userNameCache[userId]!;
    }
    try {
      final doc = await _firestore.collection('users').doc(userId).get();
      final data = doc.data();
      final userNickName = (data?['userNickName'] as String?)?.trim();
      final result = (userNickName == null || userNickName.isEmpty)
          ? '알 수 없음'
          : userNickName;
      _userNameCache[userId] = result;
      return result;
    } catch (_) {
      return '알 수 없음';
    }
  }

  void _showNotificationToast(AppNotification notification) async {
    // 사용자 이름 가져오기 (캐시에서 먼저 확인)
    String userNickName = notification.userNickName;
    if (userNickName.isEmpty) {
      userNickName = await fetchUserName(notification.fromUserId);
    }

    String title = '';
    String description = '';
    ToastificationType type = ToastificationType.info;
    IconData icon = Icons.notifications;

    switch (notification.type) {
      case 'follow':
        title = '새 팔로워';
        description = userNickName != '알 수 없음'
            ? '$userNickName님이 팔로우하기 시작했어요.'
            : '누군가 팔로우하기 시작했어요.';
        type = ToastificationType.success;
        icon = Icons.person_add_alt_1_rounded;
        break;
      case 'feedLike':
        title = '좋아요';
        description = userNickName != '알 수 없음'
            ? '$userNickName님이 게시글을 좋아해요.'
            : '게시글에 좋아요가 추가됐어요.';
        type = ToastificationType.info;
        icon = Icons.favorite_rounded;
        break;
      case 'commentLike':
        title = '댓글 좋아요';
        description = userNickName != '알 수 없음'
            ? '$userNickName님이 댓글을 좋아해요.'
            : '댓글에 좋아요가 추가됐어요.';
        type = ToastificationType.info;
        icon = Icons.favorite_rounded;
        break;
      case 'comment':
        title = '새 댓글';
        description = userNickName != '알 수 없음'
            ? '$userNickName님이 댓글을 남겼어요.'
            : '게시글에 새 댓글이 달렸어요.';
        type = ToastificationType.info;
        icon = Icons.chat_bubble_rounded;
        break;
      case 'marketComment':
        title = '마켓 댓글';
        description = userNickName != '알 수 없음'
            ? '$userNickName님이 마켓 글에 댓글을 남겼어요.'
            : '마켓 글에 새 댓글이 달렸어요.';
        type = ToastificationType.info;
        icon = Icons.chat_bubble_rounded;
        break;
      case 'seatViewComment':
        title = '좌석 시야 댓글';
        description = userNickName != '알 수 없음'
            ? '$userNickName님이 좌석 시야에 댓글을 남겼어요.'
            : '좌석 시야에 새 댓글이 달렸어요.';
        type = ToastificationType.info;
        icon = Icons.chat_bubble_rounded;
        break;
      case 'attendanceComment':
        title = '직관기록 댓글';
        description = userNickName != '알 수 없음'
            ? '$userNickName님이 직관기록에 댓글을 남겼어요.'
            : '직관기록에 새 댓글이 달렸어요.';
        type = ToastificationType.info;
        icon = Icons.chat_bubble_rounded;
        break;
      case 'meetup_request':
        title = '모임 참여 신청';
        description = userNickName != '알 수 없음'
            ? '$userNickName님이 모임 참여를 신청했어요.'
            : '모임에 새로운 참여 신청이 도착했어요.';
        type = ToastificationType.info;
        icon = Icons.groups_rounded;
        break;
      case 'meetup_approved':
        title = '모임 참여 승인';
        description = '신청한 모임 참여가 승인됐어요!';
        type = ToastificationType.success;
        icon = Icons.groups_rounded;
        break;
      case 'meetup_rejected':
        title = '모임 참여 거절';
        description = '신청한 모임 참여가 거절됐어요.';
        type = ToastificationType.error;
        icon = Icons.groups_rounded;
        break;
      case 'meetup_joined':
        title = '새로운 참여자';
        description = userNickName != '알 수 없음'
            ? '$userNickName님이 모임에 참여했어요.'
            : '모임에 새로운 참여자가 들어왔어요.';
        type = ToastificationType.success;
        icon = Icons.groups_rounded;
        break;
      case 'team_news':
        final raw = _rawNotificationData[notification.id];
        final teamSymple = (raw?['teamSymple'] as String?)?.trim();
        title = (teamSymple != null && teamSymple.isNotEmpty)
            ? '[$teamSymple] 주요뉴스 속보'
            : '구단 주요뉴스 속보';
        description =
            (raw?['articleTitle'] as String?) ??
            notification.preview ??
            '새로운 FA·트레이드·방출 소식이 도착했습니다';
        type = ToastificationType.info;
        icon = Icons.newspaper_rounded;
        break;
      default:
        title = '새 알림';
        description = '새로운 알림이 도착했습니다';
        type = ToastificationType.info;
        icon = Icons.notifications;
    }

    _showToastMessage(
      title: title,
      description: description,
      type: type,
      icon: icon,
      notification: notification,
    );
  }

  ({Color bg, Color fg, IconData icon}) _badgeSpec(String notifType) {
    if (notifType == 'feedLike' || notifType == 'commentLike') {
      return (
        bg: const Color(0xFFFFE4E6),
        fg: const Color(0xFFE11D48),
        icon: Icons.favorite_rounded,
      );
    }
    if (notifType == 'comment' ||
        notifType == 'marketComment' ||
        notifType == 'seatViewComment' ||
        notifType == 'attendanceComment') {
      return (
        bg: const Color(0xFFE0F2FE),
        fg: const Color(0xFF0284C7),
        icon: Icons.chat_bubble_rounded,
      );
    }
    if (notifType == 'follow') {
      return (
        bg: const Color(0xFFEDE9FE),
        fg: const Color(0xFF7C3AED),
        icon: Icons.person_add_alt_1_rounded,
      );
    }
    if (notifType == 'chat' || notifType.startsWith('meetup_')) {
      return (
        bg: const Color(0xFFDCFCE7),
        fg: const Color(0xFF15803D),
        icon: notifType == 'chat'
            ? Icons.chat_rounded
            : Icons.groups_rounded,
      );
    }
    return (
      bg: const Color(0xFFFEF3C7),
      fg: const Color(0xFFB45309),
      icon: Icons.campaign_rounded,
    );
  }

  Future<({String imageUrl, Color? teamColor})> _fetchSenderVisual(
    BuildContext context,
    String uid,
  ) async {
    if (uid.isEmpty || uid == 'system') return (imageUrl: '', teamColor: null);
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      final data = doc.data() ?? {};
      final imageUrl = (data['profileImage'] as String?) ?? '';
      final teamName = (data['team'] as String?)?.trim() ?? '';
      Color? teamColor;
      if (teamName.isNotEmpty && context.mounted) {
        teamColor = context.read<TeamProvider>().findTeamByName(teamName)?.color;
      }
      return (imageUrl: imageUrl, teamColor: teamColor);
    } catch (_) {
      return (imageUrl: '', teamColor: null);
    }
  }

  Future<void> _showToastMessage({
    required String title,
    required String description,
    required ToastificationType type,
    required IconData icon,
    required AppNotification notification,
  }) async {
    final context = navigatorKey.currentContext;
    if (context == null || !context.mounted) return;

    final badge = _badgeSpec(notification.type);
    final isTeamNews = notification.type == 'team_news';
    final isPersonAlert =
        !isTeamNews &&
        notification.fromUserId.isNotEmpty &&
        notification.fromUserId != 'system' &&
        const {
          'feedLike',
          'commentLike',
          'comment',
          'marketComment',
          'seatViewComment',
          'attendanceComment',
          'follow',
          'chat',
          'meetup_request',
          'meetup_joined',
        }.contains(notification.type);

    String senderImg = '';
    Color? senderTeamColor;
    if (isPersonAlert) {
      final visual = await _fetchSenderVisual(context, notification.fromUserId);
      senderImg = visual.imageUrl;
      senderTeamColor = visual.teamColor;
    }

    if (!context.mounted) return;
    final senderName = _userNameCache[notification.fromUserId] ??
        (notification.userNickName.isNotEmpty
            ? notification.userNickName
            : '알 수 없음');
    final teamLogo = isTeamNews
        ? context
              .read<TeamProvider>()
              .findTeamByName(
                (_rawNotificationData[notification.id]?['teamSymple']
                        as String?) ??
                    '',
              )
              ?.logoPath
        : null;

    // 화면 가림 방지: 이전 배너 즉시 제거 후 최신 1개만 노출
    toastification.dismissAll(delayForAnimation: false);

    toastification.showCustom(
      context: context,
      alignment: Alignment.topCenter,
      autoCloseDuration: const Duration(milliseconds: 3200),
      builder: (toastCtx, holder) {
        return SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 6, 14, 0),
            child: Material(
              color: Colors.transparent,
              child: GestureDetector(
                onTap: () {
                  toastification.dismiss(holder);
                  _onNotificationTap(context, notification);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFE5E9F2)),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF0F172A).withValues(alpha: 0.14),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      if (isPersonAlert)
                        SizedBox(
                          width: 40,
                          height: 40,
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              ClipOval(
                                child: SizedBox(
                                  width: 38,
                                  height: 38,
                                  child: senderImg.isNotEmpty
                                      ? CachedNetworkImage(
                                          imageUrl: senderImg,
                                          fit: BoxFit.cover,
                                          errorWidget: (_, _, _) =>
                                              IluInitialAvatar(
                                                name: senderName,
                                                size: 38,
                                                teamColor: senderTeamColor,
                                              ),
                                        )
                                      : IluInitialAvatar(
                                          name: senderName,
                                          size: 38,
                                          teamColor: senderTeamColor,
                                        ),
                                ),
                              ),
                              Positioned(
                                right: 0,
                                bottom: 0,
                                child: Container(
                                  width: 16,
                                  height: 16,
                                  decoration: BoxDecoration(
                                    color: badge.bg,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 2,
                                    ),
                                  ),
                                  child: Icon(
                                    badge.icon,
                                    size: 8.5,
                                    color: badge.fg,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: isTeamNews ? Colors.white : badge.bg,
                            borderRadius: BorderRadius.circular(12),
                            border: isTeamNews
                                ? Border.all(color: const Color(0xFFE5E9F2))
                                : null,
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: (isTeamNews && teamLogo != null)
                              ? Image.asset(teamLogo, fit: BoxFit.contain)
                              : Icon(badge.icon, size: 18, color: badge.fg),
                        ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF0F172A),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Text(
                                  '방금',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF94A3B8),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              description,
                              maxLines: isTeamNews ? 2 : 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                height: 1.38,
                                color: Color(0xFF475569),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      GestureDetector(
                        onTap: () => toastification.dismiss(holder),
                        child: Container(
                          width: 24,
                          height: 24,
                          decoration: const BoxDecoration(
                            color: Color(0xFFF1F5F9),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.close_rounded,
                            size: 13,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// 직관모임 채팅 FCM 포그라운드 수신 시 슬림 단일 플로팅 배너 표시
  static Future<void> showChatInAppBanner({
    required String meetupId,
    required String title,
    required String body,
    String senderId = '',
  }) async {
    final context = navigatorKey.currentContext;
    if (context == null || !context.mounted) {
      debugPrint(
        '[CHAT_BANNER] Skipped: navigatorKey.currentContext is null or unmounted (meetupId=$meetupId)',
      );
      return;
    }

    String senderImg = '';
    Color? senderTeamColor;
    final trimmedSenderId = senderId.trim();
    if (trimmedSenderId.isNotEmpty) {
      try {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(trimmedSenderId)
            .get();
        final data = doc.data() ?? {};
        senderImg = (data['profileImage'] as String?) ?? '';
        final teamName = (data['team'] as String?)?.trim() ?? '';
        if (teamName.isNotEmpty && context.mounted) {
          senderTeamColor = context
              .read<TeamProvider>()
              .findTeamByName(teamName)
              ?.color;
        }
      } catch (e) {
        debugPrint('[CHAT_BANNER] sender fetch error: $e');
      }
    }

    if (!context.mounted) return;
    // functions/index.js는 body를 "${authorName}\n${rawText}" 형태로 내려줌
    String fallbackSenderName = title;
    String displayBody = body.trim();
    final newlineIdx = displayBody.indexOf('\n');
    if (newlineIdx > 0) {
      fallbackSenderName = displayBody.substring(0, newlineIdx).trim();
      final msgText = displayBody.substring(newlineIdx + 1).trim();
      displayBody = msgText.isNotEmpty
          ? '$fallbackSenderName · $msgText'
          : fallbackSenderName;
    } else {
      final colonIdx = displayBody.indexOf(':');
      if (colonIdx > 0) {
        fallbackSenderName = displayBody.substring(0, colonIdx).trim();
      }
    }
    debugPrint(
      '[CHAT_BANNER] Showing banner meetupId=$meetupId title="$title" sender="$fallbackSenderName"',
    );

    toastification.dismissAll(delayForAnimation: false);
    toastification.showCustom(
      context: context,
      alignment: Alignment.topCenter,
      autoCloseDuration: const Duration(milliseconds: 3200),
      builder: (toastCtx, holder) {
        return SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 6, 14, 0),
            child: Material(
              color: Colors.transparent,
              child: GestureDetector(
                onTap: () {
                  toastification.dismiss(holder);
                  navigateFromData({'type': 'chat', 'meetupId': meetupId});
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFE5E9F2)),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF0F172A).withValues(alpha: 0.14),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 40,
                        height: 40,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            ClipOval(
                              child: SizedBox(
                                width: 38,
                                height: 38,
                                child: senderImg.isNotEmpty
                                    ? CachedNetworkImage(
                                        imageUrl: senderImg,
                                        fit: BoxFit.cover,
                                        errorWidget: (_, _, _) =>
                                            IluInitialAvatar(
                                              name: fallbackSenderName,
                                              size: 38,
                                              teamColor: senderTeamColor,
                                            ),
                                      )
                                    : IluInitialAvatar(
                                        name: fallbackSenderName,
                                        size: 38,
                                        teamColor: senderTeamColor,
                                      ),
                              ),
                            ),
                            Positioned(
                              right: 0,
                              bottom: 0,
                              child: Container(
                                width: 16,
                                height: 16,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFDCFCE7),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 2,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.chat_rounded,
                                  size: 8.5,
                                  color: Color(0xFF15803D),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF0F172A),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Text(
                                  '방금',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF94A3B8),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              displayBody,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                height: 1.38,
                                color: Color(0xFF475569),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      GestureDetector(
                        onTap: () => toastification.dismiss(holder),
                        child: Container(
                          width: 24,
                          height: 24,
                          decoration: const BoxDecoration(
                            color: Color(0xFFF1F5F9),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.close_rounded,
                            size: 13,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _onNotificationTap(
    BuildContext context,
    AppNotification n,
  ) async {
    final isFeedLike = n.type == 'feedLike';
    final isComment = n.type == 'comment';
    final commentLike = n.type == 'commentLike';

    if (n.postId != null && n.postId!.isNotEmpty) {
      if (isFeedLike || isComment) {
        try {
          final postDoc = await _firestore
              .collection('posts')
              .doc(n.postId)
              .get();

          if (postDoc.exists) {
            final post = PostModel.fromDoc(postDoc);
            if (!context.mounted) return;
            Navigator.push(
              context,
              MaterialPageRoute(
                settings: const RouteSettings(name: '피드_상세'),
                builder: (context) => FeedDetailPage(post: post),
              ),
            );
          } else {
            if (!context.mounted) return;
            LiquidGlassToast.show(context, '게시물을 찾을 수 없습니다', type: LiquidGlassToastType.error, duration: Duration(seconds: 2));
          }
        } catch (e) {
          if (!context.mounted) return;
          LiquidGlassToast.show(context, '오류가 발생했습니다', type: LiquidGlassToastType.error, duration: Duration(seconds: 2));
        }
      }
    } else if (commentLike && n.commentId != null && n.commentId!.isNotEmpty) {
      // 댓글 좋아요 -> 댓글 -> 게시물
      try {
        final commentDoc = await _firestore
            .collection('comments')
            .doc(n.commentId)
            .get();

        if (commentDoc.exists) {
          final commentPostId = commentDoc.data()?['postId'] as String?;
          if (commentPostId != null && commentPostId.isNotEmpty) {
            final postDoc = await _firestore
                .collection('posts')
                .doc(commentPostId)
                .get();

            if (postDoc.exists) {
              final post = PostModel.fromDoc(postDoc);
              if (!context.mounted) return;
              Navigator.push(
                context,
                MaterialPageRoute(
                  settings: const RouteSettings(name: '피드_상세'),
                  builder: (context) => FeedDetailPage(post: post),
                ),
              );
            }
          }
        } else {
          if (!context.mounted) return;
          LiquidGlassToast.show(context, '댓글을 찾을 수 없습니다', type: LiquidGlassToastType.error, duration: Duration(seconds: 2));
        }
      } catch (e) {
        if (!context.mounted) return;
        LiquidGlassToast.show(context, '오류가 발생했습니다', type: LiquidGlassToastType.error, duration: Duration(seconds: 2));
      }
    } else if (n.type == 'team_news') {
      final raw = _rawNotificationData[n.id];
      if (raw != null) {
        await NotificationService().handleTeamNewsData(raw);
      }
    } else if (n.type == 'meetup_request' ||
        n.type == 'meetup_approved' ||
        n.type == 'meetup_rejected' ||
        n.type == 'meetup_joined') {
      // 모임 관련 알림 처리
      final meetupId = n.meetupId;
      if (meetupId != null && meetupId.isNotEmpty) {
        try {
          final meetupDoc = await _firestore
              .collection('meetups')
              .doc(meetupId)
              .get();
          if (meetupDoc.exists) {
            final meetup = MeetupModel.fromFirestore(meetupDoc);
            if (!context.mounted) return;
            Navigator.push(
              context,
              MaterialPageRoute(
                settings: const RouteSettings(name: 'MeetupDetailPage'),
                builder: (context) => MeetupDetailPage(meetup: meetup),
              ),
            );
          }
        } catch (e) {
          debugPrint('모임 이동 오류: $e');
        }
      }
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
