import 'package:cloud_firestore/cloud_firestore.dart';

class FeatureMediaItem {
  final String type; // 'image' | 'video'
  final String url;
  final String caption;

  const FeatureMediaItem({
    required this.type,
    required this.url,
    this.caption = '',
  });

  bool get isVideo => type == 'video';

  factory FeatureMediaItem.fromMap(Map<String, dynamic> map) {
    return FeatureMediaItem(
      type: (map['type'] ?? 'image').toString(),
      url: (map['url'] ?? '').toString(),
      caption: (map['caption'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {'type': type, 'url': url, 'caption': caption};
  }
}

class FeatureAnnouncementItem {
  final String id;
  final String tabLabel;
  final String title;
  final String ctaLabel;
  final String ctaTarget;
  final String bgColorKey;
  final List<FeatureMediaItem> mediaItems;
  /// 병합된 캐러셀에서 각 슬라이드가 원래 공지의 제목/배지를 유지하기 위한 메타 필드 (Firestore 미저장)
  final String parentTitle;
  final String parentBadge;

  const FeatureAnnouncementItem({
    required this.id,
    required this.tabLabel,
    required this.title,
    this.ctaLabel = '',
    this.ctaTarget = '',
    this.bgColorKey = '',
    required this.mediaItems,
    this.parentTitle = '',
    this.parentBadge = '',
  });

  FeatureAnnouncementItem copyWithParentMeta({
    required String parentTitle,
    required String parentBadge,
  }) {
    return FeatureAnnouncementItem(
      id: id,
      tabLabel: tabLabel,
      title: title,
      ctaLabel: ctaLabel,
      ctaTarget: ctaTarget,
      bgColorKey: bgColorKey,
      mediaItems: mediaItems,
      parentTitle: parentTitle,
      parentBadge: parentBadge,
    );
  }

  factory FeatureAnnouncementItem.fromMap(Map<String, dynamic> map) {
    final rawMedia = map['mediaItems'] as List<dynamic>? ?? const [];
    return FeatureAnnouncementItem(
      id: (map['id'] ?? '').toString(),
      tabLabel: (map['tabLabel'] ?? map['title'] ?? '기능').toString(),
      title: (map['title'] ?? '').toString(),
      ctaLabel: (map['ctaLabel'] ?? '').toString(),
      ctaTarget: (map['ctaTarget'] ?? '').toString(),
      bgColorKey: (map['bgColorKey'] ?? '').toString(),
      mediaItems: rawMedia
          .whereType<Map<String, dynamic>>()
          .map(FeatureMediaItem.fromMap)
          .where((item) => item.url.isNotEmpty)
          .toList(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'tabLabel': tabLabel,
      'title': title,
      'ctaLabel': ctaLabel,
      'ctaTarget': ctaTarget,
      'bgColorKey': bgColorKey,
      'mediaItems': mediaItems.map((e) => e.toMap()).toList(),
    };
  }
}

class FeatureAnnouncementModel {
  /// Shorebird 패치 전용 공지 판별용 리비전 (패치 전용 공지 배포 시 +1)
  static const int kClientPatchRevision = 1;

  final String id;
  final bool isActive;
  final bool showOnlyPatched;
  final int minPatchRevision;
  final int priority;
  final String badge;
  final String title;
  final String targetVersion;
  final String updateMessage;
  final String displayType; // 'floating' | 'overlay'
  final String overlayBody;
  final List<FeatureAnnouncementItem> features;
  final List<String> mergedDismissKeys;
  final DateTime? createdAt;

  const FeatureAnnouncementModel({
    required this.id,
    required this.isActive,
    this.showOnlyPatched = false,
    this.minPatchRevision = 0,
    required this.priority,
    required this.badge,
    required this.title,
    this.targetVersion = '',
    this.updateMessage = '',
    this.displayType = 'floating',
    this.overlayBody = '',
    required this.features,
    this.mergedDismissKeys = const [],
    this.createdAt,
  });

  bool get isOverlay => displayType.trim().toLowerCase() == 'overlay';

  /// 현재 앱(패치 리비전)에서 이 공지를 노출해도 되는지 여부
  bool isVisibleForCurrentBuild() {
    if (showOnlyPatched) {
      return kClientPatchRevision >= minPatchRevision;
    }
    return isActive;
  }

  /// 두 버전 문자열(예: '1.3.0', '1.4.0')을 비교 (v1 < v2 이면 -1, 같으면 0, v1 > v2 이면 1)
  static int compareVersions(String v1, String v2) {
    List<int> parse(String v) {
      final clean = v
          .trim()
          .replaceFirst(RegExp(r'^[vV]'), '')
          .split('+')
          .first;
      return clean
          .split('.')
          .map(
            (part) => int.tryParse(part.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0,
          )
          .toList();
    }

    final a = parse(v1);
    final b = parse(v2);
    final maxLen = a.length > b.length ? a.length : b.length;
    for (int i = 0; i < maxLen; i++) {
      final av = i < a.length ? a[i] : 0;
      final bv = i < b.length ? b[i] : 0;
      if (av < bv) return -1;
      if (av > bv) return 1;
    }
    return 0;
  }

  /// 현재 앱 버전이 공지 대상 버전보다 낮아 스토어 업데이트가 필요한지 여부
  bool needsAppUpdate(String currentVersion) {
    if (targetVersion.trim().isEmpty || currentVersion.trim().isEmpty) {
      return false;
    }
    return compareVersions(currentVersion, targetVersion) < 0;
  }

  factory FeatureAnnouncementModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final rawFeatures = data['features'] as List<dynamic>? ?? const [];
    var parsedFeatures = rawFeatures
        .whereType<Map<String, dynamic>>()
        .map(FeatureAnnouncementItem.fromMap)
        .where(
          (f) =>
              f.mediaItems.isNotEmpty ||
              f.title.trim().isNotEmpty ||
              f.tabLabel.trim().isNotEmpty,
        )
        .toList();

    // 하위 호환: 단일 기능으로 top-level mediaItems만 있는 경우
    if (parsedFeatures.isEmpty && data['mediaItems'] is List) {
      final legacyMedia = (data['mediaItems'] as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .map(FeatureMediaItem.fromMap)
          .where((m) => m.url.isNotEmpty)
          .toList();
      if (legacyMedia.isNotEmpty) {
        parsedFeatures = [
          FeatureAnnouncementItem(
            id: doc.id,
            tabLabel: (data['title'] ?? '새 기능').toString(),
            title: (data['title'] ?? '').toString(),
            ctaLabel: (data['ctaLabel'] ?? '').toString(),
            ctaTarget: (data['ctaTarget'] ?? '').toString(),
            mediaItems: legacyMedia,
          ),
        ];
      }
    }

    final rawType = (data['displayType'] ?? 'floating')
        .toString()
        .trim()
        .toLowerCase();
    final displayType = rawType == 'overlay' ? 'overlay' : 'floating';

    final ts = data['createdAt'];
    return FeatureAnnouncementModel(
      id: doc.id,
      isActive: data['isActive'] == true,
      showOnlyPatched: data['showOnlyPatched'] == true,
      minPatchRevision: (data['minPatchRevision'] as num?)?.toInt() ?? 0,
      priority: (data['priority'] as num?)?.toInt() ?? 0,
      badge: (data['badge'] ?? 'NEW FEATURE').toString(),
      title: (data['title'] ?? '새로운 기능 안내').toString(),
      targetVersion: (data['targetVersion'] ?? '').toString().trim(),
      updateMessage: (data['updateMessage'] ?? '').toString().trim(),
      displayType: displayType,
      overlayBody: (data['overlayBody'] ?? '').toString().trim(),
      features: parsedFeatures,
      createdAt: ts is Timestamp ? ts.toDate() : null,
    );
  }
}
