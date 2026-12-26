import 'package:flutter/material.dart';

/// 프로필 사진이 없을 때 닉네임 첫 글자를 소프트 파스텔 원형으로 보여주는 공통 위젯
class IluInitialAvatar extends StatelessWidget {
  final String name;
  final double? size;
  final double? fontSize;

  const IluInitialAvatar({
    super.key,
    required this.name,
    this.size,
    this.fontSize,
  });

  static const List<({Color bg, Color fg})> _palettes = [
    (bg: Color(0xFFE2E8F0), fg: Color(0xFF1E293B)),
    (bg: Color(0xFFDBEAFE), fg: Color(0xFF1E40AF)),
    (bg: Color(0xFFE0F2FE), fg: Color(0xFF075985)),
    (bg: Color(0xFFEDE9FE), fg: Color(0xFF5B21B6)),
    (bg: Color(0xFFDCFCE7), fg: Color(0xFF166534)),
    (bg: Color(0xFFFCE7F3), fg: Color(0xFF9D174D)),
  ];

  static ({Color bg, Color fg}) paletteFor(String seed) {
    final trimmed = seed.trim();
    final code = trimmed.isEmpty ? 0 : trimmed.codeUnitAt(0);
    return _palettes[code % _palettes.length];
  }

  static String initialFor(String rawName) {
    final trimmed = rawName.trim();
    if (trimmed.isEmpty) return '?';
    return trimmed.characters.first.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final palette = paletteFor(name);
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
