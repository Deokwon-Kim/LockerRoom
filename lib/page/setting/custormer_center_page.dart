import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/page/alert/confirm_diallog.dart';
import 'package:lockerroom/provider/user_provider.dart';
import 'package:lockerroom/provider/social_login_provider.dart';
import 'package:lockerroom/provider/feed_provider.dart';
import 'package:lockerroom/provider/comment_provider.dart';
import 'package:lockerroom/provider/market_feed_provider.dart';
import 'package:lockerroom/provider/profile_provider.dart';
import 'package:lockerroom/provider/notification_provider.dart';
import 'package:lockerroom/provider/block_provider.dart';
import 'package:provider/provider.dart';
import 'package:toastification/toastification.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:lockerroom/main.dart';
import 'package:lockerroom/widgets/ilu_migration_notice_dialog.dart';

class CustormerCenterPage extends StatelessWidget {
  const CustormerCenterPage({super.key});

  @override
  Widget build(BuildContext context) {
    final up = context.read<UserProvider>();
    final currentUser = FirebaseAuth.instance.currentUser;
    final currentProviders =
        currentUser?.providerData.map((p) => p.providerId).toList() ?? [];
    final isCurrentAppleUser = currentProviders.contains('apple.com');
    final isAdminDev =
        (currentUser?.email ?? '').toLowerCase() == 'kdw0032@gmail.com';
    return Scaffold(
      backgroundColor: WHITE,
      appBar: AppBar(
        backgroundColor: WHITE,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          '고객센터',
          style: TextStyle(
            color: GRAYSCALE_LABEL_950,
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
            color: GRAYSCALE_LABEL_50,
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
                            '안녕하세요, 더베이스 팀 입니다.\n\n문의 내용을 작성해주세요 :)',
                          );
                        },
                      );
                    },
                  );
                },
              ),
              if (isCurrentAppleUser || isAdminDev)
                _buildSettingItem(
                  text: 'Apple 새 앱 이관 코드 발급',
                  onTap: () =>
                      _showIssueMigrationCodeDialog(context, currentUser),
                ),
              if (isCurrentAppleUser)
                _buildSettingItem(
                  text: 'Apple 기존 데이터 이관',
                  onTap: () => _showAppleMigrationDialog(context, currentUser),
                ),
              if (isAdminDev)
                _buildSettingItem(
                  text: '관리자 수동 이관 (Apple)',
                  onTap: () => _showAdminManualMigrationDialog(
                    context,
                    currentUser?.uid ?? '',
                  ),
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

                      toastification.show(
                        context: context,
                        type: ToastificationType.success,
                        alignment: Alignment.bottomCenter,
                        autoCloseDuration: Duration(seconds: 2),
                        title: Text('회원 탈퇴 완료'),
                      );

                      // 3. AuthWrapper로 돌아가기
                      if (context.mounted) {
                        Navigator.of(context).pushAndRemoveUntil(
                          MaterialPageRoute(
                            builder: (context) => const AuthWrapper(),
                          ),
                          (route) => false,
                        );
                      }
                    } catch (e) {
                      // print('회원탈퇴 에러: $e');
                      toastification.show(
                        context: context,
                        type: ToastificationType.error,
                        alignment: Alignment.bottomCenter,
                        autoCloseDuration: Duration(seconds: 2),
                        title: Text('회원 탈퇴 실패: ${e.toString()}'),
                      );
                    }

                    // print('✓ BlockProvider 구독 취소됨');
                  } catch (_) {}
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<String?> _showPasswordDialog(BuildContext context) async {
  final controller = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: WHITE,
      title: Text('비밀번호 확인', style: TextStyle(fontSize: 15)),
      content: TextField(
        autofocus: true,
        controller: controller,
        obscureText: true,
        decoration: InputDecoration(
          labelText: '비밀번호를 입력하세요',
          labelStyle: TextStyle(color: BUTTON),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: BUTTON, width: 1.5),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: BUTTON, width: 1.5),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text('취소', style: TextStyle(color: Colors.black)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: BUTTON,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          onPressed: () => Navigator.of(context).pop(controller.text.trim()),
          child: Text('확인', style: TextStyle(color: WHITE)),
        ),
      ],
    ),
  );
}

Widget _buildSettingItem({required String text, required VoidCallback onTap}) {
  return GestureDetector(
    onTap: onTap,
    child: Container(
      width: double.infinity,
      height: 60,
      padding: const EdgeInsets.only(left: 20, right: 20),
      decoration: BoxDecoration(
        color: GRAYSCALE_LABEL_50,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            text,
            style: TextStyle(
              fontSize: 16,
              color: text == '회원탈퇴' ? RED_DANGER_TEXT_50 : GRAYSCALE_LABEL_900,
            ),
          ),
          const Icon(Icons.arrow_forward_ios, size: 16),
        ],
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

String _generateMigrationCode() {
  const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  final rng = Random.secure();
  final suffix = List.generate(4, (_) => chars[rng.nextInt(chars.length)]).join();
  return 'ILU-$suffix';
}

Future<void> showIssueMigrationCodeDialog(
  BuildContext context,
  User? user,
) => _showIssueMigrationCodeDialog(context, user);

Future<void> _showIssueMigrationCodeDialog(
  BuildContext context,
  User? user,
) async {
  final uid = user?.uid ?? '';
  if (uid.isEmpty) {
    toastification.show(
      context: context,
      type: ToastificationType.error,
      alignment: Alignment.bottomCenter,
      autoCloseDuration: const Duration(seconds: 2),
      title: const Text('로그인 정보를 확인할 수 없습니다.'),
    );
    return;
  }

  String? issuedCode;
  bool isIssuing = false;

  await showDialog<void>(
    context: context,
    builder: (dialogCtx) => StatefulBuilder(
      builder: (dialogCtx, setState) => AlertDialog(
        backgroundColor: WHITE,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'Apple 새 앱 이관 코드 발급',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: GRAYSCALE_LABEL_950,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '새 앱(ilu)에서 이 코드를 입력하면 기존 직관기록·티켓북·퀴즈 데이터가 그대로 옮겨집니다.\n유효 기간은 발급 후 7일입니다.',
              style: TextStyle(
                fontSize: 12.5,
                height: 1.45,
                color: GRAYSCALE_LABEL_700,
              ),
            ),
            const SizedBox(height: 14),
            if (issuedCode != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: GRAYSCALE_LABEL_50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: GRAYSCALE_LABEL_200),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      issuedCode!,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5,
                        color: GRAYSCALE_LABEL_950,
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: issuedCode!));
                        toastification.show(
                          context: context,
                          type: ToastificationType.success,
                          alignment: Alignment.bottomCenter,
                          autoCloseDuration: const Duration(seconds: 2),
                          title: const Text('이관 코드가 복사되었습니다.'),
                        );
                      },
                      icon: const Icon(Icons.copy_rounded, size: 20),
                    ),
                  ],
                ),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: isIssuing ? null : () => Navigator.pop(dialogCtx),
            child: const Text('닫기'),
          ),
          if (issuedCode == null)
            ElevatedButton(
              onPressed: isIssuing
                  ? null
                  : () async {
                      setState(() => isIssuing = true);
                      try {
                        final code = _generateMigrationCode();
                        await FirebaseFirestore.instance
                            .collection('migration_codes')
                            .doc(code)
                            .set({
                              'fromUid': uid,
                              'createdAt': FieldValue.serverTimestamp(),
                              'used': false,
                            });
                        if (dialogCtx.mounted) {
                          setState(() {
                            issuedCode = code;
                            isIssuing = false;
                          });
                        }
                      } catch (e) {
                        if (dialogCtx.mounted) {
                          setState(() => isIssuing = false);
                        }
                        if (context.mounted) {
                          toastification.show(
                            context: context,
                            type: ToastificationType.error,
                            alignment: Alignment.bottomCenter,
                            autoCloseDuration: const Duration(seconds: 2),
                            title: Text('코드 발급 실패: $e'),
                          );
                        }
                      }
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: BUTTON,
                foregroundColor: WHITE,
              ),
              child: Text(isIssuing ? '발급 중...' : '코드 발급'),
            )
          else
            ElevatedButton(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: issuedCode!));
                Navigator.pop(dialogCtx);
                toastification.show(
                  context: context,
                  type: ToastificationType.success,
                  alignment: Alignment.bottomCenter,
                  autoCloseDuration: const Duration(seconds: 2),
                  title: const Text('이관 코드가 복사되었습니다.'),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: BUTTON,
                foregroundColor: WHITE,
              ),
              child: const Text('복사하고 닫기'),
            ),
        ],
      ),
    ),
  );

  // 코드 발급 후 창을 닫으면 바로 새 앱(ilu) 설치 유도 다이얼로그 표시
  if (issuedCode != null && context.mounted) {
    await _showInstallNewAppAfterIssueDialog(context, issuedCode!);
  }
}

Future<void> _showInstallNewAppAfterIssueDialog(
  BuildContext context,
  String code,
) {
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierColor: const Color(0xFF090D18).withValues(alpha: 0.56),
    builder: (dialogCtx) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 26),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 340),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(height: 5, color: const Color(0xFFC9473B)),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      'READY TO MOVE',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.9,
                        color: Color(0xFFC9473B),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    '이관 코드 준비 완료!\n이제 새 앱 ilu로 이동해요',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.5,
                      height: 1.3,
                      color: Color(0xFF16231C),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF9FAFC),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          code,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.2,
                            color: Color(0xFF16231C),
                          ),
                        ),
                        const Text(
                          '복사됨',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    "새 앱(ilu) 설치 후 고객센터 → 'Apple 기존 데이터 이관'에 코드를 붙여넣으면 모든 기록이 그대로 옮겨집니다.",
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.5,
                      color: Color(0xFF5C6B63),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(dialogCtx);
                        IluMigrationNoticeDialog.openNewAppStore(context);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFC9473B),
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
                  const SizedBox(height: 6),
                  Center(
                    child: TextButton(
                      onPressed: () => Navigator.pop(dialogCtx),
                      child: const Text(
                        '나중에 하기',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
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
    toastification.show(
      context: context,
      type: ToastificationType.success,
      alignment: Alignment.bottomCenter,
      autoCloseDuration: const Duration(seconds: 3),
      title: const Text('데이터 이관이 완료되었습니다! 앱을 다시 시작해 주세요.'),
    );
  } else {
    toastification.show(
      context: context,
      type: ToastificationType.error,
      alignment: Alignment.bottomCenter,
      autoCloseDuration: const Duration(seconds: 3),
      title: Text(data['errorMessage']?.toString() ?? '데이터 이관에 실패했습니다.'),
    );
  }
}

void _showAppleMigrationDialog(BuildContext context, User? user) {
  final uid = user?.uid ?? '';
  final codeCtrl = TextEditingController();
  bool isSubmitting = false;

  showDialog<void>(
    context: context,
    builder: (dialogCtx) => StatefulBuilder(
      builder: (dialogCtx, setState) => AlertDialog(
        backgroundColor: WHITE,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'Apple 기존 데이터 이관',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: GRAYSCALE_LABEL_950,
          ),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '구 앱에서 이관 코드를 발급받았다면 아래에 입력해 주세요.\n'
                '코드가 없거나 이메일 가리기를 사용하신 경우 아래 UID를 복사해 1:1 이관 요청을 보내주세요.',
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.45,
                  color: GRAYSCALE_LABEL_700,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: GRAYSCALE_LABEL_50,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: GRAYSCALE_LABEL_200),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            '내 새 앱 UID',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: GRAYSCALE_LABEL_600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            uid,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: GRAYSCALE_LABEL_950,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: uid));
                        toastification.show(
                          context: context,
                          type: ToastificationType.success,
                          alignment: Alignment.bottomCenter,
                          autoCloseDuration: const Duration(seconds: 2),
                          title: const Text('UID가 복사되었습니다.'),
                        );
                      },
                      icon: const Icon(Icons.copy_rounded, size: 18),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: codeCtrl,
                textCapitalization: TextCapitalization.characters,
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
        backgroundColor: WHITE,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          '관리자 수동 이관 (Apple)',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: GRAYSCALE_LABEL_950,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: oldEmailCtrl,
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
