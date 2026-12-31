import 'package:flutter/material.dart';

/// DIY 프레임 상단 `inning film` 로고 위치
enum DiyLogoPosition {
  topLeft('좌상단'),
  topCenter('중앙상단'),
  topRight('우상단'),
  bottomCenter('하단 중앙'),
  hidden('숨김');

  final String label;
  const DiyLogoPosition(this.label);
}

/// DIY 커스텀 말풍선 스타일 (컬러는 흰색 배경 / 블랙 잉크 고정)
enum DiyBubbleStyle {
  oval('타원 코믹'),
  pill('라운드 캡슐'),
  tag('사각 태그');

  final String label;
  const DiyBubbleStyle(this.label);
}

/// DIY 프레임 위 드래그 가능한 스티커/배지 레이어
class DiyStickerItem {
  final String id;
  final String? assetPath; // 컬러 치비 손그림 PNG 경로
  final String? badgeText; // 텍스트 배지 문구
  final Offset offset;

  const DiyStickerItem({
    required this.id,
    this.assetPath,
    this.badgeText,
    this.offset = const Offset(120, 140),
  });

  DiyStickerItem copyWith({Offset? offset}) => DiyStickerItem(
    id: id,
    assetPath: assetPath,
    badgeText: badgeText,
    offset: offset ?? this.offset,
  );
}

/// DIY 프레임 위 드래그 가능한 화이트 고정 커스텀 말풍선
class DiyBubbleItem {
  final String id;
  final String text;
  final DiyBubbleStyle style;
  final double scale;
  final Offset offset;

  const DiyBubbleItem({
    required this.id,
    required this.text,
    this.style = DiyBubbleStyle.oval,
    this.scale = 1.0,
    this.offset = const Offset(48, 152),
  });

  DiyBubbleItem copyWith({
    String? text,
    DiyBubbleStyle? style,
    double? scale,
    Offset? offset,
  }) => DiyBubbleItem(
    id: id,
    text: text ?? this.text,
    style: style ?? this.style,
    scale: scale ?? this.scale,
    offset: offset ?? this.offset,
  );
}

/// DIY 솔리드 큐레이션 배경 컬러 16종 (그라데이션·파스텔 배제)
const List<Color> kDiySolidPalette = [
  Color(0xFFFFFFFF),
  Color(0xFFF5F2EB),
  Color(0xFFE5E5E2),
  Color(0xFFEDE6D9),
  Color(0xFF111318),
  Color(0xFF27272A),
  Color(0xFF141E30),
  Color(0xFF1E3A5F),
  Color(0xFF17332A),
  Color(0xFF4A1926),
  Color(0xFF3B2F2F),
  Color(0xFF7F1D1D),
  Color(0xFF074CA1),
  Color(0xFF9E0E31),
  Color(0xFFB45309),
  Color(0xFF3F4E2E),
];

/// DIY 컬러 치비 손그림 캐릭터 스티커 4종
const List<({String label, String asset})> kDiyChibiStickers = [
  (label: '타자', asset: 'assets/images/four_cut_doodles/doodle_batter.png'),
  (label: '오열', asset: 'assets/images/four_cut_doodles/doodle_cry.png'),
  (label: '티켓', asset: 'assets/images/four_cut_doodles/doodle_cheer.png'),
  (label: '지침', asset: 'assets/images/four_cut_doodles/doodle_tired.png'),
];

/// DIY 텍스트 배지 스티커
const List<String> kDiyBadgeStickers = ['WIN', '승요 인증', '직관 성공', '2027', 'MVP'];
