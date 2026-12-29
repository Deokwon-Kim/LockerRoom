import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:lockerroom/const/firestore_constants.dart';
import 'package:lockerroom/model/baseball_memo_book_model.dart';
import 'package:lockerroom/model/dakku_layer_model.dart';
import 'package:lockerroom/model/four_cut_studio_models.dart';

class DevUsageStatItem {
  final String id;
  final String category;
  final String key;
  final String label;
  final int count;
  final int legacyCount;
  final Map<String, int> dailyCounts;
  final Map<String, int> legacyDailyCounts;

  const DevUsageStatItem({
    required this.id,
    required this.category,
    required this.key,
    required this.label,
    required this.count,
    this.legacyCount = 0,
    required this.dailyCounts,
    this.legacyDailyCounts = const {},
  });

  int get totalCount => count + legacyCount;

  int countForDays(int? days) {
    if (days == null) return totalCount;
    final cutoff = DateTime.now().subtract(Duration(days: days - 1));
    final cutoffKey = formatDayKey(cutoff);
    var sum = 0;
    for (final entry in dailyCounts.entries) {
      if (entry.key.compareTo(cutoffKey) >= 0) {
        sum += entry.value;
      }
    }
    for (final entry in legacyDailyCounts.entries) {
      if (entry.key.compareTo(cutoffKey) >= 0) {
        sum += entry.value;
      }
    }
    return sum;
  }

  static String formatDayKey(DateTime dt) {
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
  }

  factory DevUsageStatItem.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    return DevUsageStatItem(
      id: doc.id,
      category: data['category']?.toString() ?? '',
      key: data['key']?.toString() ?? '',
      label: data['label']?.toString() ?? '',
      count: (data['count'] as num?)?.toInt() ?? 0,
      legacyCount: (data['legacyCount'] as num?)?.toInt() ?? 0,
      dailyCounts: _parseDailyMap(data['dailyCounts']),
      legacyDailyCounts: _parseDailyMap(data['legacyDailyCounts']),
    );
  }

  static Map<String, int> _parseDailyMap(dynamic raw) {
    final map = <String, int>{};
    if (raw is Map) {
      for (final entry in raw.entries) {
        final v = entry.value;
        if (v is num) {
          map[entry.key.toString()] = v.toInt();
        }
      }
    }
    return map;
  }
}

class DevSyncMeta {
  final DateTime? lastSyncedAt;
  final DateTime? backfillCutoffAt;
  final int diaryBooks;
  final int diarySheets;
  final int attendances;
  final int fourCuts;
  final int quizzes;
  final int mockExams;

  const DevSyncMeta({
    this.lastSyncedAt,
    this.backfillCutoffAt,
    this.diaryBooks = 0,
    this.diarySheets = 0,
    this.attendances = 0,
    this.fourCuts = 0,
    this.quizzes = 0,
    this.mockExams = 0,
  });

  factory DevSyncMeta.fromMap(Map<String, dynamic> data) {
    return DevSyncMeta(
      lastSyncedAt: _parseDate(data['lastSyncedAt']),
      backfillCutoffAt: _parseDate(data['backfillCutoffAt']),
      diaryBooks: (data['diaryBooks'] as num?)?.toInt() ?? 0,
      diarySheets: (data['diarySheets'] as num?)?.toInt() ?? 0,
      attendances: (data['attendances'] as num?)?.toInt() ?? 0,
      fourCuts: (data['fourCuts'] as num?)?.toInt() ?? 0,
      quizzes: (data['quizzes'] as num?)?.toInt() ?? 0,
      mockExams: (data['mockExams'] as num?)?.toInt() ?? 0,
    );
  }

  static DateTime? _parseDate(dynamic v) {
    if (v is Timestamp) return v.toDate();
    if (v is String) return DateTime.tryParse(v);
    return null;
  }
}

class _MutableBucket {
  final String category;
  final String key;
  final String label;
  int count = 0;
  final Map<String, int> dailyCounts = {};

  _MutableBucket({
    required this.category,
    required this.key,
    required this.label,
  });

  void add(DateTime? dt) {
    count++;
    if (dt != null) {
      final dayKey = DevUsageStatItem.formatDayKey(dt);
      dailyCounts[dayKey] = (dailyCounts[dayKey] ?? 0) + 1;
    }
  }
}

class DevAnalyticsService {
  DevAnalyticsService._();
  static final DevAnalyticsService instance = DevAnalyticsService._();

  static const String collectionName = 'dev_usage_stats';
  static const String metaDocId = '_sync_meta';

  static String _sanitizeId(String raw) {
    return raw.trim().replaceAll(RegExp(r'[^a-zA-Z0-9_가-힣-]'), '_');
  }

  static String _docIdFor(String category, String key) {
    return '${_sanitizeId(category)}__${_sanitizeId(key)}';
  }

  Future<void> logUsage({
    required String category,
    required String key,
    required String label,
  }) async {
    try {
      if (FirebaseAuth.instance.currentUser == null) return;
      final cleanKey = key.trim();
      if (cleanKey.isEmpty) return;

      final now = DateTime.now();
      final dayKey = DevUsageStatItem.formatDayKey(now);
      final docId = _docIdFor(category, cleanKey);

      await FirebaseFirestore.instance
          .collection(collectionName)
          .doc(docId)
          .set({
            'category': category,
            'key': cleanKey,
            'label': label.trim().isEmpty ? cleanKey : label.trim(),
            'count': FieldValue.increment(1),
            'dailyCounts': {dayKey: FieldValue.increment(1)},
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('[DevAnalyticsService] logUsage skipped: $e');
    }
  }

  Future<List<DevUsageStatItem>> fetchAllStats() async {
    final snap = await FirebaseFirestore.instance
        .collection(collectionName)
        .get();
    return snap.docs
        .where((doc) => doc.id != metaDocId)
        .map(DevUsageStatItem.fromDoc)
        .toList();
  }

  Future<DevSyncMeta?> fetchSyncMeta() async {
    final doc = await FirebaseFirestore.instance
        .collection(collectionName)
        .doc(metaDocId)
        .get();
    if (!doc.exists || doc.data() == null) return null;
    return DevSyncMeta.fromMap(doc.data()!);
  }

  /// 기존 Firestore 데이터(다이어리, 직관기록, 야구네컷, 퀴즈)를 집계해
  /// `legacyCount` / `legacyDailyCounts`에 멱등(중복 없이) 반영합니다.
  Future<DevSyncMeta> syncHistoricalData({
    void Function(String status)? onProgress,
  }) async {
    final firestore = FirebaseFirestore.instance;
    final metaRef = firestore.collection(collectionName).doc(metaDocId);
    final metaSnap = await metaRef.get();

    // 최초 동기화 시점 이후 생성분은 실시간 logUsage로 집계되므로
    // cutoffAt 이전 데이터만 legacy로 반영해 중복 집계를 방지합니다.
    DateTime cutoffAt;
    final existingCutoff = metaSnap.data()?['backfillCutoffAt'];
    if (existingCutoff is Timestamp) {
      cutoffAt = existingCutoff.toDate();
    } else if (existingCutoff is String &&
        DateTime.tryParse(existingCutoff) != null) {
      cutoffAt = DateTime.parse(existingCutoff);
    } else {
      cutoffAt = DateTime.now();
    }

    final buckets = <String, _MutableBucket>{};

    void record(String category, String key, String label, DateTime? dt) {
      final cleanKey = key.trim();
      if (cleanKey.isEmpty) return;
      final docId = _docIdFor(category, cleanKey);
      final bucket = buckets.putIfAbsent(
        docId,
        () => _MutableBucket(
          category: category,
          key: cleanKey,
          label: label.trim().isEmpty ? cleanKey : label.trim(),
        ),
      );
      bucket.add(dt);
    }

    // 1. 다이어리 (users/{uid}/memoBooks)
    onProgress?.call('다이어리 표지·속지 집계 중...');
    var diaryBooksCount = 0;
    var diarySheetsCount = 0;
    final memoSnap = await firestore.collectionGroup('memoBooks').get();
    for (final doc in memoSnap.docs) {
      final data = doc.data();
      final bookDt =
          _parseAnyDate(data['createdAt']) ?? _parseAnyDate(data['updatedAt']);
      if (bookDt == null || !bookDt.isAfter(cutoffAt)) {
        final styleKey = (data['coverStyle'] ?? 'classicDiamond').toString();
        final styleLabel = BaseballMemoCoverStyle.values
                .where((e) => e.name == styleKey)
                .map((e) => e.label)
                .firstOrNull ??
            styleKey;
        record('diary_cover', styleKey, styleLabel, bookDt);
        diaryBooksCount++;
      }

      final pages = data['pages'];
      if (pages is List) {
        for (final rawPage in pages) {
          if (rawPage is! Map) continue;
          final pageDt = _parseAnyDate(rawPage['updatedAt']) ?? bookDt;
          if (pageDt != null && pageDt.isAfter(cutoffAt)) continue;
          final memoData = rawPage['memoData'];
          if (memoData is! Map) continue;
          final typeKey = (memoData['type'] ?? '').toString();
          if (typeKey.isEmpty) continue;
          final typeLabel = BaseballMemoType.values
                  .where((e) => e.name == typeKey)
                  .map((e) => e.label)
                  .firstOrNull ??
              typeKey;
          record('diary_sheet', typeKey, typeLabel, pageDt);
          diarySheetsCount++;
        }
      }
    }

    // 2. 직관 기록 & 야구네컷 (users/{uid}/attendances)
    onProgress?.call('직관 기록·야구네컷 집계 중...');
    var attendancesCount = 0;
    var fourCutsCount = 0;
    final attSnap = await firestore.collectionGroup('attendances').get();
    for (final doc in attSnap.docs) {
      final data = doc.data();
      final dt =
          _parseAnyDate(data['createdAt']) ??
          _parseAnyDate(data['updatedAt']) ??
          _parseAttendanceDate(data['date']?.toString());

      final fourCutForLayout = data['fourCutConfig'];
      if (fourCutForLayout is Map) {
        final layoutOnly = (fourCutForLayout['layout'] ?? '').toString().trim();
        if (layoutOnly.isNotEmpty) {
          record(
            'four_cut_layout',
            layoutOnly,
            _fourCutLayoutLabel(layoutOnly),
            dt,
          );
        }
      }

      if (dt != null && dt.isAfter(cutoffAt)) continue;

      record('intuition_source', 'legacy', '기존 기록 (미분류)', dt);
      attendancesCount++;

      final stadium = (data['stadium'] ?? '').toString().trim();
      if (stadium.isNotEmpty) {
        record('intuition_stadium', stadium, stadium, dt);
      }

      final fourCut = data['fourCutConfig'];
      if (fourCut is Map) {
        final layout = (fourCut['layout'] ?? '').toString().trim();
        final theme = (fourCut['theme'] ?? '').toString().trim();
        if (layout.isNotEmpty && theme.isNotEmpty) {
          final key = '${layout}_$theme';
          final label = '${_fourCutLayoutLabel(layout)} · ${_fourCutThemeLabel(theme)}';
          record('four_cut', key, label, dt);
          fourCutsCount++;
        }
        final design = (fourCut['design'] ?? '').toString().trim();
        if (design.isNotEmpty) {
          record('four_cut_design', design, _fourCutDesignLabel(design), dt);
        }
      }
    }

    // 2-1. 독립 야구네컷 보관함 (users/{uid}/four_cuts)
    onProgress?.call('야구네컷 보관함 집계 중...');
    final fourCutSnap = await firestore.collectionGroup('four_cuts').get();
    for (final doc in fourCutSnap.docs) {
      final data = doc.data();
      final linkedAttId = (data['linkedAttendanceId'] ?? '').toString().trim();
      if (linkedAttId.isNotEmpty) continue; // attendances에서 이미 집계된 건 중복 제외

      final dt =
          _parseAnyDate(data['createdAt']) ??
          _parseAnyDate(data['updatedAt']) ??
          _parseAttendanceDate(data['gameDate']?.toString());

      final layout = (data['layout'] ?? '').toString().trim();
      final theme = (data['theme'] ?? '').toString().trim();
      final design = (data['design'] ?? '').toString().trim();

      // four_cut_layout은 신규 지표이므로 cutoffAt 이후 데이터까지 전부 반영
      if (layout.isNotEmpty) {
        record('four_cut_layout', layout, _fourCutLayoutLabel(layout), dt);
      }

      if (dt != null && dt.isAfter(cutoffAt)) continue;

      if (layout.isNotEmpty && theme.isNotEmpty) {
        final key = '${layout}_$theme';
        final label =
            '${_fourCutLayoutLabel(layout)} · ${_fourCutThemeLabel(theme)}';
        record('four_cut', key, label, dt);
        fourCutsCount++;
      }
      if (design.isNotEmpty) {
        record('four_cut_design', design, _fourCutDesignLabel(design), dt);
      }
    }

    // 3. 퀴즈 기록 (quiz_results/{uid}/results)
    onProgress?.call('퀴즈 기록 집계 중...');
    var quizzesCount = 0;
    final quizSnap = await firestore.collectionGroup('results').get();
    for (final doc in quizSnap.docs) {
      final data = doc.data();
      final dt =
          _parseAnyDate(data['createdAt']) ?? _parseAnyDate(data['timestamp']);
      if (dt != null && dt.isAfter(cutoffAt)) continue;

      final mode = (data['mode'] ?? 'normal').toString().trim();
      final modeLabel = switch (mode) {
        'threeOut' => '3아웃 서바이벌',
        'review' => '오답 복습',
        _ => '일반 모드',
      };
      record('quiz_mode', mode, modeLabel, dt);

      final category = (data['category'] ?? '일반').toString().trim();
      if (category.isNotEmpty) {
        record('quiz_category', category, category, dt);
      }

      final teamName = (data['teamName'] ?? '').toString().trim();
      if (teamName.isNotEmpty) {
        record('quiz_team', teamName, teamName, dt);
      }
      quizzesCount++;
    }

    // 3-1. 구단별·국가대표 모의고사 기록 (mock_exam_rankings/{season_team}/entries)
    onProgress?.call('모의고사 기록 집계 중...');
    var mockExamsCount = 0;
    try {
      final mockSnap = await firestore.collectionGroup('entries').get();
      for (final doc in mockSnap.docs) {
        final rootColId = doc.reference.parent.parent?.parent.id;
        if (rootColId != FirestoreConstants.mockExamRankings) continue;
        final data = doc.data();
        final dt =
            _parseAnyDate(data['submittedAt']) ??
            _parseAnyDate(data['updatedAt']) ??
            _parseAnyDate(data['createdAt']);
        if (dt != null && dt.isAfter(cutoffAt)) continue;

        final teamName = (data['teamName'] ?? '').toString().trim();
        final grade = (data['grade'] ?? '').toString().trim();

        record('quiz_mode', 'mock_exam', '구단별 모의고사', dt);
        record('quiz_category', '모의고사', '모의고사', dt);
        if (teamName.isNotEmpty) {
          record('mock_exam_team', teamName, teamName, dt);
          record('quiz_team', teamName, teamName, dt);
        }
        if (grade.isNotEmpty) {
          record('mock_exam_grade', grade, grade, dt);
        }
        mockExamsCount++;
      }
    } catch (e) {
      debugPrint('[DevAnalyticsService] mock_exam backfill skipped: $e');
    }

    // 4. Firestore 일괄 반영 (400건 단위 WriteBatch)
    onProgress?.call('통계 저장 중...');
    final colRef = firestore.collection(collectionName);
    final entries = buckets.entries.toList();
    for (var i = 0; i < entries.length; i += 400) {
      final chunk = entries.sublist(i, (i + 400).clamp(0, entries.length));
      final batch = firestore.batch();
      for (final entry in chunk) {
        final b = entry.value;
        batch.set(colRef.doc(entry.key), {
          'category': b.category,
          'key': b.key,
          'label': b.label,
          'legacyCount': b.count,
          'legacyDailyCounts': b.dailyCounts,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
      await batch.commit();
    }

    final now = DateTime.now();
    await metaRef.set({
      'lastSyncedAt': Timestamp.fromDate(now),
      'backfillCutoffAt': Timestamp.fromDate(cutoffAt),
      'diaryBooks': diaryBooksCount,
      'diarySheets': diarySheetsCount,
      'attendances': attendancesCount,
      'fourCuts': fourCutsCount,
      'quizzes': quizzesCount,
      'mockExams': mockExamsCount,
    }, SetOptions(merge: true));

    return DevSyncMeta(
      lastSyncedAt: now,
      backfillCutoffAt: cutoffAt,
      diaryBooks: diaryBooksCount,
      diarySheets: diarySheetsCount,
      attendances: attendancesCount,
      fourCuts: fourCutsCount,
      quizzes: quizzesCount,
      mockExams: mockExamsCount,
    );
  }

  static DateTime? _parseAnyDate(dynamic raw) {
    if (raw is Timestamp) return raw.toDate();
    if (raw is String) return DateTime.tryParse(raw);
    if (raw is int) return DateTime.fromMillisecondsSinceEpoch(raw);
    return null;
  }

  static DateTime? _parseAttendanceDate(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final normalized = raw.trim().replaceAll('.', '-');
    return DateTime.tryParse(normalized);
  }

  static String _fourCutDesignLabel(String key) {
    for (final d in FourCutFrameDesign.values) {
      if (d.name == key) return d.label;
    }
    return key;
  }

  static String _fourCutLayoutLabel(String key) {
    return switch (key) {
      'strip1x3' => '1×3 스트립',
      'strip' => '1×4 스트립',
      'grid' => '2×2 그리드',
      'gridStaggered' => '스태거드 2×2',
      'grid2x3' => '2×3 그리드',
      'landscape2x2' => '가로 2×2',
      'landscape1plus3' => '가로 1+3',
      _ => key,
    };
  }

  static String _fourCutThemeLabel(String key) {
    return switch (key) {
      'team' => '구단 컬러',
      'pastel' => '파스텔',
      'white' => '클린 화이트',
      'cream' => '레트로 크림',
      'dark' => '다크 필름',
      _ => key,
    };
  }
}
