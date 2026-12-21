import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:kakao_flutter_sdk_user/kakao_flutter_sdk_user.dart' hide User;
import 'package:lockerroom/bottom_tab_bar/bottom_tab_bar.dart';
import 'package:lockerroom/bottom_tab_bar/quiz_tab_bar.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/firebase_options.dart';

import 'package:lockerroom/page/legal/privacy_policy_page.dart';
import 'package:lockerroom/page/legal/terms_of_service_page.dart';
import 'package:lockerroom/page/login/signup_page.dart';
import 'package:lockerroom/page/login/social_login_page.dart';
import 'package:lockerroom/page/onboarding/onboarding_page.dart';
import 'package:lockerroom/page/login/social_profile_setting_page.dart';
import 'package:lockerroom/page/my_post/likedPosts_page.dart';
import 'package:lockerroom/page/notice/notice_list_page.dart';
import 'package:lockerroom/services/rewarded_ad_service.dart';

import 'package:lockerroom/page/setting/change_password_page.dart';
import 'package:lockerroom/page/setting/custormer_center_page.dart';
import 'package:lockerroom/page/setting/find_password_page.dart';
import 'package:lockerroom/page/setting/name_change_page.dart';
import 'package:lockerroom/page/setting/nickname_change_page.dart';
import 'package:lockerroom/page/setting/setting_page.dart';
import 'package:lockerroom/page/setting/block_list_page.dart';
import 'package:lockerroom/page/alert/notifications_page.dart';
import 'package:lockerroom/page/quiz/quiz_ranking_page.dart';
import 'package:lockerroom/page/team_select_page.dart';
import 'package:lockerroom/page/login/terms_gate_page.dart';
import 'package:lockerroom/page/admin/admin_game_page.dart';
import 'package:lockerroom/provider/badge_provider.dart';
import 'package:lockerroom/provider/chat_provider.dart';
import 'package:lockerroom/provider/comment_provider.dart';
import 'package:lockerroom/provider/feed_edit_provider.dart';
import 'package:lockerroom/provider/feed_provider.dart';
import 'package:lockerroom/provider/follow_provider.dart';
import 'package:lockerroom/provider/food_store_provider.dart';
import 'package:lockerroom/provider/four_cut_archive_provider.dart';
import 'package:lockerroom/provider/seat_view_provider.dart';
import 'package:lockerroom/provider/team_news_provider.dart';
import 'package:lockerroom/provider/intution_record_list_provider.dart';
import 'package:lockerroom/provider/intution_record_provider.dart';
import 'package:lockerroom/provider/marketFeedEdit_provider.dart';
import 'package:lockerroom/provider/market_feed_provider.dart';
import 'package:lockerroom/provider/market_upload_provider.dart';
import 'package:lockerroom/provider/meetup_provider.dart';
import 'package:lockerroom/provider/profile_provider.dart';
import 'package:lockerroom/provider/quiz_provider.dart';
import 'package:lockerroom/provider/quiz_ranking_provider.dart';
import 'package:lockerroom/provider/schdule_Provider.dart';
import 'package:lockerroom/provider/social_login_provider.dart';
import 'package:lockerroom/provider/tab_provider.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:lockerroom/provider/theme_provider.dart';
import 'package:lockerroom/provider/ticket_book_provider.dart';
import 'package:lockerroom/provider/upload_provider.dart';
import 'package:lockerroom/provider/user_provider.dart';
import 'package:lockerroom/provider/video_provider.dart';
import 'package:lockerroom/provider/weather_provider.dart';
import 'package:lockerroom/repository/user_repository.dart';
import 'package:lockerroom/provider/notification_provider.dart';
import 'package:lockerroom/provider/block_provider.dart';
import 'package:lockerroom/services/watch_score_service.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:toastification/toastification.dart';
import 'package:lockerroom/services/notification_service.dart';
import 'package:lockerroom/services/navigation_service.dart';
import 'package:lockerroom/services/deep_link_service.dart';
import 'package:lockerroom/services/geofence_service.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
// Duplicate import removed
import 'package:flutter/services.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
}

Future<void> main() async {
  try {
    WidgetsFlutterBinding.ensureInitialized();
    await initializeDateFormatting('ko_KR', null);
    RewardedAdService.instance.initialize();

    // 앱 전체 화면 방향을 세로로 고정 (이미지/비디오 뷰어 제외)
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);

    // env 파일 로드 (카카오 SDK 초기화 전에 필요)
    try {
      await dotenv.load(fileName: 'lib/api_key/youtube_key.env');
    } catch (e) {
      debugPrint('dotenv load error: $e');
    }

    //kakao 로그인 초기화
    final kakaoNativeKey = dotenv.env['KAKAO_NATIVE_APP_KEY'];
    KakaoSdk.init(
      nativeAppKey: kakaoNativeKey,
      javaScriptAppKey: dotenv.env['KAKAO_JAVASCRIPT_APP_KEY'],
    );
    final kakaoOrigin = await KakaoSdk.origin;
    debugPrint(
      '[KAKAO_INIT] envKey=$kakaoNativeKey, sdkAppKey=${KakaoSdk.appKey}, origin=$kakaoOrigin',
    );

    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    WatchScoreService().startWithLiveGame();

    // 플랫폼별 알림 권한 요청
    if (kIsWeb) {
      // 웹 특화 초기화 (필요시)
    } else {
      // 로컬 알림 초기화
      await NotificationService().initNotification();

      FirebaseMessaging.onBackgroundMessage(
        _firebaseMessagingBackgroundHandler,
      );

      // 플랫폼별 알림 및 위치 권한 요청
      if (Platform.isAndroid) {
        await Permission.notification.request();
        // 위치 권한 요청 추가 (백그라운드 감지를 위해 Always 권한 필요)
        var status = await Permission.location.request();
        if (status.isGranted) {
          await Permission.locationAlways.request();
          // 지오펜싱 시작
          await StadiumGeofenceManager().initGeofencing();
        }
      } else if (Platform.isIOS) {
        await FirebaseMessaging.instance.requestPermission(
          alert: true,
          badge: true,
          sound: true,
        );
        // iOS 위치 권한 요청 (순서 중요: WhenInUse -> Always)
        try {
          if (await Permission.location.request().isGranted) {
            // 약간의 지연 후 '항상 허용' 요청 (보안 정책 대응)
            await Future.delayed(const Duration(milliseconds: 500));
            await Permission.locationAlways.request();

            // 권한 승인 후 지오펜싱 시작
            await StadiumGeofenceManager().initGeofencing();
          }
        } catch (e) {
          debugPrint('iOS Location Permission Error: $e');
        }

        await FirebaseMessaging.instance
            .setForegroundNotificationPresentationOptions(
              alert: true,
              badge: true,
              sound: true,
            );
      }

      final initialMessage = await FirebaseMessaging.instance
          .getInitialMessage();
      if (initialMessage != null) {
        navigateFromData(initialMessage.data);
      }

      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        navigateFromData(message.data);
      });
    }

    final repo = UserRepository();
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;

    runApp(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (context) => TeamProvider()),
          ChangeNotifierProvider(create: (context) => UserProvider()),
          ChangeNotifierProvider(create: (context) => UploadProvider()),
          ChangeNotifierProvider(create: (context) => FeedProvider()),
          ChangeNotifierProvider(create: (context) => ProfileProvider()),
          ChangeNotifierProvider(create: (context) => VideoProvider()),
          ChangeNotifierProvider(create: (context) => CommentProvider()),
          ChangeNotifierProvider(create: (context) => MarketUploadProvider()),
          ChangeNotifierProvider(create: (context) => MarketFeedProvider()),
          ChangeNotifierProvider(create: (context) => IntutionRecordProvider()),
          ChangeNotifierProvider(
            create: (context) => IntutionRecordListProvider(),
          ),
          ChangeNotifierProvider(create: (context) => TicketBookProvider()),
          ChangeNotifierProvider(create: (context) => FourCutArchiveProvider()),
          ChangeNotifierProvider(create: (context) => NotificationProvider()),
          ChangeNotifierProvider(create: (context) => BlockProvider(repo)),
          ChangeNotifierProvider(
            create: (context) => FollowProvider(repo, currentUserId ?? ''),
          ),
          ChangeNotifierProvider(create: (context) => FoodStoreProvider()),
          ChangeNotifierProvider(create: (context) => FeedEditProvider()),
          ChangeNotifierProvider(create: (context) => MarketfeededitProvider()),
          ChangeNotifierProvider(create: (context) => SocialLoginProvider()),
          ChangeNotifierProvider(create: (context) => QuizProvider()),
          ChangeNotifierProvider(create: (context) => QuizRankingProvider()),
          ChangeNotifierProvider(create: (context) => BadgeProvider()),
          ChangeNotifierProvider(create: (context) => MeetupProvider()),
          ChangeNotifierProvider(
            lazy: false,
            create: (_) => ScheduleProvider()..load(),
          ),
          ChangeNotifierProvider(create: (context) => TabProvider()),
          ChangeNotifierProvider(create: (context) => ChatProvider()),
          ChangeNotifierProvider(create: (context) => WeatherProvider()),
          ChangeNotifierProvider(create: (context) => TeamNewsProvider()),
          ChangeNotifierProvider(create: (context) => SeatViewProvider()),
          ChangeNotifierProvider(create: (_) => ThemeProvider()..load()),
        ],
        child: const MyApp(),
      ),
    );
  } catch (e, stack) {
    debugPrint('CRITICAL STARTUP ERROR: $e');
    debugPrint(stack.toString());
    // 최소한의 앱 실행이라도 시도
    runApp(
      MaterialApp(
        home: Scaffold(body: Center(child: Text('앱 시작 중 오류가 발생했습니다: $e'))),
      ),
    );
  }
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  void initState() {
    super.initState();
    // Navigator가 준비된 후 딥링크 초기화
    WidgetsBinding.instance.addPostFrameCallback((_) {
      DeepLinkService().initDeepLinks();
    });
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = context.watch<ThemeProvider>().themeMode;
    return ToastificationWrapper(
      child: MaterialApp(
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: themeMode,
        navigatorKey: navigatorKey,
        debugShowCheckedModeBanner: false,
        title: 'Flutter Demo',
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        navigatorObservers: [
          FirebaseAnalyticsObserver(
            analytics: FirebaseAnalytics.instance,
            nameExtractor: (RouteSettings settings) {
              final String? name = settings.name;
              if (name == null) return null;

              // 영어 라우트명을 한글로 매핑하여 Analytics에 보고
              const routeNames = {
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
                'quiz_ranking': '퀴즈랭킹',
                'quiz_lobby': '퀴즈로비',
                'admin': '어드민',
              };
              return routeNames[name] ?? name;
            },
          ),
        ],
        supportedLocales: const [Locale('ko', 'KR'), Locale('en', 'US')],
        home: const AuthWrapper(),
        routes: {
          // 한국어 라우트 (기존 코드 호환성 및 한글 호출용)
          '회원가입': (context) => const SignupPage(),
          '로그인': (context) => const SocialLoginPage(),
          '환경설정': (context) => const SettingPage(),
          '닉네임변경': (context) => const NicknameChangePage(),
          '이름변경': (context) => const NameChangePage(),
          '비밀번호찾기': (context) => const FindPasswordPage(),
          '알림센터': (context) => const NotificationsPage(),
          '고객센터': (context) => const CustormerCenterPage(),
          '공지사항': (context) => const NoticeListPage(),
          '이용약관': (context) => const TermsOfServicePage(),
          '개인정보방침': (context) => const PrivacyPolicyPage(),
          '비밀번호변경': (context) => const ChangePasswordPage(),
          '차단목록': (context) => const BlockListPage(),
          '좋아요글': (context) => const LikedPostsPage(),
          '퀴즈랭킹': (context) => const QuizRankingPage(),
          '퀴즈로비': (context) => const QuizTabBar(),
          '어드민': (context) => const AdminGamePage(),

          // 영어 라우트 (FCM 푸시 및 시스템 내부용 - NFC/NFD 자모음 분리 차단)
          'signup': (context) => const SignupPage(),
          'login': (context) => const SocialLoginPage(),
          'settings': (context) => const SettingPage(),
          'nickname_change': (context) => const NicknameChangePage(),
          'name_change': (context) => const NameChangePage(),
          'find_password': (context) => const FindPasswordPage(),
          'notifications': (context) => const NotificationsPage(),
          'customer_center': (context) => const CustormerCenterPage(),
          'notice': (context) => const NoticeListPage(),
          'terms': (context) => const TermsOfServicePage(),
          'privacy': (context) => const PrivacyPolicyPage(),
          'change_password': (context) => const ChangePasswordPage(),
          'block_list': (context) => const BlockListPage(),
          'liked_posts': (context) => const LikedPostsPage(),
          'quiz_ranking': (context) => const QuizRankingPage(),
          'quiz_lobby': (context) => const QuizTabBar(),
          'admin': (context) => const AdminGamePage(),
        },
      ),
    );
  }
}

class AuthWrapper extends StatelessWidget {
  final int initialIndex;
  const AuthWrapper({super.key, this.initialIndex = 0});

  Future<void> _checkandGrantRetroactiveBadges(
    String uid,
    BadgeProvider badgeProvider,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final hasGranted =
        prefs.getBool('retroactive_badges_granted_$uid') ?? false;

    if (!hasGranted) {
      print('소급 뱃지 지급 시작...');
      await badgeProvider.grantRetroactiveBadges();
      await prefs.setBool('retroactive_badges_granted_$uid', true);
      print('소급 뱃지 지급 완료 및 플래그 저장');
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedColor =
        context.read<TeamProvider>().selectedTeam?.color ?? BUTTON;
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (BuildContext context, AsyncSnapshot<User?> snapshot) {
        if (snapshot.hasData) {
          // print('AuthWrapper - Current User: ${snapshot.data?.uid}');
          //사용자 정보를 UserProvider에 로드
          WidgetsBinding.instance.addPostFrameCallback((_) {
            Provider.of<UserProvider>(context, listen: false).loadNickname();
            // 로그인 후 알림 구독 시작
            final uid = FirebaseAuth.instance.currentUser?.uid;
            if (uid != null) {
              Provider.of<NotificationProvider>(
                context,
                listen: false,
              ).listen(uid);
              // 차단 목록 구독 시작
              Provider.of<BlockProvider>(context, listen: false).listen(uid);

              // FCM 토큰 업데이트 (로그인 시점)
              NotificationService().updateFcmToken();

              // 애널리틱스 유저 ID 설정
              FirebaseAnalytics.instance.setUserId(id: uid);

              // 뱃지 정보 로드
              final badgeProvider = Provider.of<BadgeProvider>(
                context,
                listen: false,
              );
              badgeProvider.fetchMyBadges(uid);

              // 소급 뱃지 지급 (한번만 실행)
              _checkandGrantRetroactiveBadges(uid, badgeProvider);
            }
          });
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator(color: selectedColor));
        } else if (snapshot.hasError) {
          return const Center(child: Text('에러가 발생하였습니다.'));
        } else if (snapshot.hasData) {
          // print('AuthWrapper - Current User: ${snapshot.data?.uid}');
          //사용자 정보를 UserProvider에 로드
          WidgetsBinding.instance.addPostFrameCallback((_) {
            Provider.of<UserProvider>(context, listen: false).loadNickname();
            // 로그인 후 알림 구독 시작
            final uid = FirebaseAuth.instance.currentUser?.uid;
            if (uid != null) {
              Provider.of<NotificationProvider>(
                context,
                listen: false,
              ).listen(uid);
              // 차단 목록 구독 시작
              Provider.of<BlockProvider>(context, listen: false).listen(uid);

              // FCM 토큰 업데이트 (로그인 시점)
              NotificationService().updateFcmToken();

              // 애널리틱스 유저 ID 설정
              FirebaseAnalytics.instance.setUserId(id: uid);
            }
          });
          final user = snapshot.data!;
          return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .doc(user.uid)
                .snapshots(),
            builder: (context, userSnap) {
              if (userSnap.connectionState == ConnectionState.waiting) {
                return Center(
                  child: CircularProgressIndicator(color: selectedColor),
                );
              }
              if (!userSnap.hasData || userSnap.data == null) {
                return Center(
                  child: CircularProgressIndicator(color: selectedColor),
                );
              }
              final data = userSnap.data?.data() ?? {};

              // 디버깅: 필드 값 확인
              print('=== AuthWrapper 디버깅 ===');
              print('userNickName: ${data['userNickName']}');
              print('name: ${data['name']}');
              print('전체 데이터: $data');
              print('=======================');

              final hasNickName =
                  data['userNickName'] != null &&
                  (data['userNickName'] as String).isNotEmpty;
              final hasName =
                  data['name'] != null && (data['name'] as String).isNotEmpty;
              final isProfileCompleted = data['isProfileCompleted'] == true;

              print('hasNickName: $hasNickName');
              print('hasName: $hasName');

              if (!hasNickName || (!hasName && !isProfileCompleted)) {
                print('프로필 설정 화면으로 이동');
                return const SocialProfileSettingPage();
              }

              final doc = userSnap.data!;
              if (!doc.exists) {
                return const TeamSelectPage();
              }

              final savedTeamName = data['team'] as String?;
              final agreedTermsAt = data['agreedTermsAt'];
              final agreedPolicyAt = data['agreedPolicyAt'];
              final agreedNoToleranceAt = data['agreedNoToleranceAt'];

              if (agreedTermsAt == null ||
                  agreedPolicyAt == null ||
                  agreedNoToleranceAt == null) {
                return const TermsGatePage();
              }

              if (savedTeamName != null && savedTeamName.isNotEmpty) {
                // Provider에 선택 팀 반영 (TeamModel 매핑)
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  try {
                    final teamProvider = Provider.of<TeamProvider>(
                      context,
                      listen: false,
                    );
                    // 문자열 상태도 유지
                    teamProvider.setTeam(savedTeamName);
                    // TeamModel 찾아서 선택
                    final list = teamProvider.getTeam('team');
                    if (list.isNotEmpty) {
                      final match = list.firstWhere(
                        (t) => t.name == savedTeamName,
                        orElse: () => list.first,
                      );
                      teamProvider.selectTeam(match);
                    }
                  } catch (e) {
                    // print('팀 선택 중 에러: $e');
                  }
                });

                return _OnboardingGate(initialIndex: initialIndex);
              } else {
                final route = ModalRoute.of(context);
                final isCurrentRoute = route?.isCurrent ?? false;
                if (isCurrentRoute) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(
                        builder: (_) => const TeamSelectPage(),
                        settings: const RouteSettings(name: '팀선택'),
                      ),
                    );
                  });
                }
                return const SizedBox.shrink();
              }
            },
          );
        } else {
          return const SocialLoginPage();
        }
      },
    );
  }
}

class _OnboardingGate extends StatefulWidget {
  final int initialIndex;
  const _OnboardingGate({required this.initialIndex});

  @override
  State<_OnboardingGate> createState() => _OnboardingGateState();
}

class _OnboardingGateState extends State<_OnboardingGate> {
  bool? _hasSeen;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    final seen = await OnboardingPage.hasSeen();
    if (mounted) setState(() => _hasSeen = seen);
  }

  @override
  Widget build(BuildContext context) {
    if (_hasSeen == null) {
      return const Scaffold(body: SizedBox.shrink());
    }
    if (_hasSeen == false) {
      return OnboardingPage(
        onComplete: () => setState(() => _hasSeen = true),
      );
    }
    return BottomTabBar(initialIndex: widget.initialIndex);
  }
}
