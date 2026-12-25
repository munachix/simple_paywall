import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';

/// The parts of a store the paywall needs. Replace it with a fake in tests.
abstract class PaywallStore {
  Future<bool> isAvailable();
  Stream<List<PurchaseDetails>> get purchases;

  /// Product ids the person owns right now, or null if the store can't say.
  Future<Set<String>?> owned();
  Future<List<ProductDetails>> products(Set<String> ids);

  /// False if the store's purchase screen did not open.
  Future<bool> buy(ProductDetails product);
  Future<void> complete(PurchaseDetails purchase);
  Future<void> restore();
}

/// Google Play and the App Store, through the official plugin.
class InAppPaywallStore implements PaywallStore {
  bool get _supported => !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  @override
  Future<bool> isAvailable() async => _supported && await InAppPurchase.instance.isAvailable();

  @override
  Stream<List<PurchaseDetails>> get purchases => InAppPurchase.instance.purchaseStream;

  @override
  Future<Set<String>?> owned() async {
    // Only Google Play can list current purchases without a sign-in prompt.
    if (!_supported || !Platform.isAndroid) return null;
    try {
      final addition = InAppPurchase.instance.getPlatformAddition<InAppPurchaseAndroidPlatformAddition>();
      final result = await addition.queryPastPurchases();
      if (result.error != null) return null;
      return {for (final p in result.pastPurchases) p.productID};
    } catch (_) {
      return null;
    }
  }

  @override
  Future<List<ProductDetails>> products(Set<String> ids) async {
    final result = await InAppPurchase.instance.queryProductDetails(ids);
    // Google Play can list one subscription several times (one per offer).
    final seen = <String>{};
    return [
      for (final p in result.productDetails)
        if (seen.add(p.id)) p,
    ];
  }

  @override
  Future<bool> buy(ProductDetails product) =>
      InAppPurchase.instance.buyNonConsumable(purchaseParam: PurchaseParam(productDetails: product));

  @override
  Future<void> complete(PurchaseDetails purchase) => InAppPurchase.instance.completePurchase(purchase);

  @override
  Future<void> restore() => InAppPurchase.instance.restorePurchases();
}
