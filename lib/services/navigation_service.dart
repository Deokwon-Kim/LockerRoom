import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:lockerroom/model/market_post_model.dart';
import 'package:lockerroom/model/meetup_model.dart';
import 'package:lockerroom/model/post_model.dart';
import 'package:lockerroom/page/afterMarket/after_market_detail_page.dart';
import 'package:lockerroom/page/feed/feed_detail_page.dart';
import 'package:lockerroom/page/meetup/chat_room_page.dart';
import 'package:lockerroom/page/meetup/meetup_detail_page.dart';

// 전역 내비게이터 키: 컨텍스트 없이도 네비게이션 수행
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

// 알림 데이터 기반으로 라우팅 결정 및 이동
Future<void> navigateFromData(Map<String, dynamic> data) async {
  final String? type = (data['type'] as String?)?.toLowerCase();

  // 1. 채팅 알림 처리
  if (type == 'chat') {
    final String? meetupId = (data['meetupId'] as String?)?.trim();
    if (meetupId != null && meetupId.isNotEmpty) {
      try {
        final nav = await _waitForNavigator();
        if (nav == null) return;
        final doc = await FirebaseFirestore.instance
            .collection('meetups')
            .doc(meetupId)
            .get();

        if (doc.exists) {
          final meetup = MeetupModel.fromFirestore(doc);
          nav.push(
            MaterialPageRoute(
              settings: RouteSettings(name: 'ChatRoomPage_$meetupId'),
              builder: (context) => ChatRoomPage(
                meetupId: meetup.id,
                meetupTitle: meetup.title,
                meetup: meetup,
              ),
            ),
          );
        }
      } catch (e) {
        debugPrint('채팅방 이동 실패: $e');
      }
    }
    return;
  }

  // 2. 직관모임 알림 처리 (승인/거절/신청)
  if (['meetup_request', 'meetup_approved', 'meetup_rejected'].contains(type)) {
    final String? meetupId = data['meetupId'];
    if (meetupId != null) {
      navigateToMeetup(meetupId);
    }
    return;
  }

  // 3. 게시글 좋아요 / 댓글 / 댓글 좋아요 알림 → 해당 게시글 상세 페이지로 바로 이동
  if (['comment', 'feedlike', 'commentlike'].contains(type)) {
    final String? postId = (data['postId'] as String?)?.trim();
    if (postId != null && postId.isNotEmpty) {
      await _navigateToPostDetail(postId);
      return;
    }
  }

  // 4. 마켓 게시물 댓글 알림 → 해당 마켓 게시물 상세 페이지로 바로 이동
  if (type == 'marketcomment') {
    final String? postId = (data['postId'] as String?)?.trim();
    if (postId != null && postId.isNotEmpty) {
      await _navigateToMarketPostDetail(postId);
      return;
    }
  }

  // 5. 퀴즈 랭킹 및 로비 알림 처리
  if (type == 'quiz_ranking') {
    navigatorKey.currentState?.pushNamed('quiz_ranking');
    return;
  }
  if (type == 'quiz_lobby') {
    navigatorKey.currentState?.pushNamed('quiz_lobby');
    return;
  }

  // 2. 기타 알림 처리 (기존 로직)
  final String? explicitRoute = _extractRoute(data);
  if (explicitRoute == null) return;

  navigatorKey.currentState?.pushNamed(explicitRoute, arguments: data);
}

String? _extractRoute(Map<String, dynamic> data) {
  // 1) 서버에서 route가 오면 우선 사용
  final Object? routeObj = data['route'];
  if (routeObj is String && routeObj.isNotEmpty) {
    return routeObj;
  }

  // 2) type 기반 기본 매핑
  final String? type = (data['type'] as String?)?.toLowerCase();
  switch (type) {
    case 'follow':
      return 'notifications';
    default:
      return 'notifications';
  }
}

// 내비게이션 중복 방지 플래그
bool _isNavigating = false;

Future<NavigatorState?> _waitForNavigator() async {
  for (int i = 0; i < 20; i++) {
    final nav = navigatorKey.currentState;
    if (nav != null) return nav;
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }
  return navigatorKey.currentState;
}

Future<void> _navigateToPostDetail(String postId) async {
  if (_isNavigating) return;
  _isNavigating = true;
  try {
    final nav = await _waitForNavigator();
    if (nav == null) return;

    final postDoc = await FirebaseFirestore.instance
        .collection('posts')
        .doc(postId)
        .get();

    if (postDoc.exists) {
      final post = PostModel.fromDoc(postDoc);
      nav.push(
        MaterialPageRoute(
          settings: RouteSettings(name: 'FeedDetailPage_$postId'),
          builder: (_) => FeedDetailPage(post: post),
        ),
      );
    } else {
      nav.pushNamed('notifications');
    }
  } catch (e) {
    debugPrint('게시글 상세 이동 실패: $e');
  } finally {
    _isNavigating = false;
  }
}

Future<void> _navigateToMarketPostDetail(String postId) async {
  if (_isNavigating) return;
  _isNavigating = true;
  try {
    final nav = await _waitForNavigator();
    if (nav == null) return;

    final marketPostDoc = await FirebaseFirestore.instance
        .collection('market_posts')
        .doc(postId)
        .get();

    if (marketPostDoc.exists) {
      final marketPost = MarketPostModel.fromDoc(marketPostDoc);
      nav.push(
        MaterialPageRoute(
          settings: RouteSettings(name: 'AfterMarketDetailPage_$postId'),
          builder: (_) => AfterMarketDetailPage(
            marketPost: marketPost,
            postId: postId,
          ),
        ),
      );
    } else {
      nav.pushNamed('notifications');
    }
  } catch (e) {
    debugPrint('마켓 게시물 상세 이동 실패: $e');
  } finally {
    _isNavigating = false;
  }
}

// 직관모임 딥링크 처리
Future<void> navigateToMeetup(String meetupId) async {
  if (_isNavigating) {
    debugPrint('   ⚠️ Already navigating, skipping: $meetupId');
    return;
  }

  debugPrint('📍 navigateToMeetup called with ID: $meetupId');

  if (navigatorKey.currentState == null) {
    debugPrint('   ❌ Navigator not ready');
    return;
  }

  _isNavigating = true;

  try {
    // 로딩 다이얼로그 없이 바로 페이지 이동 (페이지 내부에서 로딩 처리)
    navigatorKey.currentState?.push(
      MaterialPageRoute(
        settings: const RouteSettings(name: 'MeetupDetailPage'),
        builder: (context) => MeetupDetailPage(meetupId: meetupId),
      ),
    );
    debugPrint('   ✅ Navigation pushed (ID-based)');
  } catch (e) {
    debugPrint('   ❌ Navigation failed: $e');
  } finally {
    _isNavigating = false;
  }
}
