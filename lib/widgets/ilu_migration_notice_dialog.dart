import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:lockerroom/page/setting/custormer_center_page.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

/// 구 앱(dev) -> 새 앱(ilu) 이동 유도 & Apple 유저 계정 이관 안내 통합 공지 팝업
class IluMigrationNoticeDialog extends StatefulWidget {
  final bool isAppleUser;

  const IluMigrationNoticeDialog({super.key, required this.isAppleUser});

  static const String _dismissedKey = 'dev_ilu_move_notice_dismissed_v1';

  /// 새 앱(ilu) App Store URL 확정 시 여기에만 입력하면 즉시 연결됩니다.
  static const String newAppStoreUrl = '';

  static String? _lastShownUid;

  /// 새 앱(ilu) App Store 이동 공통 헬퍼
  static Future<void> openNewAppStore(BuildContext context) async {
    final url = newAppStoreUrl.trim();
    if (url.isNotEmpty) {
      final uri = Uri.tryParse(url);
      if (uri != null && await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
        return;
      }
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('App Store에서 "ilu"를 검색해 새 앱을 설치해 주세요.'),
        duration: Duration(seconds: 3),
      ),
    );
  }

  static Future<void> showIfNeeded(BuildContext context) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    if (_lastShownUid == user.uid) return;

    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool('${_dismissedKey}_${user.uid}') == true) return;
    if (!context.mounted) return;

    _lastShownUid = user.uid;
    final providers = user.providerData.map((p) => p.providerId).toList();
    final isApple = providers.contains('apple.com');

    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierColor: const Color(0xFF090D18).withValues(alpha: 0.56),
      builder: (_) => IluMigrationNoticeDialog(isAppleUser: isApple),
    );
  }

  @override
  State<IluMigrationNoticeDialog> createState() =>
      _IluMigrationNoticeDialogState();
}

class _IluMigrationNoticeDialogState extends State<IluMigrationNoticeDialog> {
  static const Color _ink = Color(0xFF16231C);
  static const Color _coral = Color(0xFFC9473B);
  static const Color _sub = Color(0xFF5C6B63);
  static const Color _border = Color(0xFFE2E8F0);

  bool _dontShowAgain = false;

  Future<void> _saveDismissPreference() async {
    if (!_dontShowAgain) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('${IluMigrationNoticeDialog._dismissedKey}_$uid', true);
  }

  Future<void> _closeDialog() async {
    await _saveDismissPreference();
    if (mounted) Navigator.pop(context);
  }

  Future<void> _openNewAppStore() async {
    await _saveDismissPreference();
    if (!mounted) return;
    final url = IluMigrationNoticeDialog.newAppStoreUrl.trim();
    if (url.isNotEmpty) {
      final uri = Uri.tryParse(url);
      if (uri != null && await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
        if (mounted) Navigator.pop(context);
        return;
      }
    }
    if (!mounted) return;
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('App Store에서 "ilu"를 검색해 새 앱을 설치해 주세요.'),
        duration: Duration(seconds: 3),
      ),
    );
  }

  Future<void> _goToMigrationCenter() async {
    await _saveDismissPreference();
    if (!mounted) return;
    final navigator = Navigator.of(context);
    final user = FirebaseAuth.instance.currentUser;
    navigator.pop();
    showIssueMigrationCodeDialog(navigator.context, user);
  }

  @override
  Widget build(BuildContext context) {
    final isApple = widget.isAppleUser;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 26),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 350),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: _border),
          boxShadow: [
            BoxShadow(
              color: _ink.withValues(alpha: 0.14),
              blurRadius: 36,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(height: 5, color: _coral),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 구 앱(더베이스) -> 새 앱(ilu) 아이콘 비교 헤더
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 58,
                            height: 58,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(15),
                              border: Border.all(color: _border),
                              boxShadow: [
                                BoxShadow(
                                  color: _ink.withValues(alpha: 0.06),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Image.asset(
                              'assets/images/applogo/app_logo.png',
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(height: 5),
                          const Text(
                            '더베이스',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF94A3B8),
                            ),
                          ),
                        ],
                      ),
                      const Padding(
                        padding: EdgeInsets.fromLTRB(14, 0, 14, 18),
                        child: Icon(
                          Icons.arrow_forward_rounded,
                          size: 20,
                          color: _coral,
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 58,
                            height: 58,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(15),
                              border: Border.all(
                                color: _coral.withValues(alpha: 0.45),
                                width: 1.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: _coral.withValues(alpha: 0.14),
                                  blurRadius: 12,
                                  offset: const Offset(0, 5),
                                ),
                              ],
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Image.asset(
                              'assets/images/applogo/ilu_app_icon.png',
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(height: 5),
                          const Text(
                            'ilu',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w900,
                              fontStyle: FontStyle.italic,
                              color: _ink,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    '더베이스가 ilu로\n새롭게 리뉴얼되었습니다',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.5,
                      height: 1.3,
                      color: _ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isApple
                        ? '보안 정책상 Apple 로그인 계정은 자동 연결되지 않아요.\n아래에서 이관 코드를 발급받아 새 앱에 입력하시면 모든 기록이 그대로 옮겨집니다.'
                        : '기존 Google · Kakao · 이메일 계정은 새 앱에서 로그인하면 모든 기록이 그대로 이어집니다.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.52,
                      color: _sub,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (isApple)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: _ink,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'EASY MIGRATION · 7일 유효',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                              color: Color(0xFFFCD34D),
                            ),
                          ),
                          SizedBox(height: 5),
                          Text(
                            '아래 버튼으로 이관 코드(ILU-XXXX) 바로 발급',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          SizedBox(height: 5),
                          Text(
                            "발급된 ILU-XXXX 코드를 새 앱 고객센터의\n'Apple 기존 데이터 이관'에 입력하면 완료!",
                            style: TextStyle(
                              fontSize: 12,
                              height: 1.48,
                              color: Color(0xFFD1D5DB),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 13,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF9FAFC),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFE8EDF4)),
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '• 혼자서도 1분 만에 야구 네컷(inning film)',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF1E293B),
                            ),
                          ),
                          SizedBox(height: 6),
                          Text(
                            '• 지류 티켓 자동 스캔',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF1E293B),
                            ),
                          ),
                          SizedBox(height: 6),
                          Text(
                            '• 새로워진 홈·퀴즈·구단별 주요뉴스 LIVE',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF1E293B),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 16),
                  if (isApple) ...[
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _goToMigrationCenter,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _coral,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          '이관 코드 발급하러 가기',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: _openNewAppStore,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF475569),
                          side: const BorderSide(color: _border),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          '새 앱(ilu) 설치하러 가기',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ] else
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _openNewAppStore,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _ink,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          '새 앱(ilu) 설치하러 가기',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: 10),
                  const Divider(height: 1, color: Color(0xFFF1F5F9)),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () =>
                            setState(() => _dontShowAgain = !_dontShowAgain),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 20,
                              height: 20,
                              child: Checkbox(
                                value: _dontShowAgain,
                                activeColor: _ink,
                                side: const BorderSide(
                                  color: Color(0xFFCBD5E1),
                                ),
                                onChanged: (v) => setState(
                                  () => _dontShowAgain = v ?? false,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Text(
                              '다시 보지 않기',
                              style: TextStyle(
                                fontSize: 12,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: _closeDialog,
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFF475569),
                          minimumSize: Size.zero,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 4,
                          ),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: const Text(
                          '닫기',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
