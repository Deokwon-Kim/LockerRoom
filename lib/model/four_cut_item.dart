import 'package:cloud_firestore/cloud_firestore.dart';

/// 독립 야구네컷 저장 뷰 아카이브 아이템 모델 (`users/{uid}/four_cuts/{id}`)
class FourCutItem {
  final String id;
  final String compositeUrl;
  final List<String> sourceUrls;
  final String layout;
  final double aspectRatio;
  final String design;
  final String theme;
  final Map<String, dynamic> config;
  final String teamName;
  final String opponentName;
  final String stadium;
  final String gameDate;
  final String? linkedAttendanceId;
  final bool exportedToGallery;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const FourCutItem({
    required this.id,
    required this.compositeUrl,
    this.sourceUrls = const [],
    this.layout = 'grid',
    this.aspectRatio = 0.67,
    this.design = 'classic',
    this.theme = 'team',
    this.config = const {},
    this.teamName = '',
    this.opponentName = '',
    this.stadium = '',
    this.gameDate = '',
    this.linkedAttendanceId,
    this.exportedToGallery = false,
    this.createdAt,
    this.updatedAt,
  });

  bool get isLinkedToRecord =>
      linkedAttendanceId != null && linkedAttendanceId!.trim().isNotEmpty;

  String get caption {
    final c = config['comment']?.toString().trim() ?? '';
    return c;
  }

  String get displayTitle {
    if (caption.isNotEmpty) return caption;
    if (teamName.isNotEmpty && opponentName.isNotEmpty) {
      return '$teamName vs $opponentName';
    }
    if (teamName.isNotEmpty) return '$teamName inning film';
    return '나의 inning film';
  }

  String get layoutDisplayLabel => switch (layout) {
    'strip1x3' => '1×3 스트립',
    'strip' => '1×4 스트립',
    'grid' => '2×2 그리드',
    'gridStaggered' => '스태거드 2×2',
    'grid2x3' => '2×3 그리드',
    'landscape2x2' => '가로 2×2',
    'landscape1plus3' => '가로 1+3',
    _ => 'inning film',
  };

  factory FourCutItem.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    return FourCutItem.fromMap(data, docId: doc.id);
  }

  factory FourCutItem.fromMap(Map<String, dynamic> data, {String? docId}) {
    final rawSources = data['sourceUrls'];
    final parsedSources = rawSources is List
        ? rawSources.map((e) => e?.toString() ?? '').toList()
        : const <String>[];
    final rawConfig = data['config'];
    final parsedConfig = rawConfig is Map
        ? Map<String, dynamic>.from(rawConfig)
        : const <String, dynamic>{};
    final layout = data['layout']?.toString() ?? 'grid';
    final rawRatio = (data['aspectRatio'] as num?)?.toDouble();
    final safeRatio = (rawRatio != null && rawRatio > 0.1 && rawRatio < 5.0)
        ? rawRatio
        : defaultAspectRatioForLayout(layout);

    return FourCutItem(
      id: docId ?? data['id']?.toString() ?? '',
      compositeUrl: data['compositeUrl']?.toString() ?? '',
      sourceUrls: parsedSources,
      layout: layout,
      aspectRatio: safeRatio,
      design: data['design']?.toString() ?? 'classic',
      theme: data['theme']?.toString() ?? 'team',
      config: parsedConfig,
      teamName: data['teamName']?.toString() ?? '',
      opponentName: data['opponentName']?.toString() ?? '',
      stadium: data['stadium']?.toString() ?? '',
      gameDate: data['gameDate']?.toString() ?? '',
      linkedAttendanceId: data['linkedAttendanceId']?.toString(),
      exportedToGallery: data['exportedToGallery'] as bool? ?? false,
      createdAt: data['createdAt'] is Timestamp
          ? (data['createdAt'] as Timestamp).toDate()
          : null,
      updatedAt: data['updatedAt'] is Timestamp
          ? (data['updatedAt'] as Timestamp).toDate()
          : null,
    );
  }

  Map<String, dynamic> toMap() => {
    'compositeUrl': compositeUrl,
    'sourceUrls': sourceUrls,
    'layout': layout,
    'aspectRatio': aspectRatio,
    'design': design,
    'theme': theme,
    'config': config,
    'teamName': teamName,
    'opponentName': opponentName,
    'stadium': stadium,
    'gameDate': gameDate,
    if (linkedAttendanceId != null && linkedAttendanceId!.isNotEmpty)
      'linkedAttendanceId': linkedAttendanceId,
    'exportedToGallery': exportedToGallery,
  };

  FourCutItem copyWith({
    String? compositeUrl,
    List<String>? sourceUrls,
    String? layout,
    double? aspectRatio,
    String? design,
    String? theme,
    Map<String, dynamic>? config,
    String? teamName,
    String? opponentName,
    String? stadium,
    String? gameDate,
    String? linkedAttendanceId,
    bool clearLinkedAttendanceId = false,
    bool? exportedToGallery,
    DateTime? updatedAt,
  }) {
    return FourCutItem(
      id: id,
      compositeUrl: compositeUrl ?? this.compositeUrl,
      sourceUrls: sourceUrls ?? this.sourceUrls,
      layout: layout ?? this.layout,
      aspectRatio: aspectRatio ?? this.aspectRatio,
      design: design ?? this.design,
      theme: theme ?? this.theme,
      config: config ?? this.config,
      teamName: teamName ?? this.teamName,
      opponentName: opponentName ?? this.opponentName,
      stadium: stadium ?? this.stadium,
      gameDate: gameDate ?? this.gameDate,
      linkedAttendanceId: clearLinkedAttendanceId
          ? null
          : (linkedAttendanceId ?? this.linkedAttendanceId),
      exportedToGallery: exportedToGallery ?? this.exportedToGallery,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static double defaultAspectRatioForLayout(String layout) => switch (layout) {
    'strip' || 'strip1x3' => 0.34,
    'grid' || 'gridStaggered' || 'grid2x3' => 0.67,
    'landscape2x2' || 'landscape1plus3' => 1.38,
    _ => 0.67,
  };
}
