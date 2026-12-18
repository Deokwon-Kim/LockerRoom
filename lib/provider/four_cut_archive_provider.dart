import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:lockerroom/model/four_cut_item.dart';

/// 독립 야구네컷 저장 뷰 아카이브 관리 Provider (`users/{uid}/four_cuts`)
class FourCutArchiveProvider extends ChangeNotifier {
  static const int freeFourCutLimit = 15;

  final List<FourCutItem> _items = [];
  StreamSubscription<User?>? _authSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;
  bool _isLoading = false;
  bool _isSaving = false;
  String? _errorMessage;

  List<FourCutItem> get items => List.unmodifiable(_items);
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;
  int get count => _items.length;

  bool canSaveMore({required bool isPro, String? overwritingId}) {
    if (isPro) return true;
    if (overwritingId != null && overwritingId.isNotEmpty) return true;
    return _items.length < freeFourCutLimit;
  }

  int remainingFreeCount({required bool isPro}) {
    if (isPro) return -1;
    final rem = freeFourCutLimit - _items.length;
    return rem < 0 ? 0 : rem;
  }

  FourCutArchiveProvider() {
    _authSub = FirebaseAuth.instance.authStateChanges().listen((user) {
      if (user == null) {
        _sub?.cancel();
        _items.clear();
        _isLoading = false;
        notifyListeners();
      } else {
        listenToArchive(user.uid);
      }
    });
    final current = FirebaseAuth.instance.currentUser;
    if (current != null) {
      listenToArchive(current.uid);
    }
  }

  void listenToArchive(String uid) {
    _sub?.cancel();
    _isLoading = true;
    notifyListeners();

    _sub = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('four_cuts')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .listen(
          (snap) {
            _items
              ..clear()
              ..addAll(snap.docs.map(FourCutItem.fromDoc));
            _isLoading = false;
            notifyListeners();
          },
          onError: (e) {
            _isLoading = false;
            _errorMessage = '네컷 보관함을 불러오지 못했습니다: $e';
            notifyListeners();
          },
        );
  }

  FourCutItem? findById(String? id) {
    if (id == null || id.isEmpty) return null;
    for (final item in _items) {
      if (item.id == id) return item;
    }
    return null;
  }

  /// 스튜디오에서 [저장하기] 시 호출 — 기기 갤러리 저장 없이 앱 내 네컷 저장 뷰에만 저장
  Future<FourCutItem?> saveFourCut({
    String? existingId,
    required File compositeFile,
    required List<File?> cutPhotos,
    required String layout,
    required double aspectRatio,
    required String design,
    required String theme,
    required Map<String, dynamic> config,
    String teamName = '',
    String opponentName = '',
    String stadium = '',
    String gameDate = '',
    String? linkedAttendanceId,
  }) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      _errorMessage = '로그인이 필요합니다.';
      notifyListeners();
      return null;
    }

    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final col = FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('four_cuts');
      final isOverwrite = existingId != null && existingId.isNotEmpty;
      final docRef = isOverwrite ? col.doc(existingId) : col.doc();
      final docId = docRef.id;
      final ts = DateTime.now().millisecondsSinceEpoch;
      final storageRoot = FirebaseStorage.instance
          .ref()
          .child('four_cuts')
          .child(uid)
          .child(docId);

      // 1) 합성 결과 PNG 업로드
      final compositeRef = storageRoot.child('composite_$ts.png');
      final compositeFuture = compositeRef
          .putFile(compositeFile)
          .then((_) => compositeRef.getDownloadURL());

      // 2) 원본 컷(최대 6장) 병렬 업로드 (다시 꾸미기 복원용)
      final sourceFutures = List<Future<String>>.generate(6, (i) async {
        final file = i < cutPhotos.length ? cutPhotos[i] : null;
        if (file == null || !file.existsSync()) return '';
        try {
          final cutRef = storageRoot.child('cut_${i}_$ts.jpg');
          await cutRef.putFile(file);
          return await cutRef.getDownloadURL();
        } catch (e) {
          debugPrint('네컷 원본 컷 $i 업로드 실패: $e');
          return '';
        }
      });

      final compositeUrl = await compositeFuture;
      final sourceUrls = await Future.wait(sourceFutures);

      final existingItem = isOverwrite ? findById(docId) : null;
      final effectiveLinkedAttendanceId =
          linkedAttendanceId ?? existingItem?.linkedAttendanceId;

      final payload = <String, dynamic>{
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
        if (effectiveLinkedAttendanceId != null &&
            effectiveLinkedAttendanceId.isNotEmpty)
          'linkedAttendanceId': effectiveLinkedAttendanceId,
        'exportedToGallery': existingItem?.exportedToGallery ?? false,
        'updatedAt': FieldValue.serverTimestamp(),
        if (!isOverwrite) 'createdAt': FieldValue.serverTimestamp(),
      };

      await docRef.set(payload, SetOptions(merge: true));

      final savedItem = FourCutItem(
        id: docId,
        compositeUrl: compositeUrl,
        sourceUrls: sourceUrls,
        layout: layout,
        aspectRatio: aspectRatio,
        design: design,
        theme: theme,
        config: config,
        teamName: teamName,
        opponentName: opponentName,
        stadium: stadium,
        gameDate: gameDate,
        linkedAttendanceId: effectiveLinkedAttendanceId,
        exportedToGallery: existingItem?.exportedToGallery ?? false,
        createdAt: existingItem?.createdAt ?? DateTime.now(),
        updatedAt: DateTime.now(),
      );

      // 덮어쓰기 시 기존 직관기록과 연결돼 있다면 대표 이미지/설정 동기화
      if (effectiveLinkedAttendanceId != null &&
          effectiveLinkedAttendanceId.isNotEmpty) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('attendances')
            .doc(effectiveLinkedAttendanceId)
            .set({
              'imageUrls': [compositeUrl],
              'isFourCut': true,
              'fourCutSourceUrls': sourceUrls,
              'fourCutConfig': config,
              'linkedFourCutId': docId,
              'updatedAt': FieldValue.serverTimestamp(),
            }, SetOptions(merge: true));
      }

      _isSaving = false;
      notifyListeners();
      return savedItem;
    } catch (e) {
      _isSaving = false;
      _errorMessage = '네컷 저장 중 오류가 발생했습니다: $e';
      notifyListeners();
      return null;
    }
  }

  /// 별도의 [갤러리 저장] 실행 시 배지 표기를 위한 상태 기록
  Future<void> markExportedToGallery(String fourCutId) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || fourCutId.isEmpty) return;
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('four_cuts')
          .doc(fourCutId)
          .update({
            'exportedToGallery': true,
            'updatedAt': FieldValue.serverTimestamp(),
          });
    } catch (e) {
      debugPrint('갤러리 저장 상태 기록 실패: $e');
    }
  }

  Future<void> linkToAttendance({
    required String fourCutId,
    required String attendanceId,
  }) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || fourCutId.isEmpty || attendanceId.isEmpty) return;
    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('four_cuts')
        .doc(fourCutId)
        .update({
          'linkedAttendanceId': attendanceId,
          'updatedAt': FieldValue.serverTimestamp(),
        });
  }

  Future<void> deleteFourCut(
    FourCutItem item, {
    bool unlinkAttendance = true,
  }) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('four_cuts')
        .doc(item.id)
        .delete();

    // 직관기록과 연결돼 있었다면 직관기록의 링크 필드만 해제(기록 자체는 보존)
    if (unlinkAttendance && item.isLinkedToRecord) {
      try {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('attendances')
            .doc(item.linkedAttendanceId!)
            .update({
              'linkedFourCutId': FieldValue.delete(),
              'updatedAt': FieldValue.serverTimestamp(),
            });
      } catch (_) {}
    }

    // 연결된 직관기록이 없는 경우에만 Storage 파일 정리 (기록 이미지 손상 방지)
    if (!item.isLinkedToRecord) {
      final urls = [
        item.compositeUrl,
        ...item.sourceUrls.where((u) => u.isNotEmpty),
      ];
      for (final url in urls) {
        if (url.isEmpty) continue;
        try {
          await FirebaseStorage.instance.refFromURL(url).delete();
        } catch (_) {}
      }
    }
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _sub?.cancel();
    super.dispose();
  }
}
