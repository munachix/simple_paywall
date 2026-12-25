import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'store.dart';

/// Runs the purchase flow and remembers whether the person is subscribed.
///
/// The check happens on the phone. If what you sell is worth forging, also
/// verify purchases on your own server.
class PaywallController {
  PaywallController({
    required this.productIds,
    this.storageKey = 'simple_paywall.entitled',
    this.onPurchaseStart,
    this.failedMessage = 'The purchase did not go through. You have not been charged.',
    this.notOpenedMessage = 'The store did not open. Try again.',
    PaywallStore? store,
  }) : store = store ?? InAppPaywallStore();

  /// Every product that unlocks the same thing, such as monthly and yearly.
  final Set<String> productIds;
  final String storageKey;

  /// For your analytics.
  final void Function(String productId)? onPurchaseStart;
  final String failedMessage;
  final String notOpenedMessage;
  final PaywallStore store;

  final entitled = ValueNotifier<bool>(false);
  final busy = ValueNotifier<bool>(false);

  /// The last purchase error to show, or null.
  final error = ValueNotifier<String?>(null);

  StreamSubscription<List<PurchaseDetails>>? _sub;
  Future<void>? _started;
  Timer? _busyTimer;

  /// Safe to call more than once.
  Future<void> start() => _started ??= _start();

  Future<void> _start() async {
    final prefs = await SharedPreferences.getInstance();
    entitled.value = prefs.getBool(storageKey) ?? false;
    if (!await store.isAvailable()) return;
    _sub = store.purchases.listen(_onPurchases, onError: (_) {});
    // Ask again on every start, so a cancelled subscription ends.
    final owned = await store.owned();
    if (owned != null) await _setEntitled(owned.any(productIds.contains));
  }

  Future<void> _setEntitled(bool value) async {
    entitled.value = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(storageKey, value);
  }

  void _setBusy(bool value) {
    _busyTimer?.cancel();
    busy.value = value;
    // If the store never answers, give the button back.
    if (value) _busyTimer = Timer(const Duration(seconds: 75), () => busy.value = false);
  }

  Future<void> _onPurchases(List<PurchaseDetails> list) async {
    for (final p in list) {
      // A cancelled or failed purchase can arrive without our product id.
      final ours = productIds.contains(p.productID);
      switch (p.status) {
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          if (ours) {
            await _setEntitled(true);
            error.value = null;
          }
          _setBusy(false);
        case PurchaseStatus.error:
          error.value = failedMessage;
          _setBusy(false);
        case PurchaseStatus.canceled:
          _setBusy(false);
        case PurchaseStatus.pending:
          if (ours) _setBusy(true);
      }
      if (p.pendingCompletePurchase) await store.complete(p);
    }
  }

  /// The products with their store prices; empty if the store isn't ready.
  Future<List<ProductDetails>> products() async =>
      await store.isAvailable() ? store.products(productIds) : const [];

  Future<void> buy(ProductDetails product) async {
    error.value = null;
    _setBusy(true);
    try {
      onPurchaseStart?.call(product.id);
      if (!await store.buy(product)) {
        _setBusy(false);
        error.value = notOpenedMessage;
      }
    } catch (_) {
      _setBusy(false);
      error.value = notOpenedMessage;
    }
  }

  Future<void> restore() => store.restore();

  void dispose() {
    _sub?.cancel();
    _busyTimer?.cancel();
    entitled.dispose();
    busy.dispose();
    error.dispose();
  }
}
