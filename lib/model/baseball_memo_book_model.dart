import 'package:flutter/material.dart';
import 'package:lockerroom/model/dakku_layer_model.dart';

/// 떡메북 표지 컬러 테마 (12종)
enum BaseballMemoCoverTheme {
  teamMatte('응원팀 매트', bgColorValue: null, inkColorValue: 0xFFFFFFFF),
  cream('크림 아이보리', bgColorValue: 0xFFF7F3EA, inkColorValue: 0xFF1E293B),
  pink('베이비 핑크', bgColorValue: 0xFFF9D8E4, inkColorValue: 0xFF6B1D3B),
  peach('피치 블러쉬', bgColorValue: 0xFFFDE2D2, inkColorValue: 0xFF7C2D12),
  butter('버터 옐로우', bgColorValue: 0xFFFEF3C7, inkColorValue: 0xFF78350F),
  mint('민트 소다', bgColorValue: 0xFFD1FAE5, inkColorValue: 0xFF065F46),
  sky('소다 스카이', bgColorValue: 0xFFDBEAFE, inkColorValue: 0xFF1E3A8A),
  lavender('라벤더 밀크', bgColorValue: 0xFFEDE9FE, inkColorValue: 0xFF4C1D95),
  navy('딥 네이비', bgColorValue: 0xFF13213C, inkColorValue: 0xFFFFFFFF),
  sage('그라운드 세이지', bgColorValue: 0xFF3E5C4E, inkColorValue: 0xFFFFFFFF),
  burgundy('로즈 버건디', bgColorValue: 0xFF7F1D3A, inkColorValue: 0xFFFFFFFF),
  charcoal('모던 차콜', bgColorValue: 0xFF1F2937, inkColorValue: 0xFFFFFFFF);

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

/// 떡메북 표지 디자인 스타일 6종
enum BaseballMemoCoverStyle {
  classicDiamond('클래식 다이아몬드'),
  varsityPatch('코튼 유니폼 패치'),
  polaroidWindow('폴라로이드 윈도우'),
  editorialMag('에디토리얼 매거진'),
  ticketStub('스타디움 티켓'),
  softGingham('소프트 깅엄'),
  baseballPattern('야구공 패턴'),
  luckyCharm('행운의 부적'),
  christmas('크리스마스'),
  spring('봄 벚꽃'),
  summer('여름 바다'),
  autumn('가을 단풍'),
  winter('겨울 눈꽃');

  final String label;
  const BaseballMemoCoverStyle(this.label);

  bool get isSeasonal => switch (this) {
    BaseballMemoCoverStyle.christmas ||
    BaseballMemoCoverStyle.spring ||
    BaseballMemoCoverStyle.summer ||
    BaseballMemoCoverStyle.autumn ||
    BaseballMemoCoverStyle.winter => true,
    _ => false,
  };
}

/// 떡메북 내부 한 장의 기록 페이지
class BaseballMemoBookPage {
  final String id;
  final BaseballMemoData memoData;
  final List<DakkuLayer> dakkuLayers;
  final List<DakkuStroke> strokes;
  final DateTime updatedAt;

  const BaseballMemoBookPage({
    required this.id,
    required this.memoData,
    this.dakkuLayers = const [],
    this.strokes = const [],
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
    List<DakkuStroke>? strokes,
    DateTime? updatedAt,
  }) {
    return BaseballMemoBookPage(
      id: id ?? this.id,
      memoData: memoData ?? this.memoData,
      dakkuLayers: dakkuLayers ?? this.dakkuLayers,
      strokes: strokes ?? this.strokes,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'memoData': memoData.toJson(),
    'dakkuLayers': dakkuLayers.map((e) => e.toJson()).toList(),
    'strokes': strokes.map((e) => e.toJson()).toList(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory BaseballMemoBookPage.fromJson(Map<String, dynamic> json) {
    final rawMemo = json['memoData'];
    final rawLayers = json['dakkuLayers'];
    final rawStrokes = json['strokes'];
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
      strokes: rawStrokes is List
          ? rawStrokes
                .whereType<Map>()
                .map((e) => DakkuStroke.fromJson(Map<String, dynamic>.from(e)))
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
  final BaseballMemoCoverStyle coverStyle;
  final BaseballMemoType defaultMemoType;
  final int defaultPaperColorValue;
  final int defaultAccentColorValue;
  final String teamName;
  final int teamColorValue;
  final String? coverImageUrl;
  final List<BaseballMemoBookPage> pages;
  final DateTime createdAt;
  final DateTime updatedAt;

  const BaseballMemoBook({
    required this.id,
    required this.title,
    this.coverTheme = BaseballMemoCoverTheme.teamMatte,
    this.coverStyle = BaseballMemoCoverStyle.classicDiamond,
    this.defaultMemoType = BaseballMemoType.gingham,
    this.defaultPaperColorValue = 0xFFFFF5F7,
    this.defaultAccentColorValue = 0xFFD6335C,
    this.teamName = '',
    this.teamColorValue = 0xFFD6335C,
    this.coverImageUrl,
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
    BaseballMemoCoverStyle? coverStyle,
    BaseballMemoType? defaultMemoType,
    int? defaultPaperColorValue,
    int? defaultAccentColorValue,
    String? teamName,
    int? teamColorValue,
    String? coverImageUrl,
    bool clearCoverImage = false,
    List<BaseballMemoBookPage>? pages,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return BaseballMemoBook(
      id: id ?? this.id,
      title: title ?? this.title,
      coverTheme: coverTheme ?? this.coverTheme,
      coverStyle: coverStyle ?? this.coverStyle,
      defaultMemoType: defaultMemoType ?? this.defaultMemoType,
      defaultPaperColorValue:
          defaultPaperColorValue ?? this.defaultPaperColorValue,
      defaultAccentColorValue:
          defaultAccentColorValue ?? this.defaultAccentColorValue,
      teamName: teamName ?? this.teamName,
      teamColorValue: teamColorValue ?? this.teamColorValue,
      coverImageUrl: clearCoverImage
          ? null
          : (coverImageUrl ?? this.coverImageUrl),
      pages: pages ?? this.pages,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'coverTheme': coverTheme.name,
    'coverStyle': coverStyle.name,
    'defaultMemoType': defaultMemoType.name,
    'defaultPaperColorValue': defaultPaperColorValue,
    'defaultAccentColorValue': defaultAccentColorValue,
    'teamName': teamName,
    'teamColorValue': teamColorValue,
    'coverImageUrl': coverImageUrl,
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
    final coverStyleName = json['coverStyle']?.toString() ?? 'classicDiamond';
    final coverStyle = BaseballMemoCoverStyle.values.firstWhere(
      (e) => e.name == coverStyleName,
      orElse: () => BaseballMemoCoverStyle.classicDiamond,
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
      coverStyle: coverStyle,
      defaultMemoType: memoType,
      defaultPaperColorValue:
          (json['defaultPaperColorValue'] as num?)?.toInt() ?? 0xFFFFF5F7,
      defaultAccentColorValue:
          (json['defaultAccentColorValue'] as num?)?.toInt() ?? 0xFFD6335C,
      teamName: json['teamName']?.toString() ?? '',
      coverImageUrl: json['coverImageUrl']?.toString(),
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
