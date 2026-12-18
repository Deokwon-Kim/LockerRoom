import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

enum DakkuLayerType { quote, food, tape }

enum DakkuQuoteShape { rect, oval, heart, redPill }

class DakkuPresetItem {
  final String id;
  final DakkuLayerType type;
  final String label;
  final String? emoji;
  final String? stadiumTag;
  final DakkuQuoteShape quoteShape;
  final int primaryColorValue;
  final int secondaryColorValue;
  final bool isPro;

  const DakkuPresetItem({
    required this.id,
    required this.type,
    required this.label,
    this.emoji,
    this.stadiumTag,
    this.quoteShape = DakkuQuoteShape.rect,
    this.primaryColorValue = 0xFF1E293B,
    this.secondaryColorValue = 0xFFFFFFFF,
    this.isPro = false,
  });
}

class DakkuStickerCatalog {
  static const List<DakkuPresetItem> quotes = [
    DakkuPresetItem(
      id: 'q_promise8',
      type: DakkuLayerType.quote,
      label: '약속의 8회',
      quoteShape: DakkuQuoteShape.rect,
    ),
    DakkuPresetItem(
      id: 'q_miracle9',
      type: DakkuLayerType.quote,
      label: '기적의 9회',
      quoteShape: DakkuQuoteShape.rect,
    ),
    DakkuPresetItem(
      id: 'q_win_fairy',
      type: DakkuLayerType.quote,
      label: '오늘의\n승리요정',
      quoteShape: DakkuQuoteShape.heart,
      primaryColorValue: 0xFFDC2626,
    ),
    DakkuPresetItem(
      id: 'q_lose_fairy',
      type: DakkuLayerType.quote,
      label: '패요도\n요정이다',
      quoteShape: DakkuQuoteShape.redPill,
      primaryColorValue: 0xFFDC2626,
      isPro: true,
    ),
    DakkuPresetItem(
      id: 'q_walk_sin',
      type: DakkuLayerType.quote,
      label: '볼넷은 죄다',
      quoteShape: DakkuQuoteShape.rect,
      isPro: true,
    ),
    DakkuPresetItem(
      id: 'q_lob',
      type: DakkuLayerType.quote,
      label: '잔루 맛집',
      quoteShape: DakkuQuoteShape.rect,
      isPro: true,
    ),
    DakkuPresetItem(
      id: 'q_9th_2out',
      type: DakkuLayerType.quote,
      label: '야구는 9회말\n2아웃부터',
      quoteShape: DakkuQuoteShape.rect,
    ),
    DakkuPresetItem(
      id: 'q_cant_quit',
      type: DakkuLayerType.quote,
      label: '이래서 내가\n야구를 못 끊어',
      quoteShape: DakkuQuoteShape.oval,
      isPro: true,
    ),
    DakkuPresetItem(
      id: 'q_new_uni',
      type: DakkuLayerType.quote,
      label: 'New\n유니폼 장만',
      quoteShape: DakkuQuoteShape.oval,
      isPro: true,
    ),
    DakkuPresetItem(
      id: 'q_rain',
      type: DakkuLayerType.quote,
      label: '우천취소 🌧️',
      quoteShape: DakkuQuoteShape.rect,
    ),
    DakkuPresetItem(
      id: 'q_checkin',
      type: DakkuLayerType.quote,
      label: '출석체크 ☑',
      quoteShape: DakkuQuoteShape.rect,
    ),
    DakkuPresetItem(
      id: 'q_plz_hr',
      type: DakkuLayerType.quote,
      label: '🙏 Plz 홈런',
      quoteShape: DakkuQuoteShape.rect,
    ),
    DakkuPresetItem(
      id: 'q_im_here',
      type: DakkuLayerType.quote,
      label: '내가 왔다!',
      quoteShape: DakkuQuoteShape.rect,
      isPro: true,
    ),
  ];

  static const List<DakkuPresetItem> foods = [
    DakkuPresetItem(
      id: 'f_chimaek',
      type: DakkuLayerType.food,
      label: '치맥',
      emoji: '🍗🍺',
      stadiumTag: '공통',
    ),
    DakkuPresetItem(
      id: 'f_win_food',
      type: DakkuLayerType.food,
      label: '오늘의 승리음식',
      emoji: '🍴',
      stadiumTag: '공통',
    ),
    DakkuPresetItem(
      id: 'f_hotdog',
      type: DakkuLayerType.food,
      label: '핫도그',
      emoji: '🌭',
      stadiumTag: '공통',
    ),
    DakkuPresetItem(
      id: 'f_jamsil_noodle',
      type: DakkuLayerType.food,
      label: '잠실 김치말이국수',
      emoji: '🍜',
      stadiumTag: '잠실',
      isPro: true,
    ),
    DakkuPresetItem(
      id: 'f_jamsil_oneshot',
      type: DakkuLayerType.food,
      label: '잠실 원샷치킨',
      emoji: '🍗',
      stadiumTag: '잠실',
    ),
    DakkuPresetItem(
      id: 'f_jamsil_yukhoe',
      type: DakkuLayerType.food,
      label: '잠실 육회물회컵',
      emoji: '🥩',
      stadiumTag: '잠실',
      isPro: true,
    ),
    DakkuPresetItem(
      id: 'f_jamsil_waffle',
      type: DakkuLayerType.food,
      label: '잠실 와팡',
      emoji: '🧇',
      stadiumTag: '잠실',
      isPro: true,
    ),
    DakkuPresetItem(
      id: 'f_munhak_shrimp',
      type: DakkuLayerType.food,
      label: '문학 크림새우',
      emoji: '🍤',
      stadiumTag: '문학',
      isPro: true,
    ),
    DakkuPresetItem(
      id: 'f_munhak_yuzu',
      type: DakkuLayerType.food,
      label: '달빛유자 슬러시',
      emoji: '🍋',
      stadiumTag: '문학',
      isPro: true,
    ),
    DakkuPresetItem(
      id: 'f_munhak_sbux',
      type: DakkuLayerType.food,
      label: '랜더스 스벅',
      emoji: '🥤',
      stadiumTag: '문학',
      isPro: true,
    ),
    DakkuPresetItem(
      id: 'f_suwon_boyoung',
      type: DakkuLayerType.food,
      label: '수원 보영만두·쫄면',
      emoji: '🥟',
      stadiumTag: '수원',
      isPro: true,
    ),
    DakkuPresetItem(
      id: 'f_suwon_jinmi',
      type: DakkuLayerType.food,
      label: '수원 진미통닭',
      emoji: '🍗',
      stadiumTag: '수원',
      isPro: true,
    ),
    DakkuPresetItem(
      id: 'f_gocheok_shrimp',
      type: DakkuLayerType.food,
      label: '고척 크림새우',
      emoji: '🍤',
      stadiumTag: '고척',
      isPro: true,
    ),
    DakkuPresetItem(
      id: 'f_gocheok_tako',
      type: DakkuLayerType.food,
      label: '고척 타코비',
      emoji: '🐙',
      stadiumTag: '고척',
    ),
    DakkuPresetItem(
      id: 'f_daejeon_tteok',
      type: DakkuLayerType.food,
      label: '대전 농심가락 떡볶이',
      emoji: '🌶️',
      stadiumTag: '대전',
      isPro: true,
    ),
    DakkuPresetItem(
      id: 'f_daegu_mandu',
      type: DakkuLayerType.food,
      label: '대구 납작만두·어묵',
      emoji: '🍢',
      stadiumTag: '대구',
      isPro: true,
    ),
    DakkuPresetItem(
      id: 'f_gwangju_bk',
      type: DakkuLayerType.food,
      label: '광주 BK버거',
      emoji: '🍔',
      stadiumTag: '광주',
      isPro: true,
    ),
    DakkuPresetItem(
      id: 'f_sajik_mandu',
      type: DakkuLayerType.food,
      label: '사직 금강만두',
      emoji: '🥟',
      stadiumTag: '사직',
      isPro: true,
    ),
    DakkuPresetItem(
      id: 'f_changwon_cookie',
      type: DakkuLayerType.food,
      label: '창원 단디쿠키',
      emoji: '🍪',
      stadiumTag: '창원',
      isPro: true,
    ),
  ];

  static const List<DakkuPresetItem> tapes = [
    DakkuPresetItem(
      id: 't_stitch',
      type: DakkuLayerType.tape,
      label: '⚾ STITCH',
      primaryColorValue: 0xFFDC2626,
      secondaryColorValue: 0xFFFFFFFF,
    ),
    DakkuPresetItem(
      id: 't_stripe',
      type: DakkuLayerType.tape,
      label: 'HOME STRIPE',
      primaryColorValue: 0xFF141B2D,
      secondaryColorValue: 0xFFFFFFFF,
      isPro: true,
    ),
    DakkuPresetItem(
      id: 't_turf',
      type: DakkuLayerType.tape,
      label: 'TURF GREEN',
      primaryColorValue: 0xFF22C55E,
      secondaryColorValue: 0xFF86EFAC,
      isPro: true,
    ),
    DakkuPresetItem(
      id: 't_pink_check',
      type: DakkuLayerType.tape,
      label: 'PINK CHECK',
      primaryColorValue: 0xFFF472B6,
      secondaryColorValue: 0xFFFBCFE8,
    ),
  ];

  static DakkuPresetItem? findById(String id) {
    for (final list in [quotes, foods, tapes]) {
      for (final item in list) {
        if (item.id == id) return item;
      }
    }
    return null;
  }
}

class DakkuLayer {
  final String id;
  final DakkuLayerType type;
  final String presetId;
  final String? customText;
  final double nx;
  final double ny;
  final double scale;
  final double rotation;
  final int zIndex;
  final bool isPro;

  const DakkuLayer({
    required this.id,
    required this.type,
    required this.presetId,
    this.customText,
    this.nx = 0.5,
    this.ny = 0.5,
    this.scale = 1.0,
    this.rotation = 0.0,
    this.zIndex = 1,
    this.isPro = false,
  });

  DakkuLayer copyWith({
    double? nx,
    double? ny,
    double? scale,
    double? rotation,
    int? zIndex,
  }) {
    return DakkuLayer(
      id: id,
      type: type,
      presetId: presetId,
      customText: customText,
      nx: nx ?? this.nx,
      ny: ny ?? this.ny,
      scale: scale ?? this.scale,
      rotation: rotation ?? this.rotation,
      zIndex: zIndex ?? this.zIndex,
      isPro: isPro,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type.name,
    'presetId': presetId,
    if (customText != null) 'customText': customText,
    'nx': nx,
    'ny': ny,
    'scale': scale,
    'rotation': rotation,
    'zIndex': zIndex,
    'isPro': isPro,
  };

  factory DakkuLayer.fromJson(Map<String, dynamic> json) {
    final typeName = json['type']?.toString() ?? 'quote';
    final type = DakkuLayerType.values.firstWhere(
      (e) => e.name == typeName,
      orElse: () => DakkuLayerType.quote,
    );
    return DakkuLayer(
      id: json['id']?.toString() ?? '',
      type: type,
      presetId: json['presetId']?.toString() ?? '',
      customText: json['customText']?.toString(),
      nx: (json['nx'] as num?)?.toDouble() ?? 0.5,
      ny: (json['ny'] as num?)?.toDouble() ?? 0.5,
      scale: (json['scale'] as num?)?.toDouble() ?? 1.0,
      rotation: (json['rotation'] as num?)?.toDouble() ?? 0.0,
      zIndex: (json['zIndex'] as num?)?.toInt() ?? 1,
      isPro: json['isPro'] as bool? ?? false,
    );
  }
}

enum BaseballMemoFont {
  pretendard('기본 고딕'),
  kbo('KBO 고딕'),
  nanumPen('나눔 펜글씨'),
  gaegu('동글 손글씨'),
  gamja('감자꽃 손글씨');

  final String label;
  const BaseballMemoFont(this.label);

  TextStyle applyTo(TextStyle base, {bool isDiary = false}) {
    switch (this) {
      case BaseballMemoFont.pretendard:
        return base.copyWith(fontFamily: 'Pretendard');
      case BaseballMemoFont.kbo:
        return base.copyWith(fontFamily: 'kbo');
      case BaseballMemoFont.nanumPen:
        return GoogleFonts.nanumPenScript(
          textStyle: base.copyWith(
            fontSize: isDiary ? (base.fontSize ?? 10) + 3.0 : (base.fontSize ?? 9) + 1.8,
          ),
        );
      case BaseballMemoFont.gaegu:
        return GoogleFonts.gaegu(
          textStyle: base.copyWith(
            fontSize: isDiary ? (base.fontSize ?? 10) + 1.5 : (base.fontSize ?? 9) + 0.8,
          ),
        );
      case BaseballMemoFont.gamja:
        return GoogleFonts.gamjaFlower(
          textStyle: base.copyWith(
            fontSize: isDiary ? (base.fontSize ?? 10) + 1.8 : (base.fontSize ?? 9) + 1.0,
          ),
        );
    }
  }
}

enum BaseballMemoType {
  none('없음', isPro: false),
  allInOne('기본 올인원', isPro: true),
  gingham('깅엄 체크', isPro: true),
  ticket('티켓 펀칭', isPro: true),
  pinstripe('핀스트라이프', isPro: true),
  nightBoard('야간 전광판', isPro: true),
  gridTape('모눈+테이프', isPro: true),
  ground('그라운드 다이어리', isPro: true),
  magazineHero('매거진 빅스코어', isPro: true),
  ticketVertical('티켓 세로 스트립', isPro: true),
  polaroidTop('폴라로이드 믹스', isPro: true),
  diaryFirst('일기 중심 반전', isPro: true),
  turfDiamond('대형 그라운드', isPro: true),
  bentoGrid('4분할 벤토', isPro: true),
  dualLineup('양팀 라인업', isPro: true);

  final String label;
  final bool isPro;
  const BaseballMemoType(this.label, {required this.isPro});
}

class BaseballMemoData {
  final BaseballMemoType type;
  final String date;
  final String stadium;
  final String awayTeam;
  final String homeTeam;
  final int? awayScore;
  final int? homeScore;
  final List<String> awayInnings; // length 9
  final List<String> homeInnings; // length 9
  final List<String> lineup; // length 10: 1..9 + P
  final List<String> lineupPositions; // length 10: 'CF', 'SS', ...
  final List<String> awayLineup; // length 10: 1..9 + SP
  final List<String> awayLineupPositions; // length 10
  final int rating; // 1..5 stars
  final String? photoUrl;
  final String memoText;
  final int paperColorValue;
  final int accentColorValue;
  final int teamAccentColorValue;
  final String teamLabel;
  final BaseballMemoFont font;

  static const List<({String code, String label})> positionOptions = [
    (code: '', label: '선택 안함'),
    (code: 'C', label: 'C(포수)'),
    (code: '1B', label: '1B(1루수)'),
    (code: '2B', label: '2B(2루수)'),
    (code: '3B', label: '3B(3루수)'),
    (code: 'SS', label: 'SS(유격수)'),
    (code: 'LF', label: 'LF(좌익수)'),
    (code: 'CF', label: 'CF(중견수)'),
    (code: 'RF', label: 'RF(우익수)'),
    (code: 'DH', label: 'DH(지명타자)'),
    (code: 'P', label: 'P(투수)'),
  ];

  const BaseballMemoData({
    this.type = BaseballMemoType.none,
    this.date = '2026.05.12',
    this.stadium = '잠실야구장',
    this.awayTeam = '원정',
    this.homeTeam = '홈',
    this.awayScore,
    this.homeScore,
    this.awayInnings = const ['', '', '', '', '', '', '', '', ''],
    this.homeInnings = const ['', '', '', '', '', '', '', '', ''],
    this.lineup = const ['', '', '', '', '', '', '', '', '', ''],
    this.lineupPositions = const ['', '', '', '', '', '', '', '', '', 'P'],
    this.awayLineup = const ['', '', '', '', '', '', '', '', '', ''],
    this.awayLineupPositions = const ['', '', '', '', '', '', '', '', '', 'P'],
    this.rating = 5,
    this.photoUrl,
    this.memoText = '',
    this.paperColorValue = 0xFFFFF5F7,
    this.accentColorValue = 0xFFD6335C,
    this.teamAccentColorValue = 0xFFD6335C,
    this.teamLabel = '',
    this.font = BaseballMemoFont.pretendard,
  });

  bool get isEnabled => type != BaseballMemoType.none;

  Color get paperColor => Color(paperColorValue);
  Color get accentColor => Color(accentColorValue);
  Color get teamAccentColor => Color(teamAccentColorValue);

  BaseballMemoData copyWith({
    BaseballMemoType? type,
    String? date,
    String? stadium,
    String? awayTeam,
    String? homeTeam,
    int? awayScore,
    int? homeScore,
    bool clearScores = false,
    List<String>? awayInnings,
    List<String>? homeInnings,
    List<String>? lineup,
    List<String>? lineupPositions,
    List<String>? awayLineup,
    List<String>? awayLineupPositions,
    int? rating,
    String? photoUrl,
    bool clearPhoto = false,
    String? memoText,
    int? paperColorValue,
    int? accentColorValue,
    int? teamAccentColorValue,
    String? teamLabel,
    BaseballMemoFont? font,
  }) {
    return BaseballMemoData(
      type: type ?? this.type,
      date: date ?? this.date,
      stadium: stadium ?? this.stadium,
      awayTeam: awayTeam ?? this.awayTeam,
      homeTeam: homeTeam ?? this.homeTeam,
      awayScore: clearScores ? null : (awayScore ?? this.awayScore),
      homeScore: clearScores ? null : (homeScore ?? this.homeScore),
      awayInnings: awayInnings ?? this.awayInnings,
      homeInnings: homeInnings ?? this.homeInnings,
      lineup: lineup ?? this.lineup,
      lineupPositions: lineupPositions ?? this.lineupPositions,
      awayLineup: awayLineup ?? this.awayLineup,
      awayLineupPositions: awayLineupPositions ?? this.awayLineupPositions,
      rating: rating ?? this.rating,
      photoUrl: clearPhoto ? null : (photoUrl ?? this.photoUrl),
      memoText: memoText ?? this.memoText,
      paperColorValue: paperColorValue ?? this.paperColorValue,
      accentColorValue: accentColorValue ?? this.accentColorValue,
      teamAccentColorValue: teamAccentColorValue ?? this.teamAccentColorValue,
      teamLabel: teamLabel ?? this.teamLabel,
      font: font ?? this.font,
    );
  }

  Map<String, dynamic> toJson() => {
    'type': type.name,
    'date': date,
    'stadium': stadium,
    'awayTeam': awayTeam,
    'homeTeam': homeTeam,
    'awayScore': awayScore,
    'homeScore': homeScore,
    'awayInnings': awayInnings,
    'homeInnings': homeInnings,
    'lineup': lineup,
    'lineupPositions': lineupPositions,
    'awayLineup': awayLineup,
    'awayLineupPositions': awayLineupPositions,
    'rating': rating,
    'photoUrl': photoUrl,
    'memoText': memoText,
    'paperColorValue': paperColorValue,
    'accentColorValue': accentColorValue,
    'teamAccentColorValue': teamAccentColorValue,
    'teamLabel': teamLabel,
    'font': font.name,
  };

  factory BaseballMemoData.fromJson(Map<String, dynamic> json) {
    final typeName = json['type']?.toString() ?? 'none';
    final type = BaseballMemoType.values.firstWhere(
      (e) => e.name == typeName,
      orElse: () => BaseballMemoType.none,
    );
    final fontName = json['font']?.toString() ?? 'pretendard';
    final font = BaseballMemoFont.values.firstWhere(
      (e) => e.name == fontName,
      orElse: () => BaseballMemoFont.pretendard,
    );
    final rawLineup = json['lineup'];
    final parsedLineup = rawLineup is List
        ? rawLineup.map((e) => e.toString()).toList()
        : const <String>[];
    final rawAwayInnings = json['awayInnings'];
    final parsedAwayInnings = rawAwayInnings is List
        ? rawAwayInnings.map((e) => e.toString()).toList()
        : const <String>[];
    final rawHomeInnings = json['homeInnings'];
    final parsedHomeInnings = rawHomeInnings is List
        ? rawHomeInnings.map((e) => e.toString()).toList()
        : const <String>[];
    final rawPositions = json['lineupPositions'];
    final parsedPositions = rawPositions is List
        ? rawPositions.map((e) => e.toString()).toList()
        : const <String>[];
    final rawAwayLineup = json['awayLineup'];
    final parsedAwayLineup = rawAwayLineup is List
        ? rawAwayLineup.map((e) => e.toString()).toList()
        : const <String>[];
    final rawAwayPositions = json['awayLineupPositions'];
    final parsedAwayPositions = rawAwayPositions is List
        ? rawAwayPositions.map((e) => e.toString()).toList()
        : const <String>[];
    final parsedRating = ((json['rating'] as num?)?.toInt() ?? 5).clamp(1, 5);
    final accentVal =
        (json['accentColorValue'] as num?)?.toInt() ?? 0xFFD6335C;
    return BaseballMemoData(
      type: type,
      date: json['date']?.toString() ?? '2026.05.12',
      stadium: json['stadium']?.toString() ?? '잠실야구장',
      awayTeam: json['awayTeam']?.toString() ?? '원정',
      homeTeam: json['homeTeam']?.toString() ?? '홈',
      awayScore: (json['awayScore'] as num?)?.toInt(),
      homeScore: (json['homeScore'] as num?)?.toInt(),
      awayInnings: parsedAwayInnings.length >= 9
          ? parsedAwayInnings.take(9).toList()
          : const BaseballMemoData().awayInnings,
      homeInnings: parsedHomeInnings.length >= 9
          ? parsedHomeInnings.take(9).toList()
          : const BaseballMemoData().homeInnings,
      lineup: parsedLineup.length >= 10
          ? parsedLineup.take(10).toList()
          : const BaseballMemoData().lineup,
      lineupPositions: parsedPositions.length >= 10
          ? parsedPositions.take(10).toList()
          : const BaseballMemoData().lineupPositions,
      awayLineup: parsedAwayLineup.length >= 10
          ? parsedAwayLineup.take(10).toList()
          : const BaseballMemoData().awayLineup,
      awayLineupPositions: parsedAwayPositions.length >= 10
          ? parsedAwayPositions.take(10).toList()
          : const BaseballMemoData().awayLineupPositions,
      rating: parsedRating,
      photoUrl: json['photoUrl']?.toString(),
      memoText: json['memoText']?.toString() ?? '',
      paperColorValue: (json['paperColorValue'] as num?)?.toInt() ?? 0xFFFFF5F7,
      accentColorValue: accentVal,
      teamAccentColorValue:
          (json['teamAccentColorValue'] as num?)?.toInt() ?? accentVal,
      teamLabel: json['teamLabel']?.toString() ?? '',
      font: font,
    );
  }
}

/// 손가락 낙서 / 형광펜 브러시 스트로크 모델
class DakkuStroke {
  final List<Offset> points;
  final int colorValue;
  final double strokeWidth;
  final bool isHighlighter;

  const DakkuStroke({
    required this.points,
    required this.colorValue,
    required this.strokeWidth,
    this.isHighlighter = true,
  });

  Color get color => Color(colorValue);

  DakkuStroke copyWith({
    List<Offset>? points,
    int? colorValue,
    double? strokeWidth,
    bool? isHighlighter,
  }) {
    return DakkuStroke(
      points: points ?? this.points,
      colorValue: colorValue ?? this.colorValue,
      strokeWidth: strokeWidth ?? this.strokeWidth,
      isHighlighter: isHighlighter ?? this.isHighlighter,
    );
  }

  Map<String, dynamic> toJson() => {
    'points': points.map((p) => {'x': p.dx, 'y': p.dy}).toList(),
    'colorValue': colorValue,
    'strokeWidth': strokeWidth,
    'isHighlighter': isHighlighter,
  };

  factory DakkuStroke.fromJson(Map<String, dynamic> json) {
    final rawPts = json['points'] as List? ?? const [];
    final pts = rawPts.whereType<Map>().map((m) {
      final dx = (m['x'] as num?)?.toDouble() ?? 0;
      final dy = (m['y'] as num?)?.toDouble() ?? 0;
      return Offset(dx, dy);
    }).toList();
    return DakkuStroke(
      points: pts,
      colorValue: (json['colorValue'] as num?)?.toInt() ?? 0xFFFDE047,
      strokeWidth: (json['strokeWidth'] as num?)?.toDouble() ?? 14.0,
      isHighlighter: json['isHighlighter'] as bool? ?? true,
    );
  }
}
