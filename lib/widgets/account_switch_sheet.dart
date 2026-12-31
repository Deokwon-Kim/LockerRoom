import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/page/login/social_login_page.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:lockerroom/services/account_switch_service.dart';
import 'package:lockerroom/widgets/ilu_user_avatar.dart';
import 'package:lockerroom/widgets/liquid_glass_ui.dart';
import 'package:provider/provider.dart';

Future<void> showAccountSwitchSheet(
  BuildContext context, {
  void Function(SavedSwitchAccount account)? onSelectAccount,
  void Function(SavedSwitchAccount account)? onSwitched,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0xFF0D1526).withValues(alpha: 0.48),
    builder: (_) => _AccountSwitchSheet(
      onSelectAccount: onSelectAccount,
      onSwitched: onSwitched,
    ),
  );
}

class _AccountSwitchSheet extends StatefulWidget {
  final void Function(SavedSwitchAccount account)? onSelectAccount;
  final void Function(SavedSwitchAccount account)? onSwitched;

  const _AccountSwitchSheet({this.onSelectAccount, this.onSwitched});

  @override
  State<_AccountSwitchSheet> createState() => _AccountSwitchSheetState();
}

class _AccountSwitchSheetState extends State<_AccountSwitchSheet> {
  List<SavedSwitchAccount> _accounts = [];
  bool _isLoading = true;
  String? _switchingUid;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await AccountSwitchService.instance.syncCurrentAccount();
    final list = await AccountSwitchService.instance.loadSavedAccounts();
    if (!mounted) return;
    setState(() {
      _accounts = list;
      _isLoading = false;
    });
  }

  Future<void> _onSelectAccount(SavedSwitchAccount account) async {
    final currentUid = FirebaseAuth.instance.currentUser?.uid;
    if (account.uid == currentUid || _switchingUid != null) {
      Navigator.of(context).pop();
      return;
    }

    // 부모(BottomTabBar)에서 즉시 듀얼 슬라이드 전환 콜백을 제공한 경우: 시트를 바로 닫고 0ms 전환 시작
    if (widget.onSelectAccount != null) {
      Navigator.of(context).pop();
      widget.onSelectAccount!(account);
      return;
    }

    setState(() => _switchingUid = account.uid);
    try {
      await AccountSwitchService.instance.switchToAccount(context, account);
      HapticFeedback.mediumImpact();
      if (!mounted) return;
      Navigator.of(context).pop();
      widget.onSwitched?.call(account);
    } catch (e) {
      if (!mounted) return;
      LiquidGlassToast.show(
        context,
        e.toString().replaceAll('Exception:', '').trim(),
        type: LiquidGlassToastType.error,
        duration: const Duration(seconds: 3),
      );
      await _load();
    } finally {
      if (mounted) setState(() => _switchingUid = null);
    }
  }

  Future<void> _onRemoveAccount(SavedSwitchAccount account) async {
    final currentUid = FirebaseAuth.instance.currentUser?.uid;
    if (account.uid == currentUid) return;
    await AccountSwitchService.instance.removeAccountFromDevice(account.uid);
    await _load();
  }

  void _onAddAccount() {
    Navigator.of(context).pop();
    Navigator.of(context).push(
      MaterialPageRoute(
        settings: const RouteSettings(name: '계정_추가_로그인'),
        builder: (_) => const SocialLoginPage(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final surface = isDark ? const Color(0xFF162138) : Colors.white;
    final bg = isDark ? const Color(0xFF0B1120) : const Color(0xFFF4F5F8);
    final surfaceAlt = isDark
        ? const Color(0xFF1F2D4A)
        : const Color(0xFFF1F5F9);
    final border = isDark ? const Color(0xFF2A3A5C) : const Color(0xFFE2E8F0);
    final ink = isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0D1526);
    final sub = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final muted = isDark ? const Color(0xFF64748B) : const Color(0xFF94A3B8);
    final currentUid = FirebaseAuth.instance.currentUser?.uid;
    final activeAccent =
        isDark
            ? const Color(0xFFF8FAFC)
            : (context.watch<TeamProvider>().selectedTeam?.color ??
                  const Color(0xFF131230));

    return Container(
      decoration: BoxDecoration(
        color: surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: border,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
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
                              TextSpan(text: ' ACCOUNTS'),
                            ],
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '계정 전환',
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
                        width: 32,
                        height: 32,
                        child: Icon(Icons.close_rounded, size: 18, color: sub),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 28),
                  child: Center(
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  ),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 340),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: _accounts.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final account = _accounts[index];
                      final isActive = account.uid == currentUid;
                      final isSwitching = _switchingUid == account.uid;
                      final hasPhoto =
                          account.profileImage != null &&
                          account.profileImage!.trim().isNotEmpty;
                      final metaText = [
                        if (account.teamName != null &&
                            account.teamName!.isNotEmpty)
                          account.teamName!,
                        account.providerLabel,
                      ].join(' · ');

                      return Material(
                        color: isActive ? bg : surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(
                            color: isActive ? activeAccent : border,
                            width: isActive ? 1.8 : 1,
                          ),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => _onSelectAccount(account),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: isActive ? activeAccent : border,
                                      width: isActive ? 2 : 1,
                                    ),
                                  ),
                                  child: ClipOval(
                                    child: hasPhoto
                                        ? CachedNetworkImage(
                                            imageUrl: account.profileImage!,
                                            width: 44,
                                            height: 44,
                                            fit: BoxFit.cover,
                                            memCacheWidth: 140,
                                            fadeInDuration: Duration.zero,
                                            fadeOutDuration: Duration.zero,
                                            placeholder: (_, _) =>
                                                IluInitialAvatar(
                                                  name: account.nickname,
                                                  size: 44,
                                                  userId: account.uid,
                                                ),
                                            errorWidget: (_, _, _) =>
                                                IluInitialAvatar(
                                                  name: account.nickname,
                                                  size: 44,
                                                  userId: account.uid,
                                                ),
                                          )
                                        : IluInitialAvatar(
                                            name: account.nickname,
                                            size: 44,
                                            userId: account.uid,
                                          ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        account.nickname,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800,
                                          color: ink,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        metaText,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: sub,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (isSwitching)
                                  const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                else if (isActive)
                                  Container(
                                    width: 24,
                                    height: 24,
                                    decoration: BoxDecoration(
                                      color: activeAccent,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.check_rounded,
                                      size: 15,
                                      color: isDark
                                          ? const Color(0xFF0D1526)
                                          : Colors.white,
                                    ),
                                  )
                                else
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    tooltip: '이 기기에서 제거',
                                    onPressed: () => _onRemoveAccount(account),
                                    icon: Icon(
                                      Icons.remove_circle_outline_rounded,
                                      size: 20,
                                      color: muted,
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
              const SizedBox(height: 14),
              Material(
                color: surfaceAlt,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: border),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: _onAddAccount,
                  child: SizedBox(
                    height: 48,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_rounded, size: 19, color: ink),
                        const SizedBox(width: 6),
                        Text(
                          '다른 계정 추가하기',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
