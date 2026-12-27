import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:lockerroom/model/feature_announcement_model.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FeatureAnnouncementService {
  static const String _collection = 'feature_announcements';
  static const String _dismissedKey = 'dismissed_feature_announcement_ids';

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  static String dismissKeyFor(
    FeatureAnnouncementModel announcement, {
    required bool isOutdated,
  }) {
    if (isOutdated && announcement.targetVersion.isNotEmpty) {
      return '${announcement.id}_update_v${announcement.targetVersion}';
    }
    return announcement.id;
  }

  /// 현재 활성화된 공지 중 사용자가 '다시 보지 않기' 하지 않은 최상위 1건 반환
  Future<FeatureAnnouncementModel?> fetchActiveAnnouncement({
    String? currentVersion,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final dismissed = prefs.getStringList(_dismissedKey) ?? const <String>[];
      final appVersion =
          currentVersion ?? (await PackageInfo.fromPlatform()).version;

      // 구버전(미패치) 앱은 isActive == true 문서만 조회하므로,
      // showOnlyPatched == true(isActive == false) 공지는 패치된 앱에서만 노출된다.
      final snapshots = await Future.wait([
        _firestore
            .collection(_collection)
            .where('isActive', isEqualTo: true)
            .get(),
        _firestore
            .collection(_collection)
            .where('showOnlyPatched', isEqualTo: true)
            .get(),
      ]);

      final docMap = <String, DocumentSnapshot<Map<String, dynamic>>>{};
      for (final snap in snapshots) {
        for (final doc in snap.docs) {
          docMap[doc.id] = doc;
        }
      }

      final candidates = docMap.values
          .map(FeatureAnnouncementModel.fromFirestore)
          .where((a) {
            if (!a.isVisibleForCurrentBuild()) return false;
            final isOutdated = a.needsAppUpdate(appVersion);
            final hasFeatureMedia = a.features.any(
              (f) => f.mediaItems.isNotEmpty,
            );
            // 구버전 유저 또는 오버레이 공지는 사진이 없어도 노출, 플로팅 공지는 미디어가 있는 경우만 노출
            if (!isOutdated && !a.isOverlay && !hasFeatureMedia) return false;
            final key = dismissKeyFor(a, isOutdated: isOutdated);
            return !dismissed.contains(key);
          })
          .toList();

      if (candidates.isEmpty) return null;

      candidates.sort((a, b) {
        final pCmp = b.priority.compareTo(a.priority);
        if (pCmp != 0) return pCmp;
        final aDate = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bDate = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bDate.compareTo(aDate);
      });

      if (candidates.length == 1) {
        return candidates.first;
      }

      // 오버레이 공지나 구버전 업데이트 유도 공지가 최우선이면 단독으로 노출
      final top = candidates.first;
      if (top.isOverlay || top.needsAppUpdate(appVersion)) {
        return top;
      }

      // 여러 개의 플로팅 공지가 동시에 활성화된 경우(예: 기존 공지 + 패치 전용 공지),
      // 슬라이드(1, 2, 3...)로 한 번에 넘겨볼 수 있도록 features를 하나로 병합
      final floatingList = candidates
          .where(
            (a) =>
                !a.isOverlay &&
                !a.needsAppUpdate(appVersion) &&
                a.features.any((f) => f.mediaItems.isNotEmpty),
          )
          .toList();

      if (floatingList.isEmpty) return top;
      if (floatingList.length == 1) return floatingList.first;

      final mergedFeatures = <FeatureAnnouncementItem>[];
      final mergedKeys = <String>[];
      for (final a in floatingList) {
        mergedFeatures.addAll(
          a.features
              .where((f) => f.mediaItems.isNotEmpty)
              .map(
                (f) => f.copyWithParentMeta(
                  parentTitle: a.title,
                  parentBadge: a.badge,
                ),
              ),
        );
        mergedKeys.add(dismissKeyFor(a, isOutdated: false));
      }

      return FeatureAnnouncementModel(
        id: floatingList.map((a) => a.id).join('__'),
        isActive: true,
        priority: floatingList.first.priority,
        badge: floatingList.first.badge,
        title: floatingList.first.title,
        displayType: 'floating',
        features: mergedFeatures,
        mergedDismissKeys: mergedKeys,
        createdAt: floatingList.first.createdAt,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> dismissAnnouncement(String id) async {
    await dismissAnnouncements([id]);
  }

  Future<void> dismissAnnouncements(List<String> ids) async {
    if (ids.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final dismissed = List<String>.from(
      prefs.getStringList(_dismissedKey) ?? const <String>[],
    );
    var changed = false;
    for (final id in ids) {
      if (!dismissed.contains(id)) {
        dismissed.add(id);
        changed = true;
      }
    }
    if (changed) {
      await prefs.setStringList(_dismissedKey, dismissed);
    }
  }

  /// 관리자용 전체 목록 조회
  Future<List<FeatureAnnouncementModel>> fetchAllAnnouncements() async {
    final snapshot = await _firestore
        .collection(_collection)
        .orderBy('createdAt', descending: true)
        .get();
    return snapshot.docs.map(FeatureAnnouncementModel.fromFirestore).toList();
  }

  /// 사진 또는 동영상 파일을 Firebase Storage에 업로드 후 다운로드 URL 반환
  Future<String> uploadMediaFile(
    File file,
    String folderId, {
    required bool isVideo,
  }) async {
    final ext = isVideo ? 'mp4' : 'jpg';
    final fileName = '${DateTime.now().millisecondsSinceEpoch}.$ext';
    final ref = _storage
        .ref()
        .child('feature_announcements')
        .child(folderId)
        .child(fileName);

    final metadata = SettableMetadata(
      contentType: isVideo ? 'video/mp4' : 'image/jpeg',
    );
    await ref.putFile(file, metadata);
    return ref.getDownloadURL();
  }

  Future<void> createAnnouncement({
    required String docId,
    required String badge,
    required String title,
    required int priority,
    required bool isActive,
    bool showOnlyPatched = false,
    int minPatchRevision = 0,
    String targetVersion = '',
    String updateMessage = '',
    String displayType = 'floating',
    String overlayBody = '',
    required List<FeatureAnnouncementItem> features,
  }) async {
    await _firestore.collection(_collection).doc(docId).set({
      'badge': badge,
      'title': title,
      'priority': priority,
      // 패치 전용 공지는 미패치 구버전 노출 방지를 위해 isActive를 항상 false로 저장
      'isActive': showOnlyPatched ? false : isActive,
      'showOnlyPatched': showOnlyPatched,
      'minPatchRevision': showOnlyPatched ? minPatchRevision : 0,
      'targetVersion': targetVersion.trim(),
      'updateMessage': updateMessage.trim(),
      'displayType': displayType == 'overlay' ? 'overlay' : 'floating',
      'overlayBody': overlayBody.trim(),
      'features': features.map((f) => f.toMap()).toList(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateAnnouncement({
    required String docId,
    required String badge,
    required String title,
    required int priority,
    required bool isActive,
    bool showOnlyPatched = false,
    int minPatchRevision = 0,
    String targetVersion = '',
    String updateMessage = '',
    String displayType = 'floating',
    String overlayBody = '',
    required List<FeatureAnnouncementItem> features,
  }) async {
    await _firestore.collection(_collection).doc(docId).update({
      'badge': badge,
      'title': title,
      'priority': priority,
      'isActive': showOnlyPatched ? false : isActive,
      'showOnlyPatched': showOnlyPatched,
      'minPatchRevision': showOnlyPatched ? minPatchRevision : 0,
      'targetVersion': targetVersion.trim(),
      'updateMessage': updateMessage.trim(),
      'displayType': displayType == 'overlay' ? 'overlay' : 'floating',
      'overlayBody': overlayBody.trim(),
      'features': features.map((f) => f.toMap()).toList(),
    });
  }

  Future<void> toggleActive(String docId, bool isActive) async {
    await _firestore.collection(_collection).doc(docId).update({
      'isActive': isActive,
    });
  }

  Future<void> deleteAnnouncement(String docId) async {
    await _firestore.collection(_collection).doc(docId).delete();
  }
}
