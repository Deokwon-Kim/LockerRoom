import 'package:flutter/material.dart';
import 'package:lockerroom/provider/profile_provider.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:provider/provider.dart';

/// 프로필 사진이 없을 때 닉네임 첫 글자를 원형으로 보여주는 공통 위젯
/// - [teamColor]가 주어지면 해당 구단 컬러를 텍스트 색상으로, 12% 틴트를 배경으로 사용
/// - [teamColor]가 없고 [userId]가 주어지면 `ProfileProvider.userTeams`에서 자동으로 구단 컬러를 조회
class IluInitialAvatar extends StatelessWidget {
  final String name;
  final double? size;
  final double? fontSize;
  final Color? teamColor;
  final String? userId;

  const IluInitialAvatar({
    super.key,
    required this.name,
    this.size,
    this.fontSize,
    this.teamColor,
    this.userId,
  });

  static const List<({Color bg, Color fg})> _palettes = [
    (bg: Color(0xFFE2E8F0), fg: Color(0xFF1E293B)),
    (bg: Color(0xFFDBEAFE), fg: Color(0xFF1E40AF)),
    (bg: Color(0xFFE0F2FE), fg: Color(0xFF075985)),
    (bg: Color(0xFFEDE9FE), fg: Color(0xFF5B21B6)),
    (bg: Color(0xFFDCFCE7), fg: Color(0xFF166534)),
    (bg: Color(0xFFFCE7F3), fg: Color(0xFF9D174D)),
  ];

  static ({Color bg, Color fg}) paletteFor(String seed, {Color? teamColor}) {
    if (teamColor != null) {
      return (
        bg: teamColor.withValues(alpha: 0.12),
        fg: teamColor,
      );
    }
    final trimmed = seed.trim();
    final code = trimmed.isEmpty ? 0 : trimmed.codeUnitAt(0);
    return _palettes[code % _palettes.length];
  }

  static String initialFor(String rawName) {
    final trimmed = rawName.trim();
    if (trimmed.isEmpty) return '?';
    return trimmed.characters.first.toUpperCase();
  }

  Color? _resolveTeamColor(BuildContext context) {
    if (teamColor != null) return teamColor;
    final uid = userId?.trim() ?? '';
    if (uid.isEmpty) return null;
    try {
      final profileProvider = context.read<ProfileProvider>();
      profileProvider.subscribeUserProfile(uid);
      final teamName =
          context.select<ProfileProvider, String?>(
            (p) => p.userTeams[uid],
          )?.trim() ??
          '';
      if (teamName.isEmpty) return null;
      return context.read<TeamProvider>().findTeamByName(teamName)?.color;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final resolvedTeamColor = _resolveTeamColor(context);
    final palette = paletteFor(name, teamColor: resolvedTeamColor);
    final initial = initialFor(name);
    final resolvedSize = size ?? 40;
    final resolvedFontSize = fontSize ?? (resolvedSize * 0.40).clamp(10.0, 34.0);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: palette.bg,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: TextStyle(
          fontSize: resolvedFontSize,
          fontWeight: FontWeight.w800,
          color: palette.fg,
          height: 1.0,
        ),
      ),
    );
  }
}
