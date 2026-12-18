import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:lockerroom/model/dakku_layer_model.dart';

enum TicketBookBgTheme {
  clean,
  ground,
  glow,
  stadium,
  nightLights,
  jerseyHome,
  jerseyAway,
}

enum JerseyMarkStyle { auto, gold, retro, mono }

enum BinderCoverTexture { classic, pinstripe, quilted, metallic }

enum BinderCoverDeco { none, goldBracket, stitch, stamp }

enum BinderCoverStyle {
  album('기본 앨범'),
  linenBand('린넨 금박'),
  frontPocket('프론트 포켓'),
  momentPatch('모먼트 패치'),
  christmas('크리스마스'),
  spring('봄 벚꽃'),
  summer('여름 나이트'),
  autumn('가을 야구'),
  winter('겨울 스토브');

  final String label;
  const BinderCoverStyle(this.label);

  bool get isFixedPalette => switch (this) {
    BinderCoverStyle.christmas ||
    BinderCoverStyle.spring ||
    BinderCoverStyle.summer ||
    BinderCoverStyle.autumn ||
    BinderCoverStyle.winter => true,
    _ => false,
  };
}

enum PhotoSlotStyle {
  polaroid('클린 폴라', isPro: false),
  toploader('탑로더', isPro: true),
  diary('다꾸 모눈', isPro: false),
  film('다크 필름', isPro: true),
  stadium('구장 블러', isPro: true),
  diyPhoto('내 배경 DIY', isPro: true);

  final String label;
  final bool isPro;
  const PhotoSlotStyle(this.label, {required this.isPro});
}

enum PhotoPageLayout {
  single('1컷 포카', isPro: false),
  grid2x2('2×2 앨범', isPro: true),
  collage1plus2('1+2 스크랩', isPro: true),
  timeline3('3컷 스토리', isPro: true);

  final String label;
  final bool isPro;
  const PhotoPageLayout(this.label, {required this.isPro});
}

enum BinderCharmType {
  none('없음'),
  pitcher('투수 키링'),
  batter('타자 키링'),
  catcher('포수 키링'),
  jersey('유니폼 참'),
  ball('야구공 참'),
  ribbon('리본 참');

  final String label;
  const BinderCharmType(this.label);
}

enum PhotoDiyTint {
  glass('화이트'),
  cream('크림'),
  team('구단컬러'),
  dark('다크'),
  none('원본');

  final String label;
  const PhotoDiyTint(this.label);
}

enum TicketGridMode {
  single('1×1 바인더'),
  grid4x4('4×2 포켓'),
  grid6x6('6×6 도감');

  final String label;
  const TicketGridMode(this.label);
}

class TicketBookThemeConfig {
  static String? resolveStadiumAsset(String? stadiumName) {
    final raw = (stadiumName ?? '').trim();
    if (raw.isEmpty) return null;
    if (raw.contains('잠실')) return 'assets/images/stadium/jamsil.jpg';
    if (raw.contains('고척')) return 'assets/images/stadium/gocheok.jpg';
    if (raw.contains('랜더스') || raw.contains('SK') || raw.contains('문학')) {
      return 'assets/images/stadium/landersfelid.jpg';
    }
    if (raw.contains('위즈') || raw.contains('수원')) {
      return 'assets/images/stadium/wizpark.jpg';
    }
    if (raw.contains('한화') || raw.contains('대전')) {
      return 'assets/images/stadium/daejeon.jpg';
    }
    if (raw.contains('챔피언스') || raw.contains('광주') || raw.contains('기아')) {
      return 'assets/images/stadium/kia.jpg';
    }
    if (raw.contains('라이온즈') || raw.contains('대구')) {
      return 'assets/images/stadium/lionspark.jpg';
    }
    if (raw.contains('창원') || raw.contains('NC')) {
      return 'assets/images/stadium/ncpark.jpg';
    }
    if (raw.contains('사직') || raw.contains('부산')) {
      return 'assets/images/stadium/sajik.jpg';
    }
    return null;
  }

  final TicketBookBgTheme bgTheme;
  final bool showSummaryBar;
  final bool showWatermark;
  final bool showStubDeco;
  final int? coverColorValue; // null이면 내 구단 컬러 사용
  final String? jerseyName;
  final String? jerseyNumber;
  final JerseyMarkStyle jerseyMarkStyle;
  final BinderCoverTexture coverTexture;
  final BinderCoverDeco coverDeco;
  final BinderCoverStyle coverStyle;
  final String? coverTitle;
  final PhotoSlotStyle photoSlotStyle;
  final PhotoPageLayout photoPageLayout;
  final BinderCharmType binderCharm;
  final String photoSticker;
  final String photoCaption;
  final String? photoDiyBgPath;
  final double photoDiyBlur;
  final PhotoDiyTint photoDiyTint;
  final double photoDiyTintOpacity;
  final List<DakkuLayer> photoDakkuLayers;
  final BaseballMemoData? baseballMemo;
  final TicketGridMode ticketGridMode;

  const TicketBookThemeConfig({
    this.bgTheme = TicketBookBgTheme.ground,
    this.showSummaryBar = true,
    this.showWatermark = true,
    this.showStubDeco = false,
    this.coverColorValue,
    this.jerseyName,
    this.jerseyNumber,
    this.jerseyMarkStyle = JerseyMarkStyle.auto,
    this.coverTexture = BinderCoverTexture.classic,
    this.coverDeco = BinderCoverDeco.none,
    this.coverStyle = BinderCoverStyle.album,
    this.coverTitle,
    this.photoSlotStyle = PhotoSlotStyle.polaroid,
    this.photoPageLayout = PhotoPageLayout.single,
    this.binderCharm = BinderCharmType.none,
    this.photoSticker = '',
    this.photoCaption = '',
    this.photoDiyBgPath,
    this.photoDiyBlur = 4.0,
    this.photoDiyTint = PhotoDiyTint.glass,
    this.photoDiyTintOpacity = 0.55,
    this.photoDakkuLayers = const [],
    this.baseballMemo,
    this.ticketGridMode = TicketGridMode.grid4x4,
  });

  bool get isJerseyTheme =>
      bgTheme == TicketBookBgTheme.jerseyHome ||
      bgTheme == TicketBookBgTheme.jerseyAway;

  Color resolveCoverColor(Color teamColor) {
    if (coverColorValue == null) return teamColor;
    return Color(coverColorValue!);
  }

  bool isLightCover(Color coverColor) => coverColor.computeLuminance() > 0.65;

  TicketBookThemeConfig copyWith({
    TicketBookBgTheme? bgTheme,
    bool? showSummaryBar,
    bool? showWatermark,
    bool? showStubDeco,
    int? coverColorValue,
    bool clearCoverColor = false,
    String? jerseyName,
    bool clearJerseyName = false,
    String? jerseyNumber,
    bool clearJerseyNumber = false,
    JerseyMarkStyle? jerseyMarkStyle,
    BinderCoverTexture? coverTexture,
    BinderCoverDeco? coverDeco,
    BinderCoverStyle? coverStyle,
    String? coverTitle,
    bool clearCoverTitle = false,
    PhotoSlotStyle? photoSlotStyle,
    PhotoPageLayout? photoPageLayout,
    BinderCharmType? binderCharm,
    String? photoSticker,
    String? photoCaption,
    String? photoDiyBgPath,
    bool clearPhotoDiyBgPath = false,
    double? photoDiyBlur,
    PhotoDiyTint? photoDiyTint,
    double? photoDiyTintOpacity,
    List<DakkuLayer>? photoDakkuLayers,
    BaseballMemoData? baseballMemo,
    bool clearBaseballMemo = false,
    TicketGridMode? ticketGridMode,
  }) {
    return TicketBookThemeConfig(
      bgTheme: bgTheme ?? this.bgTheme,
      showSummaryBar: showSummaryBar ?? this.showSummaryBar,
      showWatermark: showWatermark ?? this.showWatermark,
      showStubDeco: showStubDeco ?? this.showStubDeco,
      coverColorValue: clearCoverColor
          ? null
          : (coverColorValue ?? this.coverColorValue),
      jerseyName: clearJerseyName ? null : (jerseyName ?? this.jerseyName),
      jerseyNumber: clearJerseyNumber
          ? null
          : (jerseyNumber ?? this.jerseyNumber),
      jerseyMarkStyle: jerseyMarkStyle ?? this.jerseyMarkStyle,
      coverTexture: coverTexture ?? this.coverTexture,
      coverDeco: coverDeco ?? this.coverDeco,
      coverStyle: coverStyle ?? this.coverStyle,
      coverTitle: clearCoverTitle ? null : (coverTitle ?? this.coverTitle),
      photoSlotStyle: photoSlotStyle ?? this.photoSlotStyle,
      photoPageLayout: photoPageLayout ?? this.photoPageLayout,
      binderCharm: binderCharm ?? this.binderCharm,
      photoSticker: photoSticker ?? this.photoSticker,
      photoCaption: photoCaption ?? this.photoCaption,
      photoDiyBgPath: clearPhotoDiyBgPath
          ? null
          : (photoDiyBgPath ?? this.photoDiyBgPath),
      photoDiyBlur: photoDiyBlur ?? this.photoDiyBlur,
      photoDiyTint: photoDiyTint ?? this.photoDiyTint,
      photoDiyTintOpacity: photoDiyTintOpacity ?? this.photoDiyTintOpacity,
      photoDakkuLayers: photoDakkuLayers ?? this.photoDakkuLayers,
      baseballMemo: clearBaseballMemo
          ? null
          : (baseballMemo ?? this.baseballMemo),
      ticketGridMode: ticketGridMode ?? this.ticketGridMode,
    );
  }

  Map<String, dynamic> toJson() => {
    'bgTheme': bgTheme.name,
    'showSummaryBar': showSummaryBar,
    'showWatermark': showWatermark,
    'showStubDeco': showStubDeco,
    'coverColorValue': coverColorValue,
    'jerseyName': jerseyName,
    'jerseyNumber': jerseyNumber,
    'jerseyMarkStyle': jerseyMarkStyle.name,
    'coverTexture': coverTexture.name,
    'coverDeco': coverDeco.name,
    'coverStyle': coverStyle.name,
    'coverTitle': coverTitle,
    'photoSlotStyle': photoSlotStyle.name,
    'photoPageLayout': photoPageLayout.name,
    'binderCharm': binderCharm.name,
    'photoSticker': photoSticker,
    'photoCaption': photoCaption,
    'photoDiyBgPath': photoDiyBgPath,
    'photoDiyBlur': photoDiyBlur,
    'photoDiyTint': photoDiyTint.name,
    'photoDiyTintOpacity': photoDiyTintOpacity,
    'photoDakkuLayers': photoDakkuLayers.map((e) => e.toJson()).toList(),
    if (baseballMemo != null) 'baseballMemo': baseballMemo!.toJson(),
    'ticketGridMode': ticketGridMode.name,
  };

  factory TicketBookThemeConfig.fromJson(Map<String, dynamic> json) {
    final themeName = json['bgTheme']?.toString() ?? 'ground';
    final bgTheme = TicketBookBgTheme.values.firstWhere(
      (e) => e.name == themeName,
      orElse: () => TicketBookBgTheme.ground,
    );
    final markStyleName = json['jerseyMarkStyle']?.toString() ?? 'auto';
    final jerseyMarkStyle = JerseyMarkStyle.values.firstWhere(
      (e) => e.name == markStyleName,
      orElse: () => JerseyMarkStyle.auto,
    );
    final texName = json['coverTexture']?.toString() ?? 'classic';
    final coverTexture = BinderCoverTexture.values.firstWhere(
      (e) => e.name == texName,
      orElse: () => BinderCoverTexture.classic,
    );
    final decoName = json['coverDeco']?.toString() ?? 'none';
    final coverDeco = BinderCoverDeco.values.firstWhere(
      (e) => e.name == decoName,
      orElse: () => BinderCoverDeco.none,
    );
    final styleName = json['coverStyle']?.toString() ?? 'album';
    final coverStyle = BinderCoverStyle.values.firstWhere(
      (e) => e.name == styleName,
      orElse: () => BinderCoverStyle.album,
    );
    final slotName = json['photoSlotStyle']?.toString() ?? 'polaroid';
    final photoSlotStyle = PhotoSlotStyle.values.firstWhere(
      (e) => e.name == slotName,
      orElse: () => PhotoSlotStyle.polaroid,
    );
    final layoutName = json['photoPageLayout']?.toString() ?? 'single';
    final photoPageLayout = PhotoPageLayout.values.firstWhere(
      (e) => e.name == layoutName,
      orElse: () => PhotoPageLayout.single,
    );
    final charmName = json['binderCharm']?.toString() ?? 'none';
    final binderCharm = BinderCharmType.values.firstWhere(
      (e) => e.name == charmName,
      orElse: () => BinderCharmType.none,
    );
    final diyTintName = json['photoDiyTint']?.toString() ?? 'glass';
    final photoDiyTint = PhotoDiyTint.values.firstWhere(
      (e) => e.name == diyTintName,
      orElse: () => PhotoDiyTint.glass,
    );
    final gridName = json['ticketGridMode']?.toString() ?? 'grid4x4';
    final ticketGridMode = gridName == 'single'
        ? TicketGridMode.grid4x4
        : TicketGridMode.values.firstWhere(
            (e) => e.name == gridName,
            orElse: () => TicketGridMode.grid4x4,
          );
    return TicketBookThemeConfig(
      bgTheme: bgTheme,
      showSummaryBar: json['showSummaryBar'] as bool? ?? true,
      showWatermark: json['showWatermark'] as bool? ?? true,
      showStubDeco: json['showStubDeco'] as bool? ?? false,
      coverColorValue: json['coverColorValue'] as int?,
      jerseyName: json['jerseyName']?.toString(),
      jerseyNumber: json['jerseyNumber']?.toString(),
      jerseyMarkStyle: jerseyMarkStyle,
      coverTexture: coverTexture,
      coverDeco: coverDeco,
      coverStyle: coverStyle,
      coverTitle: json['coverTitle']?.toString(),
      photoSlotStyle: photoSlotStyle,
      photoPageLayout: photoPageLayout,
      binderCharm: binderCharm,
      photoSticker: json['photoSticker']?.toString() ?? '',
      photoCaption: json['photoCaption']?.toString() ?? '',
      photoDiyBgPath: json['photoDiyBgPath']?.toString(),
      photoDiyBlur: (json['photoDiyBlur'] as num?)?.toDouble() ?? 4.0,
      photoDiyTint: photoDiyTint,
      photoDiyTintOpacity:
          (json['photoDiyTintOpacity'] as num?)?.toDouble() ?? 0.55,
      photoDakkuLayers: (json['photoDakkuLayers'] is List)
          ? (json['photoDakkuLayers'] as List)
                .whereType<Map>()
                .map((m) => DakkuLayer.fromJson(Map<String, dynamic>.from(m)))
                .toList()
          : const [],
      baseballMemo: json['baseballMemo'] is Map
          ? BaseballMemoData.fromJson(
              Map<String, dynamic>.from(json['baseballMemo'] as Map),
            )
          : null,
      ticketGridMode: ticketGridMode,
    );
  }

  String toJsonString() => jsonEncode(toJson());

  factory TicketBookThemeConfig.fromJsonString(String raw) {
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return TicketBookThemeConfig.fromJson(map);
    } catch (_) {
      return const TicketBookThemeConfig();
    }
  }
}

class PhotoBookAlbum {
  static const String defaultId = 'default';

  final String id;
  final String title;
  final TicketBookThemeConfig themeConfig;
  final int createdAtMs;

  const PhotoBookAlbum({
    required this.id,
    required this.title,
    this.themeConfig = const TicketBookThemeConfig(),
    this.createdAtMs = 0,
  });

  bool get isDefault => id == defaultId;

  PhotoBookAlbum copyWith({String? title, TicketBookThemeConfig? themeConfig}) {
    return PhotoBookAlbum(
      id: id,
      title: title ?? this.title,
      themeConfig: themeConfig ?? this.themeConfig,
      createdAtMs: createdAtMs,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'themeConfig': themeConfig.toJson(),
    'createdAtMs': createdAtMs,
  };

  factory PhotoBookAlbum.fromJson(Map<String, dynamic> json) {
    final rawTheme = json['themeConfig'];
    return PhotoBookAlbum(
      id: json['id']?.toString() ?? defaultId,
      title: json['title']?.toString() ?? '내 직관 포토북',
      themeConfig: rawTheme is Map
          ? TicketBookThemeConfig.fromJson(Map<String, dynamic>.from(rawTheme))
          : const TicketBookThemeConfig(),
      createdAtMs: (json['createdAtMs'] as num?)?.toInt() ?? 0,
    );
  }
}
