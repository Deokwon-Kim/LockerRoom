import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lockerroom/const/color.dart';
import 'package:lockerroom/model/user_model.dart';
import 'package:lockerroom/page/my_post/mypost.dart';
import 'package:lockerroom/page/alert/confirm_diallog.dart';
import 'package:lockerroom/page/follow/follow_list_page.dart';
import 'package:lockerroom/provider/feed_provider.dart';
import 'package:lockerroom/provider/follow_provider.dart';
import 'package:lockerroom/provider/profile_provider.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:lockerroom/provider/user_provider.dart';
import 'package:lockerroom/page/myPage/quiz_trophy_page.dart';
import 'package:lockerroom/widgets/ilu_user_avatar.dart';
import 'package:provider/provider.dart';
import 'package:lockerroom/widgets/liquid_glass_ui.dart';

class Mypage extends StatefulWidget {
  final String userId;
  final UserModel? user;
  const Mypage({super.key, required this.userId, this.user});

  @override
  State<Mypage> createState() => _MypageState();
}

class _MypageState extends State<Mypage> {
  @override
  void initState() {
    super.initState();
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      // 프로필 이미지 로드
      Future.microtask(() async {
        if (!mounted) return;
        await context.read<ProfileProvider>().loadProfileImage(user.uid);
        if (!mounted) return;
        await context.read<TeamProvider>().loadTeam(user.uid);
        if (!mounted) return;
        await context.read<UserProvider>().loadNickname();
      });
    }
  }

  void _showProfileImageOptions(
    BuildContext context,
    ProfileProvider profileProvider,
    User? user,
  ) {
    final rootContext = this.context;
    final selectedTeam = rootContext.read<TeamProvider>().selectedTeam;
    final teamColor = selectedTeam?.color ?? const Color(0xFF131230);
    final userProvider = rootContext.read<UserProvider>();
    final displayName =
        (userProvider.nickname ?? userProvider.currentUser?.displayName ?? '사용자')
            .trim();
    final safeName = displayName.isEmpty ? '사용자' : displayName;

    showModalBottomSheet(
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0xFF0D1526).withValues(alpha: 0.48),
      context: context,
      builder: (BuildContext sheetContext) {
        return Consumer<ProfileProvider>(
          builder: (context, provider, child) {
            final isDark = context.isDarkMode;
            final surface = isDark ? const Color(0xFF162138) : Colors.white;
            final bg = isDark ? const Color(0xFF0B1120) : const Color(0xFFF4F5F8);
            final surfaceAlt = isDark
                ? const Color(0xFF1F2D4A)
                : const Color(0xFFF1F5F9);
            final border = isDark
                ? const Color(0xFF2A3A5C)
                : const Color(0xFFE2E8F0);
            final fg = isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0D1526);
            final sub = isDark
                ? const Color(0xFF94A3B8)
                : const Color(0xFF64748B);
            final muted = isDark
                ? const Color(0xFF64748B)
                : const Color(0xFF94A3B8);
            final danger = isDark
                ? const Color(0xFFF87171)
                : const Color(0xFFDC2626);
            final dangerBorder = isDark
                ? const Color(0xFF7F1D1D)
                : const Color(0xFFFECACA);
            final dangerBg = isDark ? const Color(0xFF1A1423) : Colors.white;

            final imageUrl = provider.imageUrl?.trim() ?? '';
            final hasPhoto = imageUrl.isNotEmpty;
            final accentOnDark =
                teamColor.computeLuminance() < 0.08 && isDark
                    ? const Color(0xFF334155)
                    : teamColor;

            return Container(
              decoration: BoxDecoration(
                color: surface,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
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
                      // 상단 드래그 핸들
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
                      // 헤더
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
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
                                      TextSpan(text: ' PROFILE'),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '프로필 사진 편집',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.4,
                                    color: fg,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Material(
                            color: surfaceAlt,
                            shape: CircleBorder(
                              side: BorderSide(color: border),
                            ),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: () => Navigator.pop(sheetContext),
                              child: SizedBox(
                                width: 32,
                                height: 32,
                                child: Icon(
                                  Icons.close_rounded,
                                  size: 18,
                                  color: sub,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // 프로필 미리보기 카드
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: bg,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: border),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 64,
                              height: 64,
                              padding: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: surface,
                                border: Border.all(
                                  color: accentOnDark,
                                  width: 2,
                                ),
                              ),
                              child: ClipOval(
                                child: hasPhoto
                                    ? Image.network(
                                        imageUrl,
                                        width: 56,
                                        height: 56,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, _, _) => Container(
                                          color: accentOnDark,
                                          alignment: Alignment.center,
                                          child: Text(
                                            IluInitialAvatar.initialFor(
                                              safeName,
                                            ),
                                            style: const TextStyle(
                                              fontSize: 20,
                                              fontWeight: FontWeight.w900,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                      )
                                    : Container(
                                        color: accentOnDark,
                                        alignment: Alignment.center,
                                        child: Text(
                                          IluInitialAvatar.initialFor(safeName),
                                          style: const TextStyle(
                                            fontSize: 20,
                                            fontWeight: FontWeight.w900,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    safeName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w800,
                                      color: fg,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    hasPhoto
                                        ? '원형 프레임에 원본 비율 그대로 깔끔하게 담겨요'
                                        : '나만의 직관·유니폼 사진으로 프로필을 꾸며보세요',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      height: 1.38,
                                      color: sub,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? const Color(0xFF334155)
                                    : const Color(0xFF0D1526),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text(
                                '1:1',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      // 메인 액션: 앨범에서 사진 선택
                      Material(
                        color: accentOnDark,
                        borderRadius: BorderRadius.circular(16),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () async {
                            Navigator.pop(sheetContext);
                            try {
                              await provider.pickImage();
                              if (user != null && provider.image != null) {
                                await provider.uploadImage(user.uid);
                                if (!mounted) return;
                                LiquidGlassToast.show(
                                  this.context,
                                  '프로필 사진을 업로드했습니다',
                                  type: LiquidGlassToastType.success,
                                  duration: const Duration(seconds: 2),
                                );
                              }
                            } catch (e) {
                              if (!mounted) return;
                              LiquidGlassToast.show(
                                this.context,
                                '업로드 실패: $e',
                                type: LiquidGlassToastType.error,
                                duration: const Duration(seconds: 2),
                              );
                            }
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 15,
                              vertical: 14,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(
                                    Icons.photo_library_outlined,
                                    size: 20,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(width: 13),
                                const Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '앨범에서 사진 선택',
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: -0.2,
                                          color: Colors.white,
                                        ),
                                      ),
                                      SizedBox(height: 2),
                                      Text(
                                        '유니폼·직관 사진으로 프로필 꾸미기',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                          color: Colors.white70,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(
                                  Icons.chevron_right_rounded,
                                  size: 22,
                                  color: Colors.white70,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      // 위험 액션: 현재 사진 삭제 (사진이 있을 때만 표시)
                      if (hasPhoto) ...[
                        const SizedBox(height: 10),
                        Material(
                          color: dangerBg,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(color: dangerBorder),
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () {
                              Navigator.pop(sheetContext);
                              if (!mounted) return;
                              showDialog(
                                context: rootContext,
                                builder: (BuildContext dialogContext) {
                                  return ConfirmationDialog(
                                    title: '프로필 사진 삭제',
                                    content: '프로필 사진을 삭제하시겠습니까?',
                                    cancelText: '취소',
                                    confirmText: '삭제',
                                    confirmColor: const Color(0xFFDC2626),
                                    onConfirm: () async {
                                      try {
                                        await provider.deleteProfileImage(
                                          user!.uid,
                                        );
                                        if (!mounted) return;
                                        LiquidGlassToast.show(
                                          this.context,
                                          '프로필 사진을 삭제했습니다',
                                          type: LiquidGlassToastType.success,
                                          duration: const Duration(seconds: 2),
                                        );
                                      } catch (e) {
                                        if (!mounted) return;
                                        LiquidGlassToast.show(
                                          this.context,
                                          '삭제 실패: $e',
                                          type: LiquidGlassToastType.error,
                                          duration: const Duration(seconds: 2),
                                        );
                                      }
                                    },
                                  );
                                },
                              );
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 15,
                                vertical: 14,
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFDC2626),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Icon(
                                      Icons.delete_outline_rounded,
                                      size: 20,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(width: 13),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '현재 사진 삭제',
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: -0.2,
                                            color: danger,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '기본 이니셜 프로필로 돌아가요',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w500,
                                            color: danger.withValues(
                                              alpha: 0.82,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    Icons.chevron_right_rounded,
                                    size: 22,
                                    color: danger.withValues(alpha: 0.82),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      // 닫기 버튼
                      Material(
                        color: surfaceAlt,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(color: border),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => Navigator.pop(sheetContext),
                          child: SizedBox(
                            height: 48,
                            child: Center(
                              child: Text(
                                '닫기',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: fg,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final profileProvider = Provider.of<ProfileProvider>(context);
    final userProvider = Provider.of<UserProvider>(context);
    final userName =
        userProvider.nickname ?? userProvider.currentUser?.displayName ?? '사용자';
    final selectedTeam = Provider.of<TeamProvider>(context).selectedTeam;
    final teamColor = selectedTeam?.color ?? BUTTON;
    final user = FirebaseAuth.instance.currentUser;
    final fp = context.watch<FollowProvider>();

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: context.bgColor,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          backgroundColor: context.bgColor,
          scrolledUnderElevation: 0,
          centerTitle: false,
          title: Row(
            children: [
              Text(
                '내 정보',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: context.textPrimary,
                  letterSpacing: -0.4,
                ),
              ),
              if (selectedTeam != null) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: teamColor,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: teamColor.withValues(alpha: 0.25),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    selectedTeam.name,
                    style: const TextStyle(
                      fontSize: 11,
                      color: WHITE,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ],
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: InkWell(
                  onTap: () {
                    Navigator.pushNamed(context, '환경설정');
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: context.cardColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: context.borderColor),
                      boxShadow: [
                        BoxShadow(
                          color: BLACK.withValues(alpha: 0.03),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.menu_rounded,
                      color:
                          (context.isDarkMode &&
                              teamColor.computeLuminance() < 0.22)
                          ? ACCENT_CORAL
                          : teamColor,
                      size: 20,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        body: Column(
          children: [
            // 프로필 히어로 라운지 카드
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: context.cardColor,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: context.borderColor),
                  boxShadow: [
                    BoxShadow(
                      color: BLACK.withValues(alpha: 0.04),
                      blurRadius: 16,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // 프로필 아바타 + 편집 뱃지
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: teamColor.withValues(alpha: 0.3),
                                  width: 2.2,
                                ),
                              ),
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  CircleAvatar(
                                    backgroundColor: GRAYSCALE_LABEL_100,
                                    radius: 38,
                                    backgroundImage:
                                        profileProvider.image != null
                                        ? FileImage(profileProvider.image!)
                                        : (profileProvider.imageUrl != null
                                              ? NetworkImage(
                                                  profileProvider.imageUrl!,
                                                )
                                              : null),
                                    child:
                                        (profileProvider.image == null &&
                                            profileProvider.imageUrl == null)
                                        ? IluInitialAvatar(
                                            name: userProvider.nickname ?? '',
                                            size: 76,
                                            userId: widget.userId,
                                          )
                                        : null,
                                  ),
                                  if (profileProvider.isUploading)
                                    Container(
                                      width: 76,
                                      height: 76,
                                      decoration: BoxDecoration(
                                        color: Colors.black.withAlpha(153),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          SizedBox(
                                            width: 24,
                                            height: 24,
                                            child: CircularProgressIndicator(
                                              value: profileProvider
                                                  .uploadProgress,
                                              color: teamColor,
                                              strokeWidth: 2.5,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            '${(profileProvider.uploadProgress * 100).toInt()}%',
                                            style: const TextStyle(
                                              color: WHITE,
                                              fontSize: 10,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            Positioned(
                              bottom: 0,
                              right: 0,
                              child: GestureDetector(
                                onTap: profileProvider.isUploading
                                    ? null
                                    : () => _showProfileImageOptions(
                                        context,
                                        profileProvider,
                                        user,
                                      ),
                                child: Container(
                                  width: 28,
                                  height: 28,
                                  decoration: BoxDecoration(
                                    color: profileProvider.isUploading
                                        ? GRAYSCALE_LABEL_400
                                        : GRAYSCALE_LABEL_950,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: WHITE, width: 2),
                                    boxShadow: [
                                      BoxShadow(
                                        color: BLACK.withValues(alpha: 0.15),
                                        blurRadius: 4,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.edit_rounded,
                                    size: 14,
                                    color: WHITE,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 16),
                        // 닉네임, 이름, 퀵 액션 버튼
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      userName,
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w800,
                                        color: context.textPrimary,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2.5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: context
                                          .readableColor(teamColor)
                                          .withValues(alpha: 0.16),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      selectedTeam != null
                                          ? '${selectedTeam.name} 직관러'
                                          : 'KBO 직관러',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        color: context.readableColor(teamColor),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Consumer<UserProvider>(
                                builder: (context, userProvider, child) {
                                  final realName =
                                      userProvider.name ??
                                      widget.user?.name ??
                                      '';
                                  final stadiumName =
                                      selectedTeam?.stadium ?? 'ILU 라운지';
                                  return Text(
                                    realName.isNotEmpty
                                        ? '$realName · $stadiumName'
                                        : stadiumName,
                                    style: const TextStyle(
                                      color: GRAYSCALE_LABEL_500,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  );
                                },
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  InkWell(
                                    onTap: profileProvider.isUploading
                                        ? null
                                        : () => _showProfileImageOptions(
                                            context,
                                            profileProvider,
                                            user,
                                          ),
                                    borderRadius: BorderRadius.circular(10),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 11,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: context.surfaceAltColor,
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: context.borderColor,
                                        ),
                                      ),
                                      child: Text(
                                        '프로필 사진 변경',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: context.textPrimary,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  InkWell(
                                    onTap: () {
                                      Navigator.pushNamed(context, '환경설정');
                                    },
                                    borderRadius: BorderRadius.circular(10),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 11,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: teamColor,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: const Text(
                                        '환경설정',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          color: WHITE,
                                        ),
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

                    const SizedBox(height: 16),

                    // 정돈된 3열 스탯 박스 (게시물 | 팔로워 | 팔로잉)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 12,
                        horizontal: 8,
                      ),
                      decoration: BoxDecoration(
                        color: context.surfaceAltColor,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: context.borderColor),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: StreamBuilder<int>(
                              stream: context
                                  .read<FeedProvider>()
                                  .listenUserPostCount(widget.userId),
                              builder: (context, snapshot) {
                                final count = snapshot.data ?? 0;
                                return _buildStatColumn(
                                  count: count,
                                  label: '게시물',
                                );
                              },
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 28,
                            color: GRAYSCALE_LABEL_200,
                          ),
                          Expanded(
                            child: StreamBuilder<int>(
                              stream: fp.getFollowersCountStream(widget.userId),
                              builder: (context, snapshot) {
                                final count = snapshot.data ?? 0;
                                return GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        settings: const RouteSettings(name: '팔로우_목록'),
                                        builder: (context) => FollowListPage(
                                          userId: widget.userId,
                                          initialIndex: 0,
                                        ),
                                      ),
                                    );
                                  },
                                  child: _buildStatColumn(
                                    count: count,
                                    label: '팔로워',
                                  ),
                                );
                              },
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 28,
                            color: GRAYSCALE_LABEL_200,
                          ),
                          Expanded(
                            child: StreamBuilder<int>(
                              stream: fp.getFollowCountStream(widget.userId),
                              builder: (context, snapshot) {
                                final count = snapshot.data ?? 0;
                                return GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        settings: const RouteSettings(name: '팔로우_목록'),
                                        builder: (context) => FollowListPage(
                                          userId: widget.userId,
                                          initialIndex: 1,
                                        ),
                                      ),
                                    );
                                  },
                                  child: _buildStatColumn(
                                    count: count,
                                    label: '팔로잉',
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // 세그먼트 캡슐 탭바 (게시글 / 트로피)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                height: 46,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: context.cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: context.borderColor),
                  boxShadow: [
                    BoxShadow(
                      color: BLACK.withValues(alpha: 0.03),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: TabBar(
                  indicator: BoxDecoration(
                    color: teamColor,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: teamColor.withValues(alpha: 0.25),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  indicatorSize: TabBarIndicatorSize.tab,
                  dividerColor: Colors.transparent,
                  labelColor: WHITE,
                  unselectedLabelColor: GRAYSCALE_LABEL_500,
                  labelStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                  unselectedLabelStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                  tabs: const [
                    Tab(text: '내 게시글'),
                    Tab(text: '트로피'),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 8),

            // 탭 컨텐츠 뷰
            Expanded(
              child: TabBarView(
                children: [
                  const MypostPage(),
                  QuizTrophyPage(userId: widget.userId),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatColumn({required int count, required String label}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$count',
          style: GoogleFonts.bebasNeue(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: context.textPrimary,
            height: 1.0,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: GRAYSCALE_LABEL_500,
          ),
        ),
      ],
    );
  }
}
