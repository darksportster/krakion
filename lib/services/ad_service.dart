import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:yodo1mas/Yodo1MAS.dart';

/// Yodo1 MAS mediation wrapper for iOS/Android.
/// Automatically skips all ads when `isAdsRemoved()` (Deep Pass) is true.
class AdService {
  AdService({required this.isAdsRemoved});

  static const String yodo1AppKey = 'yxaBcI1YBp';

  final bool Function() isAdsRemoved;

  bool _initialized = false;
  int _lastInterstitialMs = 0;
  Completer<bool>? _rewardCompleter;
  bool _rewardEarned = false;

  bool get _isMobile => !kIsWeb && (Platform.isIOS || Platform.isAndroid);

  void init() {
    if (_initialized || !_isMobile || isAdsRemoved()) return;
    _initialized = true;

    try {
      Yodo1MAS.instance.setInterstitialListener((event, message) {
        if (event == Yodo1MAS.AD_EVENT_CLOSED) {
          _lastInterstitialMs = DateTime.now().millisecondsSinceEpoch;
        }
      });

      Yodo1MAS.instance.setRewardListener((event, message) {
        if (event == Yodo1MAS.AD_EVENT_EARNED) {
          _rewardEarned = true;
        } else if (event == Yodo1MAS.AD_EVENT_CLOSED) {
          _rewardCompleter?.complete(_rewardEarned);
          _rewardCompleter = null;
          _rewardEarned = false;
        } else if (event == Yodo1MAS.AD_EVENT_ERROR) {
          _rewardCompleter?.complete(false);
          _rewardCompleter = null;
          _rewardEarned = false;
        }
      });

      Yodo1MAS.instance.init(yodo1AppKey, true, (successful) {
        debugPrint('[Yodo1MAS] init=$successful');
      });
    } catch (e) {
      debugPrint('[Yodo1MAS] init skipped: $e');
    }
  }

  Future<void> showInterstitialIfAllowed() async {
    if (!_isMobile || isAdsRemoved()) return;
    if (!_initialized) init();

    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - _lastInterstitialMs < 60000) return;

    try {
      final loaded = await Yodo1MAS.instance
          .isInterstitialAdLoaded()
          .timeout(const Duration(seconds: 2), onTimeout: () => false);
      if (loaded == true) {
        _lastInterstitialMs = now;
        Yodo1MAS.instance.showInterstitialAd();
      }
    } catch (_) {}
  }

  Future<bool> showRewardedAd() async {
    if (isAdsRemoved()) return true;
    if (!_isMobile) return false;
    if (!_initialized) init();

    try {
      final loaded = await Yodo1MAS.instance
          .isRewardAdLoaded()
          .timeout(const Duration(seconds: 2), onTimeout: () => false);
      if (loaded != true) return false;

      _rewardEarned = false;
      _rewardCompleter = Completer<bool>();
      Yodo1MAS.instance.showRewardAd();
      return await _rewardCompleter!.future.timeout(
        const Duration(seconds: 60),
        onTimeout: () => false,
      );
    } catch (_) {
      return false;
    }
  }
}
