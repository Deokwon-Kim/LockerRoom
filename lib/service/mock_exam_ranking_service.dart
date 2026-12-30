import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:lockerroom/const/firestore_constants.dart';

class MockExamRankingEntry {
  final String uid;
  final String nickname;
  final String teamName;
  final int score;
  final int correct;
  final int total;
  final String grade;
  final int elapsedMs;
  final DateTime submittedAt;
  final int rank;
  final String? equippedBadgeId;

  const MockExamRankingEntry({
    required this.uid,
    required this.nickname,
    required this.teamName,
    required this.score,
    required this.correct,
    required this.total,
    required this.grade,
    required this.elapsedMs,
    required this.submittedAt,
    this.rank = 0,
    this.equippedBadgeId,
  });

  factory MockExamRankingEntry.fromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc, {
    int rank = 0,
  }) {
    final d = doc.data() ?? const {};
    final ts = d['submittedAt'];
    return MockExamRankingEntry(
      uid: (d['uid'] as String?) ?? doc.id,
      nickname: (d['nickname'] as String?) ?? 'ilu 직관러',
      teamName: (d['teamName'] as String?) ?? '',
      score: (d['score'] as num?)?.toInt() ?? 0,
      correct: (d['correct'] as num?)?.toInt() ?? 0,
      total: (d['total'] as num?)?.toInt() ?? 19,
      grade: (d['grade'] as String?) ?? '5등급',
      elapsedMs: (d['elapsedMs'] as num?)?.toInt() ?? 0,
      submittedAt: ts is Timestamp ? ts.toDate() : DateTime.now(),
      rank: rank,
      equippedBadgeId: d['equippedBadgeId'] as String?,
    );
  }

  MockExamRankingEntry copyWith({int? rank, String? equippedBadgeId}) {
    return MockExamRankingEntry(
      uid: uid,
      nickname: nickname,
      teamName: teamName,
      score: score,
      correct: correct,
      total: total,
      grade: grade,
      elapsedMs: elapsedMs,
      submittedAt: submittedAt,
      rank: rank ?? this.rank,
      equippedBadgeId: equippedBadgeId ?? this.equippedBadgeId,
    );
  }
}

enum MockExamSubmitStatus {
  firstRecord,
  newBest,
  keptPrevious,
}

class MockExamSubmitResult {
  final MockExamSubmitStatus status;
  final MockExamRankingEntry bestEntry;
  final int rank;
  final int totalCount;
  final int topPercent;
  final List<String> newlyUnlockedBadges;

  const MockExamSubmitResult({
    required this.status,
    required this.bestEntry,
    required this.rank,
    required this.totalCount,
    required this.topPercent,
    this.newlyUnlockedBadges = const [],
  });
}

class MockExamBadgeState {
  final Set<String> unlockedIds;
  final String? equippedId;

  const MockExamBadgeState({
    required this.unlockedIds,
    this.equippedId,
  });
}

class MockExamLeaderboardData {
  final List<MockExamRankingEntry> entries;
  final MockExamRankingEntry? myEntry;
  final int totalCount;
  final int topPercent;

  const MockExamLeaderboardData({
    required this.entries,
    required this.myEntry,
    required this.totalCount,
    required this.topPercent,
  });
}

class MockExamAttempt {
  final String id;
  final String teamName;
  final int score;
  final int correct;
  final int total;
  final String grade;
  final int elapsedMs;
  final bool isNewBest;
  final DateTime submittedAt;

  const MockExamAttempt({
    required this.id,
    required this.teamName,
    required this.score,
    required this.correct,
    required this.total,
    required this.grade,
    required this.elapsedMs,
    required this.isNewBest,
    required this.submittedAt,
  });

  factory MockExamAttempt.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    final ts = d['submittedAt'];
    return MockExamAttempt(
      id: doc.id,
      teamName: (d['teamName'] as String?) ?? '',
      score: (d['score'] as num?)?.toInt() ?? 0,
      correct: (d['correct'] as num?)?.toInt() ?? 0,
      total: (d['total'] as num?)?.toInt() ?? 19,
      grade: (d['grade'] as String?) ?? '5등급',
      elapsedMs: (d['elapsedMs'] as num?)?.toInt() ?? 0,
      isNewBest: (d['isNewBest'] as bool?) ?? false,
      submittedAt: ts is Timestamp ? ts.toDate() : DateTime.now(),
    );
  }
}

class MockExamRankingService {
  static const String seasonKey = '2026';

  static String formatElapsed(int elapsedMs) {
    final totalSec = max(1, (elapsedMs / 1000).round());
    final m = totalSec ~/ 60;
    final s = totalSec % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  static int calcTopPercent(int rank, int totalCount) {
    if (totalCount <= 0 || rank <= 0) return 100;
    return max(1, ((rank / totalCount) * 100).ceil());
  }

  static CollectionReference<Map<String, dynamic>> _entriesRef(
    String teamName,
  ) {
    final teamKey = teamName.replaceAll(' ', '');
    return FirebaseFirestore.instance
        .collection(FirestoreConstants.mockExamRankings)
        .doc('${seasonKey}_$teamKey')
        .collection('entries');
  }

  static int _compareEntries(MockExamRankingEntry a, MockExamRankingEntry b) {
    final scoreCmp = b.score.compareTo(a.score);
    if (scoreCmp != 0) return scoreCmp;
    final timeCmp = a.elapsedMs.compareTo(b.elapsedMs);
    if (timeCmp != 0) return timeCmp;
    return a.submittedAt.compareTo(b.submittedAt);
  }

  /// 최고 점수 갱신 방식:
  /// - 첫 기록이면 저장
  /// - 점수가 높거나, 동점일 때 풀이 시간이 더 짧으면 갱신
  /// - 그렇지 않으면 기존 최고 기록 유지
  static Future<MockExamSubmitResult> submitAttempt({
    required String uid,
    required String nickname,
    required String teamName,
    required int score,
    required int correct,
    required int total,
    required String grade,
    required int elapsedMs,
  }) async {
    final safeElapsedMs = max(1000, elapsedMs);
    final ref = _entriesRef(teamName);
    final docRef = ref.doc(uid);

    late MockExamSubmitStatus status;
    late MockExamRankingEntry best;

    await FirebaseFirestore.instance.runTransaction((tx) async {
      final snap = await tx.get(docRef);
      final now = DateTime.now();
      if (!snap.exists) {
        status = MockExamSubmitStatus.firstRecord;
        best = MockExamRankingEntry(
          uid: uid,
          nickname: nickname,
          teamName: teamName,
          score: score,
          correct: correct,
          total: total,
          grade: grade,
          elapsedMs: safeElapsedMs,
          submittedAt: now,
        );
        tx.set(docRef, {
          'uid': uid,
          'nickname': nickname,
          'teamName': teamName,
          'score': score,
          'correct': correct,
          'total': total,
          'grade': grade,
          'elapsedMs': safeElapsedMs,
          'submittedAt': FieldValue.serverTimestamp(),
        });
      } else {
        final prev = MockExamRankingEntry.fromDoc(snap);
        final isBetter = score > prev.score ||
            (score == prev.score && safeElapsedMs < prev.elapsedMs);
        if (isBetter) {
          status = MockExamSubmitStatus.newBest;
          best = MockExamRankingEntry(
            uid: uid,
            nickname: nickname,
            teamName: teamName,
            score: score,
            correct: correct,
            total: total,
            grade: grade,
            elapsedMs: safeElapsedMs,
            submittedAt: now,
          );
          tx.set(docRef, {
            'uid': uid,
            'nickname': nickname,
            'teamName': teamName,
            'score': score,
            'correct': correct,
            'total': total,
            'grade': grade,
            'elapsedMs': safeElapsedMs,
            'submittedAt': FieldValue.serverTimestamp(),
          });
        } else {
          status = MockExamSubmitStatus.keptPrevious;
          best = prev;
        }
      }
    });

    // 개인 응시 기록장(attempts)에 모든 응시 이력 저장 (테스트 모드 자동 분기)
    await FirebaseFirestore.instance
        .collection(FirestoreConstants.mockExamHistory)
        .doc(uid)
        .collection('attempts')
        .add({
      'teamName': teamName,
      'score': score,
      'correct': correct,
      'total': total,
      'grade': grade,
      'elapsedMs': safeElapsedMs,
      'isNewBest': status == MockExamSubmitStatus.firstRecord ||
          status == MockExamSubmitStatus.newBest,
      'submittedAt': FieldValue.serverTimestamp(),
    });

    final leaderboard = await fetchLeaderboard(teamName: teamName, myUid: uid);
    final myRank = leaderboard.myEntry?.rank ?? 1;
    final totalCount = max(1, leaderboard.totalCount);
    final topPercent = calcTopPercent(myRank, totalCount);

    // 모의고사 전용 뱃지 해금 판정 (티어 점수와 완전 분리)
    final newlyUnlocked = <String>[];
    try {
      final userHistoryDoc = FirebaseFirestore.instance
          .collection(FirestoreConstants.mockExamHistory)
          .doc(uid);
      final attemptsSnap = await userHistoryDoc.collection('attempts').get();
      final totalAttempts = attemptsSnap.docs.length;
      final metaSnap = await userHistoryDoc.get();
      final metaData = metaSnap.data() ?? const {};
      final prevBadges = ((metaData['badges'] as List?) ?? const [])
          .map((e) => e.toString())
          .toSet();
      final nextBadges = Set<String>.from(prevBadges);

      void unlock(String id, bool cond) {
        if (cond && nextBadges.add(id)) {
          newlyUnlocked.add(id);
        }
      }

      unlock('mock_first', totalAttempts >= 1);
      unlock('mock_five', totalAttempts >= 5);
      unlock('mock_grade1', score >= 92);
      unlock('mock_perfect', total > 0 && correct == total);
      unlock('mock_top1', myRank == 1);

      if (newlyUnlocked.isNotEmpty || !metaSnap.exists) {
        final currentEquipped = metaData['equippedBadgeId'] as String?;
        final resolvedEquipped = currentEquipped ??
            (nextBadges.contains('mock_top1')
                ? 'mock_top1'
                : nextBadges.isNotEmpty
                ? nextBadges.first
                : null);
        await userHistoryDoc.set({
          'badges': nextBadges.toList(),
          'equippedBadgeId': resolvedEquipped,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        if (resolvedEquipped != null) {
          await docRef.set(
            {'equippedBadgeId': resolvedEquipped},
            SetOptions(merge: true),
          );
        }
      }
    } catch (_) {}

    return MockExamSubmitResult(
      status: status,
      bestEntry: leaderboard.myEntry ?? best.copyWith(rank: myRank),
      rank: myRank,
      totalCount: totalCount,
      topPercent: topPercent,
      newlyUnlockedBadges: newlyUnlocked,
    );
  }

  static Future<MockExamBadgeState> fetchMyBadgeState({
    required String uid,
  }) async {
    final doc = await FirebaseFirestore.instance
        .collection(FirestoreConstants.mockExamHistory)
        .doc(uid)
        .get();
    final d = doc.data() ?? const {};
    final ids = ((d['badges'] as List?) ?? const [])
        .map((e) => e.toString())
        .toSet();
    final equipped = d['equippedBadgeId'] as String?;
    return MockExamBadgeState(unlockedIds: ids, equippedId: equipped);
  }

  static Future<void> setEquippedBadge({
    required String uid,
    required String badgeId,
    String? teamName,
  }) async {
    await FirebaseFirestore.instance
        .collection(FirestoreConstants.mockExamHistory)
        .doc(uid)
        .set({
      'equippedBadgeId': badgeId,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    if (teamName != null && teamName.isNotEmpty) {
      final entryDoc = _entriesRef(teamName).doc(uid);
      final snap = await entryDoc.get();
      if (snap.exists) {
        await entryDoc.set(
          {'equippedBadgeId': badgeId},
          SetOptions(merge: true),
        );
      }
    }
  }

  /// 단일 필드 인덱스 의존 없이 안전하게 정렬(점수 내림차순 -> 풀이 시간 오름차순 -> 선착순)
  static Future<MockExamLeaderboardData> fetchLeaderboard({
    required String teamName,
    String? myUid,
    int limit = 100,
  }) async {
    final snap = await _entriesRef(teamName).get();
    final all = snap.docs
        .map((doc) => MockExamRankingEntry.fromDoc(doc))
        .toList()
      ..sort(_compareEntries);

    MockExamRankingEntry? myEntry;
    final ranked = <MockExamRankingEntry>[];
    for (var i = 0; i < all.length; i++) {
      final item = all[i].copyWith(rank: i + 1);
      if (myUid != null && item.uid == myUid) {
        myEntry = item;
      }
      if (ranked.length < limit) {
        ranked.add(item);
      }
    }

    final topPct = myEntry != null
        ? calcTopPercent(myEntry.rank, all.length)
        : 0;

    return MockExamLeaderboardData(
      entries: ranked,
      myEntry: myEntry,
      totalCount: all.length,
      topPercent: topPct,
    );
  }

  /// 내 응시 기록장 조회 (최신순, 단일 필드 정렬이라 별도 복합 인덱스 불필요)
  static Future<List<MockExamAttempt>> fetchMyHistory({
    required String uid,
    int limit = 50,
  }) async {
    final snap = await FirebaseFirestore.instance
        .collection(FirestoreConstants.mockExamHistory)
        .doc(uid)
        .collection('attempts')
        .orderBy('submittedAt', descending: true)
        .limit(limit)
        .get();
    return snap.docs.map((d) => MockExamAttempt.fromDoc(d)).toList();
  }
}
