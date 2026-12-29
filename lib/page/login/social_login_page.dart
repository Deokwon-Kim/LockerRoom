import 'dart:io';

import 'package:flutter/material.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/page/login/login_page.dart';
import 'package:lockerroom/provider/social_login_provider.dart';
import 'package:lockerroom/main.dart';
import 'package:provider/provider.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:lockerroom/widgets/liquid_glass_ui.dart';
import 'package:lockerroom/services/analytics_screen_service.dart';

class SocialLoginPage extends StatefulWidget {
  const SocialLoginPage({super.key});

  @override
  State<SocialLoginPage> createState() => _SocialLoginPageState();
}

class _SocialLoginPageState extends State<SocialLoginPage>
    with SingleTickerProviderStateMixin {
  bool _isLoading = false;
  late final AnimationController _introCtrl;
  late final Animation<double> _logoFade;
  late final Animation<Offset> _logoSlide;
  late final Animation<double> _logoScale;
  late final Animation<double> _subFade;
  late final Animation<Offset> _subSlide;
  late final Animation<double> _btnFade;
  late final Animation<Offset> _btnSlide;

  @override
  void initState() {
    super.initState();
    AppScreenAnalytics.logScreen('로그인', screenClass: 'SocialLoginPage');
    _introCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _logoFade = CurvedAnimation(
      parent: _introCtrl,
      curve: const Interval(0.0, 0.52, curve: Curves.easeOut),
    );
    _logoSlide = Tween<Offset>(
      begin: const Offset(0, 0.18),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _introCtrl,
        curve: const Interval(0.0, 0.55, curve: Curves.easeOutCubic),
      ),
    );
    _logoScale = Tween<double>(begin: 0.92, end: 1.0).animate(
      CurvedAnimation(
        parent: _introCtrl,
        curve: const Interval(0.0, 0.55, curve: Curves.easeOutCubic),
      ),
    );
    _subFade = CurvedAnimation(
      parent: _introCtrl,
      curve: const Interval(0.20, 0.70, curve: Curves.easeOut),
    );
    _subSlide = Tween<Offset>(
      begin: const Offset(0, 0.30),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _introCtrl,
        curve: const Interval(0.20, 0.72, curve: Curves.easeOutCubic),
      ),
    );
    _btnFade = CurvedAnimation(
      parent: _introCtrl,
      curve: const Interval(0.36, 1.0, curve: Curves.easeOut),
    );
    _btnSlide = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _introCtrl,
        curve: const Interval(0.36, 1.0, curve: Curves.easeOutCubic),
      ),
    );
    _introCtrl.forward();
  }

  @override
  void dispose() {
    _introCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleSocialLogin({
    required String method,
    required Future<void> Function() loginAction,
  }) async {
    if (_isLoading) return;
    setState(() => _isLoading = true);

    try {
      await loginAction();

      FirebaseAnalytics.instance.logEvent(
        name: 'login',
        parameters: {'method': method},
      );

      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(settings: const RouteSettings(name: '인증_래퍼'), builder: (context) => const AuthWrapper()),
          (route) => false,
        );
      }
    } catch (e) {
      if (mounted) {
        LiquidGlassToast.show(context, '로그인에 실패했습니다. 다시 시도해주세요.');
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final socialProvider = context.read<SocialLoginProvider>();
    return Stack(
      children: [
        Scaffold(
          backgroundColor: BACKGROUND_COLOR,
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24.0,
                    vertical: 24.0,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight - 48.0,
                    ),
                    child: IntrinsicHeight(
                      child: Column(
                        children: [
                          const Spacer(flex: 2),
                          FadeTransition(
                            opacity: _logoFade,
                            child: SlideTransition(
                              position: _logoSlide,
                              child: ScaleTransition(
                                scale: _logoScale,
                                child: Image.asset(
                                  'assets/images/applogo/ilu_logo_transparent.png',
                                  height: 170,
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          FadeTransition(
                            opacity: _subFade,
                            child: SlideTransition(
                              position: _subSlide,
                              child: const Text(
                                '야구팬들의 놀이터',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: GRAYSCALE_LABEL_700,
                                  letterSpacing: -0.3,
                                ),
                              ),
                            ),
                          ),
                          const Spacer(flex: 3),
                          FadeTransition(
                            opacity: _btnFade,
                            child: SlideTransition(
                              position: _btnSlide,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                          if (Platform.isIOS) ...[
                            _SocialLoginButton(
                              backgroundColor: BLACK,
                              textColor: WHITE,
                              label: '애플로 시작하기',
                              leading: Image.asset(
                                'assets/images/logo/apple.jpg',
                                height: 24,
                              ),
                              onTap: () => _handleSocialLogin(
                                method: 'apple',
                                loginAction: socialProvider.signWithApple,
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],
                          _SocialLoginButton(
                            backgroundColor: WHITE,
                            textColor: GRAYSCALE_LABEL_900,
                            borderColor: GRAYSCALE_LABEL_200,
                            label: '구글로 시작하기',
                            leading: SizedBox(
                              width: 24,
                              height: 24,
                              child: ClipRect(
                                child: OverflowBox(
                                  minWidth: 0,
                                  minHeight: 0,
                                  maxWidth: 40,
                                  maxHeight: 20,
                                  child: Image.asset(
                                    'assets/images/logo/google.png',
                                    height: 20,
                                  ),
                                ),
                              ),
                            ),
                            onTap: () => _handleSocialLogin(
                              method: 'google',
                              loginAction: socialProvider.googleLogin,
                            ),
                          ),
                          const SizedBox(height: 12),
                          _SocialLoginButton(
                            backgroundColor: const Color(0xFFFEE500),
                            textColor: const Color(0xFF191919),
                            label: '카카오로 시작하기',
                            leading: Image.asset(
                              'assets/images/logo/kakao.png',
                              height: 24,
                            ),
                            onTap: () => _handleSocialLogin(
                              method: 'kakao',
                              loginAction: socialProvider.kakaoLogin,
                            ),
                          ),
                          const SizedBox(height: 24),
                          Row(
                            children: [
                              const Expanded(
                                child: Divider(
                                  height: 1,
                                  thickness: 1,
                                  color: GRAYSCALE_LABEL_200,
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                ),
                                child: Text(
                                  '또는',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: GRAYSCALE_LABEL_500,
                                  ),
                                ),
                              ),
                              const Expanded(
                                child: Divider(
                                  height: 1,
                                  thickness: 1,
                                  color: GRAYSCALE_LABEL_200,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          _SocialLoginButton(
                            backgroundColor: WHITE,
                            textColor: GRAYSCALE_LABEL_900,
                            borderColor: GRAYSCALE_LABEL_200,
                            label: '이메일로 시작하기',
                            leading: const Icon(
                              Icons.mail_outline_rounded,
                              size: 20,
                              color: GRAYSCALE_LABEL_800,
                            ),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  settings: const RouteSettings(name: '이메일_로그인'),
                                  builder: (context) => const LoginPage(),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 8),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        if (_isLoading)
          const Positioned.fill(
            child: ColoredBox(
              color: Colors.black54,
              child: Center(child: CircularProgressIndicator(color: BUTTON)),
            ),
          ),
      ],
    );
  }
}

class _SocialLoginButton extends StatelessWidget {
  final Color backgroundColor;
  final Color textColor;
  final Color? borderColor;
  final String label;
  final Widget leading;
  final VoidCallback onTap;

  const _SocialLoginButton({
    required this.backgroundColor,
    required this.textColor,
    this.borderColor,
    required this.label,
    required this.leading,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(14),
        border: borderColor != null ? Border.all(color: borderColor!) : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: SizedBox(
            width: double.infinity,
            height: 54,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(width: 24, height: 24, child: Center(child: leading)),
                const SizedBox(width: 10),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: textColor,
                    letterSpacing: -0.2,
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
