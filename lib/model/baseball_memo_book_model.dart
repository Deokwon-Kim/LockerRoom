import 'package:flutter/material.dart';
import 'package:lockerroom/model/dakku_layer_model.dart';

/// 떡메북 표지 컬러 테마
enum BaseballMemoCoverTheme {
  teamMatte('응원팀 매트', bgColorValue: null, inkColorValue: 0xFFFFFFFF),
  cream('크림 아이보리', bgColorValue: 0xFFF7F3EA, inkColorValue: 0xFF1E293B),
  pink('베이비 핑크', bgColorValue: 0xFFF9D8E4, inkColorValue: 0xFF6B1D3B),
  navy('딥 네이비', bgColorValue: 0xFF13213C, inkColorValue: 0xFFFFFFFF),
  sage('그라운드 세이지', bgColorValue: 0xFF3E5C4E, inkColorValue: 0xFFFFFFFF);

  final String label;
  final int? bgColorValue;
  final int inkColorValue;

  const BaseballMemoCoverTheme(
    this.label, {
    required this.bgColorValue,
    required this.inkColorValue,
  });

  Color resolveBackground(Color teamColor) =>
      bgColorValue != null ? Color(bgColorValue!) : teamColor;

  Color get inkColor => Color(inkColorValue);
}

/// 떡메북 내부 한 장의 기록 페이지
class BaseballMemoBookPage {
  final String id;
  final BaseballMemoData memoData;
  final List<DakkuLayer> dakkuLayers;
  final DateTime updatedAt;

  const BaseballMemoBookPage({
    required this.id,
    required this.memoData,
    this.dakkuLayers = const [],
    required this.updatedAt,
  });

  /// 응원팀 기준 승/패/무 판정 (스코어 미입력 시 null)
  String? resolveResult(String cheeringTeamName) {
    final away = memoData.awayScore;
    final home = memoData.homeScore;
    if (away == null || home == null) return null;
    if (away == home) return 'DRAW';

    final cleanCheer = cheeringTeamName.replaceAll(' ', '');
    final isHome =
        cleanCheer.isNotEmpty &&
        (memoData.homeTeam.replaceAll(' ', '').contains(cleanCheer) ||
            cleanCheer.contains(memoData.homeTeam.replaceAll(' ', '')));
    final isAway =
        cleanCheer.isNotEmpty &&
        (memoData.awayTeam.replaceAll(' ', '').contains(cleanCheer) ||
            cleanCheer.contains(memoData.awayTeam.replaceAll(' ', '')));

    if (isHome) return home > away ? 'WIN' : 'LOSE';
    if (isAway) return away > home ? 'WIN' : 'LOSE';
    return home > away ? 'WIN' : 'LOSE';
  }

  BaseballMemoBookPage copyWith({
    String? id,
    BaseballMemoData? memoData,
    List<DakkuLayer>? dakkuLayers,
    DateTime? updatedAt,
  }) {
    return BaseballMemoBookPage(
      id: id ?? this.id,
      memoData: memoData ?? this.memoData,
      dakkuLayers: dakkuLayers ?? this.dakkuLayers,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'memoData': memoData.toJson(),
    'dakkuLayers': dakkuLayers.map((e) => e.toJson()).toList(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory BaseballMemoBookPage.fromJson(Map<String, dynamic> json) {
    final rawMemo = json['memoData'];
    final rawLayers = json['dakkuLayers'];
    return BaseballMemoBookPage(
      id: json['id']?.toString() ?? '',
      memoData: rawMemo is Map<String, dynamic>
          ? BaseballMemoData.fromJson(rawMemo)
          : BaseballMemoData.fromJson(
              Map<String, dynamic>.from(rawMemo as Map? ?? {}),
            ),
      dakkuLayers: rawLayers is List
          ? rawLayers
                .whereType<Map>()
                .map((e) => DakkuLayer.fromJson(Map<String, dynamic>.from(e)))
                .toList()
          : const [],
      updatedAt:
          DateTime.tryParse(json['updatedAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

/// 야구 떡메북 (표지 + 여러 장의 떡메 기록)
class BaseballMemoBook {
  final String id;
  final String title;
  final BaseballMemoCoverTheme coverTheme;
  final BaseballMemoType defaultMemoType;
  final int defaultPaperColorValue;
  final int defaultAccentColorValue;
  final String teamName;
  final int teamColorValue;
  final List<BaseballMemoBookPage> pages;
  final DateTime createdAt;
  final DateTime updatedAt;

  const BaseballMemoBook({
    required this.id,
    required this.title,
    this.coverTheme = BaseballMemoCoverTheme.teamMatte,
    this.defaultMemoType = BaseballMemoType.gingham,
    this.defaultPaperColorValue = 0xFFFFF5F7,
    this.defaultAccentColorValue = 0xFFD6335C,
    this.teamName = '',
    this.teamColorValue = 0xFFD6335C,
    this.pages = const [],
    required this.createdAt,
    required this.updatedAt,
  });

  Color get teamColor => Color(teamColorValue);

  ({int wins, int losses, int draws}) get record {
    int w = 0;
    int l = 0;
    int d = 0;
    for (final p in pages) {
      final res = p.resolveResult(teamName);
      if (res == 'WIN') {
        w++;
      } else if (res == 'LOSE') {
        l++;
      } else if (res == 'DRAW') {
        d++;
      }
    }
    return (wins: w, losses: l, draws: d);
  }

  BaseballMemoBook copyWith({
    String? id,
    String? title,
    BaseballMemoCoverTheme? coverTheme,
    BaseballMemoType? defaultMemoType,
    int? defaultPaperColorValue,
    int? defaultAccentColorValue,
    String? teamName,
    int? teamColorValue,
    List<BaseballMemoBookPage>? pages,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return BaseballMemoBook(
      id: id ?? this.id,
      title: title ?? this.title,
      coverTheme: coverTheme ?? this.coverTheme,
      defaultMemoType: defaultMemoType ?? this.defaultMemoType,
      defaultPaperColorValue:
          defaultPaperColorValue ?? this.defaultPaperColorValue,
      defaultAccentColorValue:
          defaultAccentColorValue ?? this.defaultAccentColorValue,
      teamName: teamName ?? this.teamName,
      teamColorValue: teamColorValue ?? this.teamColorValue,
      pages: pages ?? this.pages,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'coverTheme': coverTheme.name,
    'defaultMemoType': defaultMemoType.name,
    'defaultPaperColorValue': defaultPaperColorValue,
    'defaultAccentColorValue': defaultAccentColorValue,
    'teamName': teamName,
    'teamColorValue': teamColorValue,
    'pages': pages.map((e) => e.toJson()).toList(),
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory BaseballMemoBook.fromJson(Map<String, dynamic> json) {
    final coverName = json['coverTheme']?.toString() ?? 'teamMatte';
    final cover = BaseballMemoCoverTheme.values.firstWhere(
      (e) => e.name == coverName,
      orElse: () => BaseballMemoCoverTheme.teamMatte,
    );
    final memoTypeName = json['defaultMemoType']?.toString() ?? 'gingham';
    final memoType = BaseballMemoType.values.firstWhere(
      (e) => e.name == memoTypeName,
      orElse: () => BaseballMemoType.gingham,
    );
    final rawPages = json['pages'];
    return BaseballMemoBook(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '야구 다이어리',
      coverTheme: cover,
      defaultMemoType: memoType,
      defaultPaperColorValue:
          (json['defaultPaperColorValue'] as num?)?.toInt() ?? 0xFFFFF5F7,
      defaultAccentColorValue:
          (json['defaultAccentColorValue'] as num?)?.toInt() ?? 0xFFD6335C,
      teamName: json['teamName']?.toString() ?? '',
      teamColorValue: (json['teamColorValue'] as num?)?.toInt() ?? 0xFFD6335C,
      pages: rawPages is List
          ? rawPages
                .whereType<Map>()
                .map(
                  (e) => BaseballMemoBookPage.fromJson(
                    Map<String, dynamic>.from(e),
                  ),
                )
                .toList()
          : const [],
      createdAt:
          DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
      updatedAt:
          DateTime.tryParse(json['updatedAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}
