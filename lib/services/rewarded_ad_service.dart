import 'dart:async';
import 'dart:io';

import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// 보상형 광고(Rewarded Ad) 관리 서비스
/// - 출시 전에는 반드시 Google 공식 테스트 ID 대신 실제 AdMob 광고 단위 ID로 교체하세요.
class RewardedAdService {
  RewardedAdService._();
  static final RewardedAdService instance = RewardedAdService._();

  RewardedAd? _rewardedAd;
  bool _isInitialized = false;
  bool _isLoading = false;
  bool _didRequestAtt = false;
  Completer<bool>? _loadCompleter;
  int? _lastErrorCode;
  String? _lastErrorMessage;

  /// 직전 광고 로드 실패 코드/메시지 (디버깅·안내 확인용)
  int? get lastErrorCode => _lastErrorCode;
  String? get lastErrorMessage => _lastErrorMessage;

  static const String _androidTestRewardedId =
      'ca-app-pub-3940256099942544/5224354917';
  static const String _iosTestRewardedId =
      'ca-app-pub-3940256099942544/1712485313';

  static const String _androidProdRewardedId =
      'ca-app-pub-8235857562123383/7811851762';
  static const String _iosProdRewardedId =
      'ca-app-pub-8235857562123383/9419099409';

  // TestFlight / 내부 테스트 트랙용 테스트 기기 ID 목록
  static const List<String> _testDeviceIds = [];

  String get _rewardedAdUnitId {
    if (kDebugMode) {
      return Platform.isAndroid ? _androidTestRewardedId : _iosTestRewardedId;
    }
    return Platform.isAndroid ? _androidProdRewardedId : _iosProdRewardedId;
  }

  /// iOS 14.5+ 앱 추적 투명성(ATT) 권한 요청 (앱이 foreground 상태일 때 호출해야 함)
  Future<void> requestTrackingPermissionIfNeeded() async {
    if (!Platform.isIOS || _didRequestAtt) return;
    _didRequestAtt = true;
    try {
      final status = await AppTrackingTransparency.trackingAuthorizationStatus;
      if (status == TrackingStatus.notDetermined) {
        final next =
            await AppTrackingTransparency.requestTrackingAuthorization();
        debugPrint('[ATT] tracking authorization status: $next');
        // 권한 확정 후 IDFA 기준으로 광고를 다시 프리로드
        if (_isInitialized && _rewardedAd == null) {
          preload();
        }
      }
    } catch (e) {
      debugPrint('[ATT] request failed: $e');
    }
  }

  Future<void> initialize() async {
    if (_isInitialized) return;
    try {
      if (_testDeviceIds.isNotEmpty) {
        await MobileAds.instance.updateRequestConfiguration(
          RequestConfiguration(testDeviceIds: _testDeviceIds),
        );
      }
      await MobileAds.instance.initialize();
      _isInitialized = true;
      preload();
    } catch (e) {
      debugPrint('[AdMob] initialize failed: $e');
    }
  }

  void preload() {
    if (!_isInitialized || _isLoading || _rewardedAd != null) return;
    _isLoading = true;
    final loadCompleter = Completer<bool>();
    _loadCompleter = loadCompleter;
    RewardedAd.load(
      adUnitId: _rewardedAdUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewardedAd = ad;
          _isLoading = false;
          _lastErrorCode = null;
          _lastErrorMessage = null;
          if (!loadCompleter.isCompleted) loadCompleter.complete(true);
        },
        onAdFailedToLoad: (error) {
          _rewardedAd = null;
          _isLoading = false;
          _lastErrorCode = error.code;
          _lastErrorMessage = error.message;
          debugPrint(
            '[AdMob] RewardedAd load failed: code=${error.code} domain=${error.domain} msg=${error.message}',
          );
          if (!loadCompleter.isCompleted) loadCompleter.complete(false);
        },
      ),
    );
  }

  /// 보상형 광고를 재생하고, 보상이 지급되면 true를 반환합니다.
  Future<bool> showRewardedAd({
    Duration loadTimeout = const Duration(seconds: 8),
  }) async {
    if (!_isInitialized) {
      await initialize();
    }
    if (_rewardedAd == null) {
      preload();
      final pending = _loadCompleter;
      if (pending != null) {
        try {
          await pending.future.timeout(loadTimeout, onTimeout: () => false);
        } catch (_) {}
      }
      if (_rewardedAd == null) {
        return false;
      }
    }

    final completer = Completer<bool>();
    bool earnedReward = false;
    final ad = _rewardedAd!;
    _rewardedAd = null;

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        preload();
        if (!completer.isCompleted) {
          completer.complete(earnedReward);
        }
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        preload();
        if (!completer.isCompleted) {
          completer.complete(false);
        }
      },
    );

    await ad.show(
      onUserEarnedReward: (ad, reward) {
        earnedReward = true;
      },
    );

    return completer.future;
  }
}
