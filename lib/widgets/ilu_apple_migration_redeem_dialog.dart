import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/page/setting/custormer_center_page.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 새 앱(ilu)으로 넘어온 Apple 로그인 유저 전용 기존 데이터 이관 유도 오버레이
class IluAppleMigrationRedeemDialog extends StatefulWidget {
  final Color accentColor;
  final VoidCallback onGoCustomerCenter;
  final String uid;

  const IluAppleMigrationRedeemDialog({
    super.key,
    required this.accentColor,
    required this.onGoCustomerCenter,
    required this.uid,
  });

  static String? _lastShownUid;

  static String _dismissedKey(String uid) =>
      'ilu_apple_migration_redeem_dismissed_$uid';

  static String _redeemedKey(String uid) => 'ilu_apple_migration_redeemed_$uid';

  /// 로그아웃 시 세션 중복 방지 가드를 초기화합니다.
  static void resetSessionGuard() {
    _lastShownUid = null;
  }

  /// 이관 완료 시 호출해 이후 재노출을 차단합니다.
  static Future<void> markRedeemed(String uid) async {
    if (uid.trim().isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_redeemedKey(uid.trim()), true);
    } catch (_) {}
  }

  /// 개발자 테스트용: 조건 검사 없이 오버레이를 즉시 미리봅니다.
  static Future<void> showPreview(BuildContext context) async {
    final user = FirebaseAuth.instance.currentUser;
    final teamColor =
        context.read<TeamProvider>().selectedTeam?.color ?? BUTTON;
    final accentColor = context.readableColor(teamColor);

    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierColor: const Color(0xFF090D18).withValues(alpha: 0.62),
      builder: (dlgCtx) => IluAppleMigrationRedeemDialog(
        accentColor: accentColor,
        uid: user?.uid ?? 'preview_dev',
        onGoCustomerCenter: () {
          showAppleMigrationRedeemDialog(context, user);
        },
      ),
    );
  }

  /// Apple 로그인 유저 중 아직 이관을 완료하지 않았고 '다시 보지 않기'를 누르지 않은 경우에만 노출
  static Future<void> maybeShow(BuildContext context) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;
      final isAppleUser = user.providerData.any(
        (info) => info.providerId == 'apple.com',
      );
      if (!isAppleUser) return;

      final uid = user.uid;
      if (_lastShownUid == uid) return;

      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(_redeemedKey(uid)) == true) return;
      if (prefs.getBool(_dismissedKey(uid)) == true) return;

      // Firestore migration_requests에서 완료 이력 확인 (실패 시 조용히 스킵)
      final completedSnap = await FirebaseFirestore.instance
          .collection('migration_requests')
          .where('toUid', isEqualTo: uid)
          .where('status', isEqualTo: 'completed')
          .limit(1)
          .get();

      if (completedSnap.docs.isNotEmpty) {
        await prefs.setBool(_redeemedKey(uid), true);
        return;
      }

      if (!context.mounted) return;
      _lastShownUid = uid;

      final teamColor =
          context.read<TeamProvider>().selectedTeam?.color ?? BUTTON;
      final accentColor = context.readableColor(teamColor);

      await showDialog<void>(
        context: context,
        barrierDismissible: true,
        barrierColor: const Color(0xFF090D18).withValues(alpha: 0.62),
        builder: (dlgCtx) => IluAppleMigrationRedeemDialog(
          accentColor: accentColor,
          uid: uid,
          onGoCustomerCenter: () {
            showAppleMigrationRedeemDialog(context, user);
          },
        ),
      );
    } catch (_) {
      // 네트워크/권한 오류 시 앱 진입을 막지 않고 조용히 패스
    }
  }

  @override
  State<IluAppleMigrationRedeemDialog> createState() =>
      _IluAppleMigrationRedeemDialogState();
}

class _IluAppleMigrationRedeemDialogState
    extends State<IluAppleMigrationRedeemDialog> {
  bool _dontShowAgain = false;

  Future<void> _close({bool openCustomerCenter = false}) async {
    if (_dontShowAgain) {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool(
          IluAppleMigrationRedeemDialog._dismissedKey(widget.uid),
          true,
        );
      } catch (_) {}
    }
    if (!mounted) return;
    Navigator.of(context).pop();
    if (openCustomerCenter) {
      widget.onGoCustomerCenter();
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = widget.accentColor;
    final ctaFg =
        ThemeData.estimateBrightnessForColor(accent) == Brightness.dark
        ? Colors.white
        : Colors.black;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 380),
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 16),
        decoration: BoxDecoration(
          color: context.cardColor,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: context.borderColor),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: context.surfaceAltColor,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'APPLE ACCOUNT',
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.7,
                      color: context.textSecondary,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => _close(),
                  style: IconButton.styleFrom(
                    backgroundColor: context.surfaceAltColor,
                    minimumSize: const Size(30, 30),
                    padding: EdgeInsets.zero,
                  ),
                  icon: Icon(
                    Icons.close_rounded,
                    size: 17,
                    color: context.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            // 구 앱(더베이스) → 새 앱(ilu) 아이콘 연결
            Container(
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                color: context.bgColor,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: context.borderColor),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildIconItem(
                    context,
                    'assets/images/applogo/app_logo.png',
                    '더베이스',
                  ),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(14, 0, 14, 16),
                    child: Icon(
                      Icons.arrow_forward_rounded,
                      size: 18,
                      color: Color(0xFF94A3B8),
                    ),
                  ),
                  _buildIconItem(
                    context,
                    'assets/images/applogo/ilu_app_icon.png',
                    'ilu',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              '기존 기록을 그대로\n불러올 수 있어요',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                height: 1.32,
                letterSpacing: -0.4,
                color: context.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '더베이스에서 Apple 로그인으로 이용하셨다면,\n이관 코드를 입력해 직관 기록과 네컷을 옮겨 보세요.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.55,
                color: context.textSecondary,
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
              decoration: BoxDecoration(
                color: context.bgColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: context.borderColor),
              ),
              child: Column(
                children: [
                  _buildStepRow(
                    context,
                    accent,
                    '01',
                    '더베이스 고객센터에서 이관 코드(ILU-XXXX) 발급',
                  ),
                  const SizedBox(height: 7),
                  _buildStepRow(
                    context,
                    accent,
                    '02',
                    '아래 버튼을 눌러 이관 코드(ILU-XXXX) 입력',
                  ),
                  const SizedBox(height: 7),
                  _buildStepRow(
                    context,
                    accent,
                    '03',
                    '이관 코드 입력하면 내 기록이 바로 복원돼요',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: () => _close(openCustomerCenter: true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: ctaFg,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  '이관 코드 입력하러 가기',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Container(height: 1, color: context.borderColor),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => _dontShowAgain = !_dontShowAgain),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Container(
                          width: 17,
                          height: 17,
                          decoration: BoxDecoration(
                            color: _dontShowAgain
                                ? context.textPrimary
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(5),
                            border: Border.all(
                              color: _dontShowAgain
                                  ? context.textPrimary
                                  : context.borderColor,
                              width: 1.5,
                            ),
                          ),
                          child: _dontShowAgain
                              ? Icon(
                                  Icons.check_rounded,
                                  size: 12,
                                  color: context.cardColor,
                                )
                              : null,
                        ),
                        const SizedBox(width: 7),
                        Text(
                          '다시 보지 않기',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: context.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => _close(),
                  style: TextButton.styleFrom(
                    foregroundColor: context.textSecondary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text(
                    '새로 시작하기',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIconItem(BuildContext context, String asset, String label) {
    return Column(
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: context.borderColor),
          ),
          clipBehavior: Clip.antiAlias,
          child: Image.asset(asset, fit: BoxFit.cover),
        ),
        const SizedBox(height: 5),
        Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w800,
            color: context.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildStepRow(
    BuildContext context,
    Color accent,
    String num,
    String text,
  ) {
    return Row(
      children: [
        Container(
          width: 20,
          height: 20,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: context.cardColor,
            borderRadius: BorderRadius.circular(7),
            border: Border.all(color: context.borderColor),
          ),
          child: Text(
            num,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w900,
              color: accent,
            ),
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: context.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
