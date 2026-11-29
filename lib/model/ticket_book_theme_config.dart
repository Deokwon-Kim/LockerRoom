import 'dart:convert';
import 'package:flutter/material.dart';

enum TicketBookBgTheme { clean, ground, glow }

class TicketBookThemeConfig {
  final TicketBookBgTheme bgTheme;
  final bool showSummaryBar;
  final bool showWatermark;
  final bool showStubDeco;
  final int? coverColorValue; // null이면 내 구단 컬러 사용

  const TicketBookThemeConfig({
    this.bgTheme = TicketBookBgTheme.ground,
    this.showSummaryBar = true,
    this.showWatermark = true,
    this.showStubDeco = false,
    this.coverColorValue,
  });

  Color resolveCoverColor(Color teamColor) {
    if (coverColorValue == null) return teamColor;
    return Color(coverColorValue!);
  }

  TicketBookThemeConfig copyWith({
    TicketBookBgTheme? bgTheme,
    bool? showSummaryBar,
    bool? showWatermark,
    bool? showStubDeco,
    int? coverColorValue,
    bool clearCoverColor = false,
  }) {
    return TicketBookThemeConfig(
      bgTheme: bgTheme ?? this.bgTheme,
      showSummaryBar: showSummaryBar ?? this.showSummaryBar,
      showWatermark: showWatermark ?? this.showWatermark,
      showStubDeco: showStubDeco ?? this.showStubDeco,
      coverColorValue: clearCoverColor
          ? null
          : (coverColorValue ?? this.coverColorValue),
    );
  }

  Map<String, dynamic> toJson() => {
    'bgTheme': bgTheme.name,
    'showSummaryBar': showSummaryBar,
    'showWatermark': showWatermark,
    'showStubDeco': showStubDeco,
    'coverColorValue': coverColorValue,
  };

  factory TicketBookThemeConfig.fromJson(Map<String, dynamic> json) {
    final themeName = json['bgTheme']?.toString() ?? 'ground';
    final bgTheme = TicketBookBgTheme.values.firstWhere(
      (e) => e.name == themeName,
      orElse: () => TicketBookBgTheme.ground,
    );
    return TicketBookThemeConfig(
      bgTheme: bgTheme,
      showSummaryBar: json['showSummaryBar'] as bool? ?? true,
      showWatermark: json['showWatermark'] as bool? ?? true,
      showStubDeco: json['showStubDeco'] as bool? ?? false,
      coverColorValue: json['coverColorValue'] as int?,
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
