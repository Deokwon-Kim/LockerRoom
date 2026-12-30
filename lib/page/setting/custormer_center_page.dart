import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/page/alert/confirm_diallog.dart';
import 'package:lockerroom/page/intution_record/all_users_intution_record_page.dart';
import 'package:lockerroom/page/setting/dev_insights_page.dart';
import 'package:lockerroom/provider/user_provider.dart';
import 'package:lockerroom/provider/social_login_provider.dart';
import 'package:lockerroom/provider/feed_provider.dart';
import 'package:lockerroom/provider/comment_provider.dart';
import 'package:lockerroom/provider/market_feed_provider.dart';
import 'package:lockerroom/provider/profile_provider.dart';
import 'package:lockerroom/provider/notification_provider.dart';
import 'package:lockerroom/provider/block_provider.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:lockerroom/main.dart';
import 'package:lockerroom/widgets/ilu_apple_migration_redeem_dialog.dart';
import 'package:lockerroom/widgets/liquid_glass_ui.dart';

class CustormerCenterPage extends StatelessWidget {
  const CustormerCenterPage({super.key});

  @override
  Widget build(BuildContext context) {
    final up = context.read<UserProvider>();
    final currentUser = FirebaseAuth.instance.currentUser;
    final providers =
        currentUser?.providerData.map((p) => p.providerId).toList() ?? [];
    final isAppleLogin = providers.contains('apple.com');
    final isAdminDev = currentUser?.email == 'kdw0032@gmail.com';
    return Scaffold(
      backgroundColor: context.bgColor,
      appBar: AppBar(
        backgroundColor: context.bgColor,
        foregroundColor: context.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          '고객센터',
          style: TextStyle(
            color: context.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20.0),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: context.cardColor,
            border: context.isDarkMode
                ? Border.all(color: context.borderColor)
                : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildSettingItem(
                text: '1:1 문의하기',
                onTap: () {
                  showDialog(
                    context: context,
                    builder: (context) {
                      return ConfirmationDialog(
                        title: '1:1 문의하기',
                        content: '이메일로 전송됩니다.\n문의 내용을 작성해주세요.',
                        confirmText: '메일 작성',
                        cancelText: '취소',
                        onConfirm: () {
                          sendInquiryEmail(
                            'MyWay 1:1 문의',
                            '안녕하세요, ILU 팀 입니다.\n\n문의 내용을 작성해주세요 :)',
                          );
                        },
                      );
                    },
                  );
                },
              ),
              _buildSettingItem(
                text: '회원탈퇴',

                onTap: () async {
                  final user = FirebaseAuth.instance.currentUser;
                  final providers =
                      user?.providerData.map((p) => p.providerId).toList() ??
                      [];
                  final isKakaoUser = providers.contains('oidc.thebase');
                  final isGoogleUser = providers.contains('google.com');
                  final isAppleUser = providers.contains('apple.com');

                  String? password;
                  // 이메일 로그인 사용자만 비밀번호 입력 필요
                  if (!isKakaoUser && !isGoogleUser && !isAppleUser) {
                    password = await _showPasswordDialog(context);
                    if (password == null || password.isEmpty) return;
                  }

                  try {
                    // print('=== 회원탈퇴 시작: 모든 구독 취소 ===');

                    // 1. 모든 실시간 구독 취소 (권한 에러 방지)
                    try {
                      context.read<CommentProvider>().cancelAllSubscriptions();
                      // print('✓ CommentProvider 구독 취소됨');
                    } catch (_) {}

                    try {
                      context.read<FeedProvider>().cancelAllSubscriptions();
                      // print('✓ FeedProvider 구독 취소됨');
                    } catch (_) {}

                    try {
                      context.read<CommentProvider>().cancelAllSubscriptions();
                      context.read<FeedProvider>().cancelAllSubscriptions();
                      context
                          .read<MarketFeedProvider>()
                          .cancelAllSubscriptions();
                      context.read<ProfileProvider>().cancelAllSubscriptions();
                      context.read<NotificationProvider>().cancel();
                      context.read<BlockProvider>().cancel();

                      // 로그인 방식에 따라 적절한 탈퇴 메서드 호출
                      if (isKakaoUser) {
                        await up.deleteKakaoAccount();
                      } else if (isGoogleUser) {
                        // 구글 로그인: SocialLoginProvider의 deleteGoogleAccount 호출
                        // 참고: Firestore 데이터 삭제는 수동으로 처리 필요 (UserProvider의 _deleteUserData는 private)
                        await context
                            .read<SocialLoginProvider>()
                            .deleteGoogleAccount();
                      } else if (isAppleUser) {
                        await context
                            .read<SocialLoginProvider>()
                            .deleteAppleAccount();
                      } else {
                        await up.deleteEmailAccount(password!);
                      }

                      LiquidGlassToast.show(context, '회원 탈퇴 완료', type: LiquidGlassToastType.success, duration: Duration(seconds: 2));

                      // 3. AuthWrapper로 돌아가기
                      if (context.mounted) {
                        Navigator.of(context).pushAndRemoveUntil(
                          MaterialPageRoute(
                            settings: const RouteSettings(name: '인증_래퍼'),
                            builder: (context) => const AuthWrapper(),
                          ),
                          (route) => false,
                        );
                      }
                    } catch (e) {
                      // print('회원탈퇴 에러: $e');
                      LiquidGlassToast.show(context, '회원 탈퇴 실패: ${e.toString()}', type: LiquidGlassToastType.error, duration: Duration(seconds: 2));
                    }

                    // print('✓ BlockProvider 구독 취소됨');
                  } catch (_) {}
                },
              ),
              if (isAppleLogin)
                _buildSettingItem(
                  text: 'Apple 기존 데이터 이관',
                  onTap: () => _showAppleMigrationDialog(context, currentUser),
                ),
              if (isAdminDev) ...[
                _buildSettingItem(
                  text: '📊 개발자 통합 통계 (디자인·퀴즈·직관)',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      settings: const RouteSettings(name: '개발자_통계'),
                      builder: (_) => const DevInsightsPage(),
                    ),
                  ),
                ),
                _buildSettingItem(
                  text: '전체 유저 직관기록 보기 (개발자 전용)',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      settings: const RouteSettings(name: '직관기록_전체보기'),
                      builder: (_) => const AllUsersIntutionRecordPage(),
                    ),
                  ),
                ),
                _buildSettingItem(
                  text: '🛠️ 관리자 수동 이관 (Apple)',
                  onTap: () => _showAdminManualMigrationDialog(
                    context,
                    currentUser?.uid ?? '',
                  ),
                ),
                _buildSettingItem(
                  text: 'Apple 이관 유도 공지 미리보기 (테스트)',
                  onTap: () =>
                      IluAppleMigrationRedeemDialog.showPreview(context),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

Future<String?> _showPasswordDialog(BuildContext context) async {
  return showDialog<String>(
    context: context,
    barrierColor: const Color(0xFF0D1526).withValues(alpha: 0.52),
    builder: (context) => const _WithdrawPasswordDialog(),
  );
}

class _WithdrawPasswordDialog extends StatefulWidget {
  const _WithdrawPasswordDialog();

  @override
  State<_WithdrawPasswordDialog> createState() =>
      _WithdrawPasswordDialogState();
}

class _WithdrawPasswordDialogState extends State<_WithdrawPasswordDialog> {
  final TextEditingController _controller = TextEditingController();
  bool _obscureText = true;
  String? _errorText;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final value = _controller.text.trim();
    if (value.isEmpty) {
      setState(() {
        _errorText = '비밀번호를 입력해 주세요.';
      });
      return;
    }
    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final surface = isDark ? const Color(0xFF162138) : Colors.white;
    final bg = isDark ? const Color(0xFF0B1120) : const Color(0xFFF4F5F8);
    final surfaceAlt = isDark ? const Color(0xFF1F2D4A) : const Color(0xFFF1F5F9);
    final border = isDark ? const Color(0xFF2A3A5C) : const Color(0xFFE2E8F0);
    final ink = isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0D1526);
    final sub = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final muted = isDark ? const Color(0xFF64748B) : const Color(0xFF94A3B8);
    const danger = Color(0xFFDC2626);
    final disabledBg = isDark
        ? const Color(0xFF334155)
        : const Color(0xFFCBD5E1);
    final hasValue = _controller.text.trim().isNotEmpty;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: border),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 헤더
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: danger,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.lock_outline_rounded,
                      size: 20,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text.rich(
                          TextSpan(
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.2,
                              color: muted,
                            ),
                            children: const [
                              TextSpan(
                                text: 'ilu',
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                              TextSpan(text: ' ACCOUNT'),
                            ],
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '비밀번호 확인',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                            color: ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Material(
                    color: surfaceAlt,
                    shape: CircleBorder(side: BorderSide(color: border)),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => Navigator.of(context).pop(),
                      child: SizedBox(
                        width: 30,
                        height: 30,
                        child: Icon(
                          Icons.close_rounded,
                          size: 16,
                          color: sub,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                '안전한 회원탈퇴를 위해 현재 계정의 비밀번호를 입력해 주세요.',
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.55,
                  color: sub,
                ),
              ),
              const SizedBox(height: 12),
              // 주의 안내 박스 (균일 Border + 좌측 4px 바)
              Container(
                width: double.infinity,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: border),
                ),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(width: 4, color: danger),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          child: Text(
                            '탈퇴 시 직관 기록, 게시물, 퀴즈 기록 등 계정 데이터가 삭제되며 복구할 수 없습니다.',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              height: 1.48,
                              color: ink,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                '현재 비밀번호',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: ink,
                ),
              ),
              const SizedBox(height: 7),
              TextField(
                autofocus: true,
                controller: _controller,
                obscureText: _obscureText,
                textInputAction: TextInputAction.done,
                onChanged: (_) {
                  setState(() {
                    if (_errorText != null) _errorText = null;
                  });
                },
                onSubmitted: (_) => _submit(),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: ink,
                ),
                decoration: InputDecoration(
                  hintText: '비밀번호를 입력하세요',
                  hintStyle: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w500,
                    color: muted,
                  ),
                  filled: true,
                  fillColor: bg,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscureText
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      size: 20,
                      color: sub,
                    ),
                    onPressed: () {
                      setState(() {
                        _obscureText = !_obscureText;
                      });
                    },
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: _errorText != null ? danger : border,
                      width: 1.5,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: _errorText != null ? danger : ink,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
              SizedBox(
                height: 22,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: _errorText != null
                      ? Text(
                          _errorText!,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: danger,
                          ),
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 8),
              // 하단 2열 버튼
              Row(
                children: [
                  Expanded(
                    flex: 10,
                    child: Material(
                      color: surfaceAlt,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: border),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => Navigator.of(context).pop(),
                        child: SizedBox(
                          height: 48,
                          child: Center(
                            child: Text(
                              '취소',
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                                color: ink,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    flex: 13,
                    child: Material(
                      color: hasValue ? danger : disabledBg,
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: hasValue ? _submit : null,
                        child: const SizedBox(
                          height: 48,
                          child: Center(
                            child: Text(
                              '확인',
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Widget _buildSettingItem({required String text, required VoidCallback onTap}) {
  return Builder(
    builder: (context) => GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        height: 60,
        padding: const EdgeInsets.only(left: 20, right: 20),
        decoration: BoxDecoration(
          color: context.cardColor,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              text,
              style: TextStyle(
                fontSize: 16,
                color: text == '회원탈퇴'
                    ? RED_DANGER_TEXT_50
                    : context.textPrimary,
              ),
            ),
            Icon(
              Icons.arrow_forward_ios,
              size: 16,
              color: context.textSecondary,
            ),
          ],
        ),
      ),
    ),
  );
}

void sendInquiryEmail(String title, String body) async {
  final Uri emailUri = Uri(
    scheme: 'mailto',
    path: 'khjs7878@naver.com',
    query: Uri.encodeFull('subject=$title&body=$body'),
  );

  if (await canLaunchUrl(emailUri)) {
    await launchUrl(emailUri);
  } else {
    throw '메일 앱을 열 수 없습니다.';
  }
}

Future<void> _submitMigrationRequestAndWait(
  BuildContext context,
  Map<String, dynamic> payload,
) async {
  final docRef = await FirebaseFirestore.instance
      .collection('migration_requests')
      .add({
        ...payload,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });

  final resultSnap = await docRef
      .snapshots()
      .firstWhere((s) {
        final st = s.data()?['status'];
        return st == 'completed' || st == 'error';
      })
      .timeout(const Duration(seconds: 25));

  final data = resultSnap.data() ?? {};
  if (!context.mounted) return;
  if (data['status'] == 'completed') {
    final targetUid = (payload['toUid'] ?? '').toString().trim();
    if (targetUid.isNotEmpty) {
      await IluAppleMigrationRedeemDialog.markRedeemed(targetUid);
    }
    if (!context.mounted) return;
    LiquidGlassToast.show(context, '데이터 이관이 완료되었습니다! 앱을 다시 시작해 주세요.', type: LiquidGlassToastType.success, duration: const Duration(seconds: 3));
  } else {
    LiquidGlassToast.show(context, data['errorMessage']?.toString() ?? '데이터 이관에 실패했습니다.', type: LiquidGlassToastType.error, duration: const Duration(seconds: 3));
  }
}

void showAppleMigrationRedeemDialog(BuildContext context, User? user) =>
    _showAppleMigrationDialog(context, user);

void _showAppleMigrationDialog(BuildContext context, User? user) {
  final uid = user?.uid ?? '';
  final codeCtrl = TextEditingController();
  bool isSubmitting = false;

  showDialog<void>(
    context: context,
    builder: (dialogCtx) => StatefulBuilder(
      builder: (dialogCtx, setState) => AlertDialog(
        backgroundColor: context.cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          'Apple 기존 데이터 이관',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: context.textPrimary,
          ),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '구 앱에서 이관 코드를 발급받았다면 아래에 입력해 주세요.\n'
                '코드가 없거나 이메일 가리기를 사용하신 경우 아래 UID를 복사해 1:1 이관 요청을 보내주세요.',
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.45,
                  color: context.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: context.bgColor,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: context.borderColor),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '내 새 앱 UID',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: context.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            uid,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: context.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: uid));
                        LiquidGlassToast.show(context, '새 앱 UID가 복사되었습니다.', duration: const Duration(seconds: 2));
                      },
                      child: const Text('복사'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: codeCtrl,
                textCapitalization: TextCapitalization.characters,
                style: TextStyle(color: context.textPrimary),
                decoration: InputDecoration(
                  labelText: '이관 코드 (예: ILU-4928)',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: isSubmitting
                ? null
                : () {
                    Navigator.pop(dialogCtx);
                    sendInquiryEmail(
                      '[ILU] Apple 계정 데이터 이관 요청',
                      '1. 새 앱 UID: $uid\n'
                          '2. 구 앱 닉네임 / 응원 구단:\n'
                          '3. 기존 가려진 이메일(iPhone 설정 > Apple로 로그인에서 확인):',
                    );
                  },
            child: const Text('1:1 메일 요청'),
          ),
          ElevatedButton(
            onPressed: isSubmitting
                ? null
                : () async {
                    final code = codeCtrl.text.trim();
                    if (code.isEmpty || uid.isEmpty) return;
                    setState(() => isSubmitting = true);
                    try {
                      await _submitMigrationRequestAndWait(context, {
                        'type': 'redeem_code',
                        'code': code,
                        'toUid': uid,
                      });
                      if (dialogCtx.mounted) Navigator.pop(dialogCtx);
                    } catch (_) {
                      if (dialogCtx.mounted) {
                        setState(() => isSubmitting = false);
                      }
                    }
                  },
            style: ElevatedButton.styleFrom(
              backgroundColor: BUTTON,
              foregroundColor: WHITE,
            ),
            child: Text(isSubmitting ? '이관 중...' : '코드로 가져오기'),
          ),
        ],
      ),
    ),
  );
}

void _showAdminManualMigrationDialog(
  BuildContext context,
  String requesterUid,
) {
  final oldEmailCtrl = TextEditingController();
  final toUidCtrl = TextEditingController();
  bool isSubmitting = false;

  showDialog<void>(
    context: context,
    builder: (dialogCtx) => StatefulBuilder(
      builder: (dialogCtx, setState) => AlertDialog(
        backgroundColor: context.cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          '🛠️ 관리자 수동 이관 (Apple)',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: context.textPrimary,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: oldEmailCtrl,
              style: TextStyle(color: context.textPrimary),
              decoration: InputDecoration(
                labelText: '기존 가려진 이메일 (@privaterelay...)',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: toUidCtrl,
              style: TextStyle(color: context.textPrimary),
              decoration: InputDecoration(
                labelText: '새 앱 UID (toUid)',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: isSubmitting ? null : () => Navigator.pop(dialogCtx),
            child: const Text('취소'),
          ),
          ElevatedButton(
            onPressed: isSubmitting
                ? null
                : () async {
                    final oldEmail = oldEmailCtrl.text.trim();
                    final toUid = toUidCtrl.text.trim();
                    if (oldEmail.isEmpty || toUid.isEmpty) return;
                    setState(() => isSubmitting = true);
                    try {
                      await _submitMigrationRequestAndWait(context, {
                        'type': 'admin_manual',
                        'requesterUid': requesterUid,
                        'oldEmail': oldEmail,
                        'toUid': toUid,
                      });
                      if (dialogCtx.mounted) Navigator.pop(dialogCtx);
                    } catch (_) {
                      if (dialogCtx.mounted) {
                        setState(() => isSubmitting = false);
                      }
                    }
                  },
            style: ElevatedButton.styleFrom(
              backgroundColor: BUTTON,
              foregroundColor: WHITE,
            ),
            child: Text(isSubmitting ? '이관 중...' : '수동 이관 실행'),
          ),
        ],
      ),
    ),
  );
}
