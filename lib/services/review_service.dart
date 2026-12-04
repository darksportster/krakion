import 'package:in_app_review/in_app_review.dart';
import 'package:krakion_flutter/models/game_models.dart';
import 'package:krakion_flutter/models/tier.dart';
import 'package:krakion_flutter/services/storage_service.dart';

/// Handles App Store / Play Store review prompts in compliance with Apple's
/// StoreKit policy (no custom star-gating, 30-day local cooldown, highlight-based
/// triggers, and native `SKStoreReviewController` / App Store listing fallback).
class ReviewService {
  ReviewService(this._storage, {InAppReview? inAppReview})
      : _inAppReview = inAppReview ?? InAppReview.instance;

  static const String appStoreId = '6843011276';
  static const int _cooldownMs = 30 * 24 * 60 * 60 * 1000;

  final StorageService _storage;
  final InAppReview _inAppReview;

  Future<void> maybeAskAfterDive({
    required String mode,
    required int score,
    required List<RoundResult> results,
    required HistoryStats stats,
  }) async {
    final prevBest = _storage.getBestModeScore(mode);
    final isNewBest = score > prevBest && prevBest > 0;
    if (score > prevBest) {
      await _storage.setBestModeScore(mode, score);
    }

    final totalDives = stats.daily.length + stats.unlimited.length;
    if (totalDives < 3) return;

    final highlight = isNewBest ||
        (mode == 'daily' && stats.currentStreak >= 3) ||
        results.any((r) => r.tier == TierId.krillion);
    if (!highlight) return;

    await requestNativeReview();
  }

  Future<void> requestNativeReview() async {
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - _storage.getLastReviewAskedMs() < _cooldownMs) return;

    try {
      if (await _inAppReview.isAvailable()) {
        await _storage.setLastReviewAskedMs(now);
        await _inAppReview.requestReview();
      }
    } catch (_) {
      // Ignore on unsupported platforms or test environments.
    }
  }

  Future<void> openStoreListing() async {
    try {
      await _inAppReview.openStoreListing(appStoreId: appStoreId);
    } catch (_) {}
  }
}
