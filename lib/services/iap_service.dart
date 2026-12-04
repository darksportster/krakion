import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:krakion_flutter/services/api_client.dart';
import 'package:krakion_flutter/services/storage_service.dart';

/// StoreKit / Play Billing service for Krakion's $9.99/week Deep Pass
/// subscription, including server-side unlock notification.
class IapService extends ChangeNotifier {
  IapService({
    required this.storage,
    required this.api,
    this.iap,
  }) {
    _isPro = storage.isProUnlocked();
  }

  /// Auto-renewable weekly subscription product ID (configure in App Store Connect).
  static const String weeklyProductId = 'Krakion.app.pro.weekly';

  final StorageService storage;
  final KrakionApiClient api;
  final InAppPurchase? iap;

  StreamSubscription<List<PurchaseDetails>>? _sub;
  ProductDetails? _weeklyProduct;
  bool _available = false;
  bool _isPro = false;
  bool _busy = false;
  String? _statusMessage;
  bool _initialized = false;

  bool get isPro => _isPro;
  bool get isBusy => _busy;
  bool get isStoreAvailable => _available;
  String? get statusMessage => _statusMessage;
  ProductDetails? get weeklyProduct => _weeklyProduct;

  /// Returns StoreKit's localized price (e.g. "$9.99") or "$9.99" fallback.
  String get displayPrice => _weeklyProduct?.price ?? '\$9.99';

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    try {
      final store = iap ?? InAppPurchase.instance;
      _sub = store.purchaseStream.listen(
        _onPurchaseUpdates,
        onError: (Object err) {
          _busy = false;
          _statusMessage = 'Store error: $err';
          notifyListeners();
        },
      );
      _available = await store.isAvailable().timeout(
            const Duration(seconds: 2),
            onTimeout: () => false,
          );
      if (_available) {
        await queryProducts();
      }
    } catch (_) {
      _available = false;
    }
    notifyListeners();
  }

  Future<void> queryProducts() async {
    try {
      final store = iap ?? InAppPurchase.instance;
      final resp = await store.queryProductDetails({weeklyProductId});
      if (resp.productDetails.isNotEmpty) {
        _weeklyProduct = resp.productDetails.first;
      }
    } catch (_) {}
    notifyListeners();
  }

  Future<void> subscribeWeekly() async {
    if (_busy) return;
    _busy = true;
    _statusMessage = 'Connecting to App Store…';
    notifyListeners();

    try {
      final store = iap ?? InAppPurchase.instance;
      if (!_available) {
        _available = await store.isAvailable();
      }
      if (!_available) {
        _busy = false;
        _statusMessage =
            'App Store is unavailable on this device. Test on a signed iOS build or Sandbox account.';
        notifyListeners();
        return;
      }

      if (_weeklyProduct == null) {
        await queryProducts();
      }
      final product = _weeklyProduct;
      if (product == null) {
        _busy = false;
        _statusMessage =
            'Product "$weeklyProductId" not found in App Store Connect yet.';
        notifyListeners();
        return;
      }

      final param = PurchaseParam(productDetails: product);
      await store.buyNonConsumable(purchaseParam: param);
    } catch (e) {
      _busy = false;
      _statusMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> restorePurchases() async {
    if (_busy) return;
    _busy = true;
    _statusMessage = 'Restoring purchases…';
    notifyListeners();

    try {
      final store = iap ?? InAppPurchase.instance;
      if (!_available) {
        _available = await store.isAvailable();
      }
      if (!_available) {
        _busy = false;
        _statusMessage = 'Store unavailable on this device.';
        notifyListeners();
        return;
      }
      await store.restorePurchases();
      // If no restored items arrive quickly, clear busy state.
      Future.delayed(const Duration(seconds: 4), () {
        if (_busy) {
          _busy = false;
          _statusMessage ??= _isPro
              ? 'Deep Pass restored!'
              : 'No previous subscription found.';
          notifyListeners();
        }
      });
    } catch (e) {
      _busy = false;
      _statusMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> _onPurchaseUpdates(List<PurchaseDetails> purchases) async {
    final store = iap ?? InAppPurchase.instance;
    for (final purchase in purchases) {
      if (purchase.productID != weeklyProductId) {
        if (purchase.pendingCompletePurchase) {
          await store.completePurchase(purchase);
        }
        continue;
      }

      switch (purchase.status) {
        case PurchaseStatus.pending:
          _busy = true;
          _statusMessage = 'Payment pending confirmation…';
          notifyListeners();
          break;
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          await _unlockServerSide(purchase);
          _isPro = true;
          await storage.setProUnlocked(
            true,
            transactionId: purchase.purchaseID,
          );
          if (purchase.pendingCompletePurchase) {
            await store.completePurchase(purchase);
          }
          _busy = false;
          _statusMessage = purchase.status == PurchaseStatus.restored
              ? 'Deep Pass restored! Everything is unlocked.'
              : 'Welcome to Deep Pass! All content unlocked.';
          notifyListeners();
          break;
        case PurchaseStatus.canceled:
          _busy = false;
          _statusMessage = '';
          notifyListeners();
          break;
        case PurchaseStatus.error:
          _busy = false;
          _statusMessage =
              purchase.error?.message ?? 'Purchase could not be completed.';
          notifyListeners();
          break;
      }
    }
  }

  /// Sends the StoreKit verification data to the backend `/api/unlock` endpoint
  /// so the player's `X-Player-Id` is unlocked server-side as well.
  Future<void> _unlockServerSide(PurchaseDetails purchase) async {
    try {
      final playerId = storage.getPlayerId();
      await api.post('unlock', {
        'playerId': playerId,
        'productId': purchase.productID,
        'transactionId': purchase.purchaseID,
        'receipt': purchase.verificationData.serverVerificationData,
        'localVerificationData': purchase.verificationData.localVerificationData,
        'source': purchase.verificationData.source,
      });
    } catch (_) {
      // Best-effort server sync: local StoreKit entitlement still unlocks.
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
