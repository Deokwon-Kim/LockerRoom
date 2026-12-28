import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:cloud_firestore/cloud_firestore.dart' hide Source;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:lockerroom/model/quiz_question_model.dart';
import 'package:path_provider/path_provider.dart';

/// Firestore 기반 동적 퀴즈 병합 + 오류 제보/문제 제안 + 원격 음원 로컬 캐시 서비스
///
/// - `quiz_questions/{quizId}`: 기존 로컬 문제를 덮어쓰거나 신규 문제 추가
/// - `quiz_reports/{id}`: 유저 문구/정답 오류 제보 및 새 문제 제안 접수
/// - 원격 `http(s)` 응원가 음원을 임시 디렉터리에 선다운로드하여 즉시 재생
/// - 오프라인 또는 권한 오류 시 기존 로컬 문제 세트로 안전 폴백
class QuizRemoteService {
  QuizRemoteService._();
  static final QuizRemoteService instance = QuizRemoteService._();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final Map<String, QuizQuestionModel> _remoteOverrides = {};
  final Map<String, String> _cachedAudioPaths = {};
  final Map<String, Future<String?>> _inFlightAudio = {};
  bool _loaded = false;

  bool get isLoaded => _loaded;
  Map<String, QuizQuestionModel> get remoteOverrides =>
      Map.unmodifiable(_remoteOverrides);

  Future<void> syncRemoteQuestions({bool force = false}) async {
    if (_loaded && !force) return;
    try {
      final snap = await _firestore
          .collection('quiz_questions')
          .where('isActive', isEqualTo: true)
          .get();
      _remoteOverrides.clear();
      final remoteUrls = <String>[];
      for (final doc in snap.docs) {
        final d = doc.data();
        final optionsRaw = d['options'];
        if (optionsRaw is! List || optionsRaw.length < 2) continue;
        final audioPath =
            (d['audioPath'] as String?) ?? (d['audioUrl'] as String?);
        final model = QuizQuestionModel(
          quizId: doc.id,
          category: (d['category'] as String?) ?? '야구룰',
          question: (d['question'] as String?) ?? '',
          options: optionsRaw.map((e) => e.toString()).toList(),
          correctIndex: (d['correctIndex'] as num?)?.toInt() ?? 0,
          difficulty: (d['difficulty'] as String?) ?? 'medium',
          explanation: (d['explanation'] as String?) ?? '',
          teamName: d['teamName'] as String?,
          imageUrl: d['imageUrl'] as String?,
          audioPath: audioPath,
        );
        if (model.question.trim().isNotEmpty) {
          _remoteOverrides[doc.id] = model;
          if (audioPath != null && audioPath.startsWith('http')) {
            remoteUrls.add(audioPath);
          }
        }
      }
      _loaded = true;
      // 백그라운드에서 원격 응원가 음원을 미리 캐싱해 첫 자동재생 딜레이 제거
      if (remoteUrls.isNotEmpty) {
        prefetchAudioPaths(remoteUrls);
      }
    } catch (e) {
      debugPrint('[QuizRemoteService] sync failed (using local fallback): $e');
    }
  }

  /// 원격 URL 음원 파일의 로컬 캐시 파일명 생성
  String _cacheFileName(String url) {
    final uri = Uri.tryParse(url);
    final rawPath = uri?.path ?? url;
    final decoded = Uri.decodeComponent(rawPath);
    final dotIdx = decoded.lastIndexOf('.');
    final ext = (dotIdx != -1 && decoded.length - dotIdx <= 5)
        ? decoded.substring(dotIdx).toLowerCase().replaceAll(RegExp(r'[^.a-z0-9]'), '')
        : '.m4a';
    // FNV-1a 32bit hash (추가 패키지 없이 결정적 키 생성)
    var hash = 0x811c9dc5;
    for (final unit in url.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    return 'cheer_${hash.toRadixString(16)}$ext';
  }

  /// 여러 원격 음원 URL을 백그라운드에서 미리 다운로드 (중복 방지)
  void prefetchAudioPaths(Iterable<String> audioPaths) {
    for (final path in audioPaths) {
      if (path.startsWith('http')) {
        prefetchAudio(path);
      }
    }
  }

  /// 단일 원격 음원 URL을 로컬 캐시에 저장하고 로컬 경로를 반환
  Future<String?> prefetchAudio(String url) {
    if (!url.startsWith('http')) return Future.value(null);
    final existing = _cachedAudioPaths[url];
    if (existing != null && File(existing).existsSync()) {
      return Future.value(existing);
    }
    final inFlight = _inFlightAudio[url];
    if (inFlight != null) return inFlight;

    final future = () async {
      try {
        final dir = await getTemporaryDirectory();
        final cacheDir = Directory('${dir.path}/cheer_audio_cache');
        if (!cacheDir.existsSync()) {
          await cacheDir.create(recursive: true);
        }
        final file = File('${cacheDir.path}/${_cacheFileName(url)}');
        if (file.existsSync() && await file.length() > 0) {
          _cachedAudioPaths[url] = file.path;
          return file.path;
        }
        final client = HttpClient();
        try {
          final req = await client.getUrl(Uri.parse(url));
          final res = await req.close();
          if (res.statusCode >= 200 && res.statusCode < 300) {
            final bytes = await consolidateHttpClientResponseBytes(res);
            if (bytes.isNotEmpty) {
              await file.writeAsBytes(bytes, flush: true);
              _cachedAudioPaths[url] = file.path;
              return file.path;
            }
          }
        } finally {
          client.close(force: true);
        }
      } catch (e) {
        debugPrint('[QuizRemoteService] prefetchAudio failed: $e');
      } finally {
        _inFlightAudio.remove(url);
      }
      return null;
    }();

    _inFlightAudio[url] = future;
    return future;
  }

  /// 로컬 번들/캐시 우선으로 즉시 재생 가능한 `Source` 반환
  Future<Source> resolvePlayableSource(String audioPath) async {
    if (!audioPath.startsWith('http')) {
      return AssetSource(audioPath);
    }
    final memPath = _cachedAudioPaths[audioPath];
    if (memPath != null && File(memPath).existsSync()) {
      return DeviceFileSource(memPath);
    }
    // 디스크 캐시에 이미 있으면 즉시 사용
    try {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/cheer_audio_cache/${_cacheFileName(audioPath)}');
      if (file.existsSync() && await file.length() > 0) {
        _cachedAudioPaths[audioPath] = file.path;
        return DeviceFileSource(file.path);
      }
    } catch (_) {}
    // 캐시에 없으면 스트리밍 재생하되, 백그라운드로 캐시해서 다음 재생은 0ms로
    prefetchAudio(audioPath);
    return UrlSource(audioPath);
  }

  /// 로컬 리스트에 Firestore 원격 수정/신규 문제를 병합
  List<QuizQuestionModel> mergeWithLocal(
    String category,
    List<QuizQuestionModel> localList,
  ) {
    if (_remoteOverrides.isEmpty) return localList;
    final byId = <String, QuizQuestionModel>{
      for (final q in localList) q.quizId: q,
    };
    for (final entry in _remoteOverrides.entries) {
      if (category == '랜덤' || entry.value.category == category) {
        byId[entry.key] = entry.value;
      }
    }
    return byId.values.toList();
  }

  /// 유저 오류 제보 / 새 문제 제안 전송
  Future<bool> submitReport({
    required String quizId,
    required String category,
    required String type,
    required String message,
  }) async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid ?? 'anonymous';
      await _firestore.collection('quiz_reports').add({
        'quizId': quizId,
        'category': category,
        'type': type,
        'message': message.trim(),
        'uid': uid,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });
      return true;
    } catch (e) {
      debugPrint('[QuizRemoteService] submitReport failed: $e');
      return false;
    }
  }
}
