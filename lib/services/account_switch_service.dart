import 'dart:convert';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:lockerroom/provider/badge_provider.dart';
import 'package:lockerroom/provider/block_provider.dart';
import 'package:lockerroom/provider/notification_provider.dart';
import 'package:lockerroom/provider/profile_provider.dart';
import 'package:lockerroom/provider/team_provider.dart';
import 'package:lockerroom/provider/user_provider.dart';
import 'package:lockerroom/services/notification_service.dart';
import 'package:provider/provider.dart';

class SavedSwitchAccount {
  final String uid;
  final String nickname;
  final String? profileImage;
  final String? teamName;
  final String provider;
  final String switchSecret;
  final int lastUsedMs;

  const SavedSwitchAccount({
    required this.uid,
    required this.nickname,
    this.profileImage,
    this.teamName,
    required this.provider,
    required this.switchSecret,
    required this.lastUsedMs,
  });

  String get providerLabel {
    switch (provider) {
      case 'apple.com':
        return 'Apple';
      case 'google.com':
        return 'Google';
      case 'kakao':
        return 'Kakao';
      case 'password':
        return '이메일';
      default:
        return '계정';
    }
  }

  Map<String, dynamic> toJson() => {
    'uid': uid,
    'nickname': nickname,
    'profileImage': profileImage,
    'teamName': teamName,
    'provider': provider,
    'switchSecret': switchSecret,
    'lastUsedMs': lastUsedMs,
  };

  factory SavedSwitchAccount.fromJson(Map<String, dynamic> map) {
    return SavedSwitchAccount(
      uid: (map['uid'] as String?) ?? '',
      nickname: (map['nickname'] as String?) ?? '사용자',
      profileImage: map['profileImage'] as String?,
      teamName: map['teamName'] as String?,
      provider: (map['provider'] as String?) ?? 'password',
      switchSecret: (map['switchSecret'] as String?) ?? '',
      lastUsedMs: (map['lastUsedMs'] as num?)?.toInt() ?? 0,
    );
  }
}

class AccountSwitchService {
  AccountSwitchService._();
  static final AccountSwitchService instance = AccountSwitchService._();

  static const _storage = FlutterSecureStorage(
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
  );
  static const _accountsKey = 'saved_switch_accounts_v1';
  static const _deviceIdKey = 'account_switch_device_id_v1';
  static const maxAccounts = 5;

  static const _functionsBaseUrl =
      'https://us-central1-lockerroom-e9f39.cloudfunctions.net';

  String? _pendingSwitchNickname;
  SavedSwitchAccount? _pendingSwitchAccount;
  ui.Image? _pendingOldScreenImage;
  OverlayEntry? _curtainEntry;
  List<SavedSwitchAccount>? _cachedAccounts;

  SavedSwitchAccount? peekNextAccount() {
    final list = _cachedAccounts;
    if (list == null || list.length < 2) return null;
    final currentUid = FirebaseAuth.instance.currentUser?.uid;
    final currentIdx = list.indexWhere((a) => a.uid == currentUid);
    final nextIdx = currentIdx == -1 ? 0 : (currentIdx + 1) % list.length;
    return list[nextIdx];
  }

  void setPendingOldScreenImage(ui.Image? image) {
    _pendingOldScreenImage?.dispose();
    _pendingOldScreenImage = image;
  }

  ui.Image? consumePendingOldScreenImage() {
    final img = _pendingOldScreenImage;
    _pendingOldScreenImage = null;
    return img;
  }

  void setCurtainEntry(OverlayEntry? entry) {
    if (_curtainEntry != null && _curtainEntry != entry) {
      if (_curtainEntry!.mounted) _curtainEntry!.remove();
    }
    _curtainEntry = entry;
  }

  OverlayEntry? consumeCurtainEntry() {
    final entry = _curtainEntry;
    _curtainEntry = null;
    return entry;
  }

  void clearCurtain() {
    final entry = _curtainEntry;
    _curtainEntry = null;
    if (entry != null && entry.mounted) entry.remove();
    _pendingOldScreenImage?.dispose();
    _pendingOldScreenImage = null;
  }

  /// Custom Token은 60분간 유효하므로 45분간 메모리에 캐싱해 전환 지연을 제거합니다.
  final Map<String, ({String token, DateTime fetchedAt})> _prefetchedTokens =
      {};
  static const Duration _tokenCacheTtl = Duration(minutes: 45);
  bool _isPrefetching = false;

  SavedSwitchAccount? consumePendingSwitchAccount() {
    final acc = _pendingSwitchAccount;
    _pendingSwitchAccount = null;
    _pendingSwitchNickname = null;
    return acc;
  }

  String? consumePendingSwitchNickname() {
    final name = _pendingSwitchNickname;
    _pendingSwitchNickname = null;
    return name;
  }

  /// 백그라운드에서 다른 저장 계정의 Custom Token을 미리 받아둡니다 (더블탭 시 HTTP 0ms).
  Future<void> prefetchOtherAccountTokens() async {
    if (_isPrefetching) return;
    _isPrefetching = true;
    try {
      final currentUid = FirebaseAuth.instance.currentUser?.uid;
      final accounts = await loadSavedAccounts();
      if (accounts.length < 2) return;
      final deviceId = await getOrCreateDeviceId();

      for (final acc in accounts) {
        if (acc.uid == currentUid) continue;
        final cached = _prefetchedTokens[acc.uid];
        if (cached != null &&
            DateTime.now().difference(cached.fetchedAt) < _tokenCacheTtl) {
          continue;
        }
        try {
          final resp = await http
              .post(
                Uri.parse('$_functionsBaseUrl/issueAccountSwitchToken'),
                headers: {'Content-Type': 'application/json'},
                body: jsonEncode({
                  'targetUid': acc.uid,
                  'deviceId': deviceId,
                  'switchSecret': acc.switchSecret,
                }),
              )
              .timeout(const Duration(seconds: 8));
          if (resp.statusCode == 200) {
            final map = jsonDecode(resp.body) as Map<String, dynamic>;
            final token = (map['customToken'] as String?) ?? '';
            if (token.isNotEmpty) {
              _prefetchedTokens[acc.uid] = (
                token: token,
                fetchedAt: DateTime.now(),
              );
            }
          }
        } catch (_) {}
      }
    } finally {
      _isPrefetching = false;
    }
  }

  Future<String> _fetchCustomToken(SavedSwitchAccount target) async {
    final deviceId = await getOrCreateDeviceId();
    final resp = await http
        .post(
          Uri.parse('$_functionsBaseUrl/issueAccountSwitchToken'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'targetUid': target.uid,
            'deviceId': deviceId,
            'switchSecret': target.switchSecret,
          }),
        )
        .timeout(const Duration(seconds: 10));

    if (resp.statusCode != 200) {
      debugPrint(
        'issueAccountSwitchToken failed (${resp.statusCode}): ${resp.body}',
      );
      if (resp.statusCode == 403) {
        _prefetchedTokens.remove(target.uid);
        await removeAccountFromDevice(target.uid, revokeRemote: false);
        throw Exception('전환 세션이 만료되었습니다. 다시 로그인해 주세요.');
      }
      throw Exception('계정 전환에 실패했습니다. 잠시 후 다시 시도해 주세요.');
    }

    final map = jsonDecode(resp.body) as Map<String, dynamic>;
    final customToken = (map['customToken'] as String?) ?? '';
    if (customToken.isEmpty) {
      throw Exception('유효한 전환 토큰을 받지 못했습니다.');
    }
    return customToken;
  }

  String _generateSecret({int length = 40}) {
    const chars =
        'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-_';
    final rand = Random.secure();
    return List.generate(length, (_) => chars[rand.nextInt(chars.length)])
        .join();
  }

  Future<String> getOrCreateDeviceId() async {
    final existing = await _storage.read(key: _deviceIdKey);
    if (existing != null && existing.length >= 8) return existing;
    final generated = 'ilu_${_generateSecret(length: 24)}';
    await _storage.write(key: _deviceIdKey, value: generated);
    return generated;
  }

  Future<List<SavedSwitchAccount>> loadSavedAccounts() async {
    if (_cachedAccounts != null) {
      return List<SavedSwitchAccount>.from(_cachedAccounts!);
    }
    try {
      final raw = await _storage.read(key: _accountsKey);
      if (raw == null || raw.isEmpty) {
        _cachedAccounts = [];
        return [];
      }
      final decoded = jsonDecode(raw) as List<dynamic>;
      final accounts = decoded
          .whereType<Map<String, dynamic>>()
          .map(SavedSwitchAccount.fromJson)
          .where((a) => a.uid.isNotEmpty && a.switchSecret.isNotEmpty)
          .toList();
      accounts.sort((a, b) => b.lastUsedMs.compareTo(a.lastUsedMs));
      _cachedAccounts = accounts;
      return List<SavedSwitchAccount>.from(accounts);
    } catch (e) {
      debugPrint('loadSavedAccounts error: $e');
      return [];
    }
  }

  Future<void> _saveAccounts(List<SavedSwitchAccount> accounts) async {
    final sorted = List<SavedSwitchAccount>.from(accounts)
      ..sort((a, b) => b.lastUsedMs.compareTo(a.lastUsedMs));
    _cachedAccounts = sorted;
    final encoded = jsonEncode(sorted.map((a) => a.toJson()).toList());
    await _storage.write(key: _accountsKey, value: encoded);
  }

  String _detectProvider(User user) {
    for (final info in user.providerData) {
      final id = info.providerId.trim();
      if (id.isNotEmpty && id != 'firebase') return id;
    }
    return user.email?.contains('kakao') == true ? 'kakao' : 'password';
  }

  /// 현재 로그인된 유저를 기기 전환 목록에 저장하고 서버 전환 세션을 등록합니다.
  Future<void> syncCurrentAccount() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final data = doc.data() ?? {};
      final nickname =
          (data['userNickName'] as String?)?.trim().isNotEmpty == true
              ? (data['userNickName'] as String).trim()
              : ((user.displayName?.trim().isNotEmpty == true)
                    ? user.displayName!.trim()
                    : '사용자');
      final profileImage = (data['profileImage'] as String?)?.trim();
      final teamName = (data['team'] as String?)?.trim();
      final provider = _detectProvider(user);

      final accounts = await loadSavedAccounts();
      final existingIdx = accounts.indexWhere((a) => a.uid == user.uid);
      final isNew = existingIdx == -1;
      if (isNew && accounts.length >= maxAccounts) {
        return;
      }

      final secret = isNew
          ? _generateSecret()
          : accounts[existingIdx].switchSecret;

      final updated = SavedSwitchAccount(
        uid: user.uid,
        nickname: nickname,
        profileImage: (profileImage?.isNotEmpty == true) ? profileImage : null,
        teamName: (teamName?.isNotEmpty == true) ? teamName : null,
        provider: provider,
        switchSecret: secret,
        lastUsedMs: DateTime.now().millisecondsSinceEpoch,
      );

      if (isNew) {
        accounts.insert(0, updated);
      } else {
        accounts[existingIdx] = updated;
      }
      await _saveAccounts(accounts);

      // 서버 세션 등록 (이미 등록돼 있어도 실패 시 조용히 다음 기회에 재시도)
      final idToken = await user.getIdToken();
      if (idToken == null || idToken.isEmpty) return;
      final deviceId = await getOrCreateDeviceId();

      await http
          .post(
            Uri.parse('$_functionsBaseUrl/registerAccountSwitchSession'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $idToken',
            },
            body: jsonEncode({
              'deviceId': deviceId,
              'switchSecret': secret,
            }),
          )
          .timeout(const Duration(seconds: 6));
    } catch (e) {
      debugPrint('syncCurrentAccount error: $e');
    }
  }

  /// 대상 계정으로 Custom Token 즉시 전환 후 모든 주요 Provider를 재바인딩합니다.
  Future<SavedSwitchAccount?> switchToAccount(
    BuildContext context,
    SavedSwitchAccount target,
  ) async {
    final currentUid = FirebaseAuth.instance.currentUser?.uid;
    if (currentUid == target.uid) return target;

    // 캐싱된 Custom Token이 있으면 네트워크 대기(0ms) 없이 즉시 전환!
    final cached = _prefetchedTokens[target.uid];
    String? customToken;
    if (cached != null &&
        DateTime.now().difference(cached.fetchedAt) < _tokenCacheTtl) {
      customToken = cached.token;
    } else {
      customToken = await _fetchCustomToken(target);
    }

    _pendingSwitchNickname = target.nickname;
    _pendingSwitchAccount = target;
    try {
      await FirebaseAuth.instance.signInWithCustomToken(customToken);
    } catch (e) {
      // 캐시 토큰이 만료됐을 수 있으므로 1회 새 토큰으로 재시도
      if (cached != null) {
        _prefetchedTokens.remove(target.uid);
        final fresh = await _fetchCustomToken(target);
        try {
          await FirebaseAuth.instance.signInWithCustomToken(fresh);
        } catch (_) {
          _pendingSwitchNickname = null;
          _pendingSwitchAccount = null;
          rethrow;
        }
      } else {
        _pendingSwitchNickname = null;
        _pendingSwitchAccount = null;
        rethrow;
      }
    }

    // 사용 완료한 캐시 토큰 제거
    _prefetchedTokens.remove(target.uid);

    // 로컬 목록 lastUsedMs 갱신 (비동기 경량 처리)
    final accounts = await loadSavedAccounts();
    final idx = accounts.indexWhere((a) => a.uid == target.uid);
    if (idx != -1) {
      final old = accounts[idx];
      accounts[idx] = SavedSwitchAccount(
        uid: old.uid,
        nickname: old.nickname,
        profileImage: old.profileImage,
        teamName: old.teamName,
        provider: old.provider,
        switchSecret: old.switchSecret,
        lastUsedMs: DateTime.now().millisecondsSinceEpoch,
      );
      await _saveAccounts(accounts);
    }

    if (context.mounted) {
      await _rebindProviders(context, target.uid);
    }
    // 다음 전환을 위해 백그라운드에서 다시 프리페치
    prefetchOtherAccountTokens();
    return target;
  }

  /// 더블탭 즉시 전환: 저장된 계정이 2개 이상이면 다음 계정으로 전환합니다.
  Future<SavedSwitchAccount?> switchToNextAccount(BuildContext context) async {
    final accounts = await loadSavedAccounts();
    if (accounts.length < 2) return null;
    final currentUid = FirebaseAuth.instance.currentUser?.uid;
    final currentIdx = accounts.indexWhere((a) => a.uid == currentUid);
    final nextIdx = currentIdx == -1 ? 0 : (currentIdx + 1) % accounts.length;
    if (!context.mounted) return null;
    return switchToAccount(context, accounts[nextIdx]);
  }

  Future<void> removeAccountFromDevice(
    String uid, {
    bool revokeRemote = true,
  }) async {
    final accounts = await loadSavedAccounts();
    final idx = accounts.indexWhere((a) => a.uid == uid);
    SavedSwitchAccount? removed;
    if (idx != -1) {
      removed = accounts.removeAt(idx);
      await _saveAccounts(accounts);
    }

    if (revokeRemote && removed != null) {
      try {
        final deviceId = await getOrCreateDeviceId();
        String? idToken;
        final current = FirebaseAuth.instance.currentUser;
        if (current != null && current.uid == uid) {
          idToken = await current.getIdToken();
        }
        await http
            .post(
              Uri.parse('$_functionsBaseUrl/revokeAccountSwitchSession'),
              headers: {
                'Content-Type': 'application/json',
                if (idToken != null) 'Authorization': 'Bearer $idToken',
              },
              body: jsonEncode({
                'targetUid': uid,
                'deviceId': deviceId,
                'switchSecret': removed.switchSecret,
              }),
            )
            .timeout(const Duration(seconds: 6));
      } catch (e) {
        debugPrint('revokeAccountSwitchSession error: $e');
      }
    }
  }

  Future<void> _rebindProviders(BuildContext context, String newUid) async {
    if (!context.mounted) return;
    final userProvider = context.read<UserProvider>();
    final profileProvider = context.read<ProfileProvider>();
    final teamProvider = context.read<TeamProvider>();
    final notificationProvider = context.read<NotificationProvider>();
    final blockProvider = context.read<BlockProvider>();
    final badgeProvider = context.read<BadgeProvider>();

    try {
      await userProvider.loadNickname();
    } catch (_) {}
    try {
      profileProvider.subscribeMyProfileImage(newUid);
    } catch (_) {}
    try {
      await teamProvider.loadTeam(newUid);
    } catch (_) {}
    try {
      notificationProvider.listen(newUid);
    } catch (_) {}
    try {
      blockProvider.listen(newUid);
    } catch (_) {}
    try {
      await badgeProvider.fetchMyBadges(newUid);
    } catch (_) {}
    try {
      await FirebaseAnalytics.instance.setUserId(id: newUid);
    } catch (_) {}
    try {
      await NotificationService().updateFcmToken();
    } catch (_) {}
  }
}
