import 'dart:convert';
import 'package:flutter/material.dart';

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
  final String? coverTitle;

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
    this.coverTitle,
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
    String? coverTitle,
    bool clearCoverTitle = false,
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
      coverTitle: clearCoverTitle ? null : (coverTitle ?? this.coverTitle),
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
    'coverTitle': coverTitle,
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
      coverTitle: json['coverTitle']?.toString(),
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
