import 'dart:io';

import 'package:flutter/material.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/page/login/login_page.dart';
import 'package:lockerroom/provider/social_login_provider.dart';
import 'package:lockerroom/services/navigation_service.dart';
import 'package:lockerroom/main.dart';
import 'package:provider/provider.dart';
import 'package:firebase_analytics/firebase_analytics.dart';

class SocialLoginPage extends StatelessWidget {
  const SocialLoginPage({super.key});

  @override
  Widget build(BuildContext context) {
    final socialProvider = context.read<SocialLoginProvider>();
    return Scaffold(
      backgroundColor: BACKGROUND_COLOR,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: 20.0,
              vertical: 24.0,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset(
                  'assets/images/logo/app_logo_NoneBack.png',
                  height: 140,
                  fit: BoxFit.contain,
                ),
                const SizedBox(height: 16),
                if (Platform.isIOS) ...[
                  SizedBox(height: 10),
                  GestureDetector(
                    onTap: () async {
                      final rootNav = Navigator.of(
                        context,
                        rootNavigator: true,
                      );
                      bool dialogOpen = true;
                      showDialog(
                        context: context,
                        barrierDismissible: false,
                        useRootNavigator: true,
                        builder: (context) => Center(
                          child: CircularProgressIndicator(color: BUTTON),
                        ),
                      ).whenComplete(() => dialogOpen = false);

                      try {
                        await socialProvider.signWithApple();

                        // Firebase Analytics 이벤트 기록
                        FirebaseAnalytics.instance.logEvent(
                          name: 'login',
                          parameters: {'method': 'apple'},
                        );

                        if (dialogOpen && rootNav.canPop()) {
                          rootNav.pop();
                          dialogOpen = false;
                        }

                        // AuthWrapper로 명시적 이동
                        rootNav.pushAndRemoveUntil(
                          MaterialPageRoute(
                            builder: (context) => const AuthWrapper(),
                          ),
                          (route) => false,
                        );
                      } catch (e) {
                        print('애플 로그인 실패: $e');
                        if (dialogOpen && rootNav.canPop()) {
                          rootNav.pop();
                          dialogOpen = false;
                        }
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('로그인에 실패했습니다. 다시 시도해주세요.'),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      }
                    },
                    child: Container(
                      width: double.infinity,
                      height: 58,
                      decoration: BoxDecoration(
                        color: BLACK,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Image.asset(
                            'assets/images/logo/apple.jpg',
                            height: 30,
                          ),
                          Text(
                            '애플로 시작하기',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: WHITE,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],

                SizedBox(height: 10),
                //구글 로그인
                GestureDetector(
                  onTap: () async {
                    try {
                      // 로딩 표시
                      showDialog(
                        context: context,
                        barrierDismissible: false,
                        builder: (context) => Center(
                          child: CircularProgressIndicator(color: BUTTON),
                        ),
                      );

                      await socialProvider.googleLogin();

                      // Firebase Analytics 이벤트 기록
                      FirebaseAnalytics.instance.logEvent(
                        name: 'login',
                        parameters: {'method': 'google'},
                      );

                      // navigatorKey를 사용하여 다이얼로그 확실히 닫기
                      navigatorKey.currentState?.pop();

                      // AuthWrapper로 명시적으로 이동 (authStateChanges가 발생하지 않을 수 있으므로)
                      if (context.mounted) {
                        Navigator.of(context).pushAndRemoveUntil(
                          MaterialPageRoute(
                            builder: (context) => const AuthWrapper(),
                          ),
                          (route) => false,
                        );
                      }
                    } catch (e) {
                      print('구글 로그인 실패: $e');
                      // 로딩 닫기
                      if (context.mounted) {
                        Navigator.pop(context);
                      }

                      // 에러 메시지 표시
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('로그인에 실패했습니다. 다시 시도해주세요.'),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                    }
                  },
                  child: Container(
                    width: double.infinity,
                    height: 58,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: GRAYSCALE_LABEL_200),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Image.asset(
                          'assets/images/logo/google.png',
                          height: 20,
                        ),
                        Transform.translate(
                          offset: Offset(-5, 0),
                          child: Text(
                            '구글로 시작하기',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: 10),
                GestureDetector(
                  onTap: () async {
                    try {
                      // 로딩 표시
                      showDialog(
                        context: context,
                        barrierDismissible: false,
                        builder: (context) => Center(
                          child: CircularProgressIndicator(color: BUTTON),
                        ),
                      );

                      await socialProvider.kakaoLogin();

                      // Firebase Analytics 이벤트 기록
                      FirebaseAnalytics.instance.logEvent(
                        name: 'login',
                        parameters: {'method': 'kakao'},
                      );

                      // navigatorKey를 사용하여 다이얼로그 확실히 닫기
                      navigatorKey.currentState?.pop();

                      // AuthWrapper로 명시적으로 이동 (authStateChanges가 발생하지 않을 수 있으므로)
                      if (context.mounted) {
                        Navigator.of(context).pushAndRemoveUntil(
                          MaterialPageRoute(
                            builder: (context) => const AuthWrapper(),
                          ),
                          (route) => false,
                        );
                      }
                    } catch (e) {
                      print('카카오 로그인 실패 :$e');
                      // 로딩 닫기
                      if (context.mounted) {
                        Navigator.pop(context);
                      }

                      // 에러 메시지 표시
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('로그인에 실패했습니다. 다시 시도해주세요.'),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                    }
                  },
                  child: Container(
                    width: double.infinity,
                    height: 58,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Color(0xffFDDC3F),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Image.asset('assets/images/logo/kakao.png', height: 30),
                        Text(
                          '카카오로 시작하기',
                          style: TextStyle(
                            color: Color(0xff3A2929),
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: 30),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Container(height: 1, color: GRAYSCALE_LABEL_400),
                    ),
                    SizedBox(width: 10),
                    Text(
                      'OR',
                      style: TextStyle(
                        color: GRAYSCALE_LABEL_400,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Container(height: 1, color: GRAYSCALE_LABEL_400),
                    ),
                  ],
                ),
                SizedBox(height: 10),
                GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => LoginPage()),
                    );
                  },
                  child: Container(
                    width: double.infinity,
                    height: 58,
                    decoration: BoxDecoration(
                      color: WHITE,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: GRAYSCALE_LABEL_200),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.email),
                        SizedBox(width: 10),
                        Text(
                          '이메일로 시작하기',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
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
  }
}
