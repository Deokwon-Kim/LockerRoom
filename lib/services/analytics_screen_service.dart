import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/widgets.dart';

/// 앱 전체 화면(Screen View) 애널리틱스 이름을 일관되게 관리하는 헬퍼.
/// - '/' 기본 루트명은 무시(null 반환)하여 Firebase Analytics에 '/'가 잡히지 않도록 방지.
/// - 영문 라우트명 및 동적 ID가 붙은 라우트명을 고정된 한글 화면명으로 정규화.
class AppScreenAnalytics {
  AppScreenAnalytics._();

  static const Map<String, String> _routeNameMap = {
    // Named routes (영어 → 한글)
    'signup': '회원가입',
    'login': '로그인',
    'settings': '환경설정',
    'nickname_change': '닉네임변경',
    'name_change': '이름변경',
    'find_password': '비밀번호찾기',
    'notifications': '알림센터',
    'customer_center': '고객센터',
    'notice': '공지사항',
    'terms': '이용약관',
    'privacy': '개인정보방침',
    'change_password': '비밀번호변경',
    'block_list': '차단목록',
    'liked_posts': '좋아요글',
    'quiz_ranking': '퀴즈_랭킹',
    'quiz_lobby': '퀴즈_로비',
    'admin': '어드민',

    // 기존 영문 RouteSettings 이름 정규화
    'MeetupDetailPage': '모임_상세',
    'UserDetailPage': '유저_프로필',
    'TeamSelectPage': '팀선택',
    'BottomTabBar': '홈_메인',
  };

  /// FirebaseAnalyticsObserver의 nameExtractor에서 호출
  static String? normalizeRouteName(RouteSettings settings) {
    final raw = settings.name?.trim();
    if (raw == null || raw.isEmpty || raw == '/') {
      return null;
    }

    // 동적 ID가 포함된 기존 라우트명 정규화 (카디널리티 폭발 방지)
    if (raw.startsWith('ChatRoomPage_')) return '채팅방';
    if (raw.startsWith('FeedDetailPage_')) return '피드_상세';
    if (raw.startsWith('AfterMarketDetailPage_')) return '중고거래_상세';

    return _routeNameMap[raw] ?? raw;
  }

  /// 탭 전환이나 AuthWrapper처럼 Route push 없이 화면이 바뀌는 경우 직접 기록
  static void logScreen(String screenName, {String? screenClass}) {
    FirebaseAnalytics.instance.logScreenView(
      screenName: screenName,
      screenClass: screenClass ?? screenName,
    );
  }
}
