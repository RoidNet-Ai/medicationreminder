import 'package:flutter/foundation.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'iap_config.dart';

/// The Pro state, fail-closed.
///
/// The gate is always `!isPro`, never "is RevenueCat configured": a missing key
/// leaves the free app open and the paid extra locked, and the cached
/// entitlement still unlocks a paid person who is offline.
class Billing {
  Billing._();

  static const String _cacheKey = 'pro_entitlement';

  static final ValueNotifier<bool> isPro = ValueNotifier<bool>(false);
  static bool configured = false;
  static String? lastError;

  /// Never throws and never delays the first frame: the cached answer is read
  /// before the network is touched, and a failure keeps the cached answer.
  static Future<void> start() async {
    final prefs = await SharedPreferences.getInstance();
    isPro.value = prefs.getBool(_cacheKey) ?? false;
    configured = IapConfig.isConfigured;
    if (!configured) {
      debugPrint('Billing: unconfigured, free app runs, Pro stays locked');
      return;
    }
    try {
      await Purchases.configure(
          PurchasesConfiguration(IapConfig.revenueCatApiKey));
      await _apply(await Purchases.getCustomerInfo(), prefs);
      debugPrint('Billing: ready pro=${isPro.value}');
    } catch (e) {
      lastError = '$e';
      debugPrint('Billing: init failed, cached pro=${isPro.value}');
    }
  }

  static Future<void> _apply(CustomerInfo info, SharedPreferences prefs) async {
    final active =
        info.entitlements.all[IapConfig.entitlementId]?.isActive ?? false;
    isPro.value = active;
    await prefs.setBool(_cacheKey, active);
  }

  /// Test hook: renders the paywall without a store.
  @visibleForTesting
  static List<Package>? debugPackages;

  @visibleForTesting
  static void debugSetPro(bool value) => isPro.value = value;

  /// The packages the paywall can show. Empty when billing is unconfigured or
  /// the store has nothing yet; the paywall then says purchases are not
  /// available rather than inventing a price.
  static Future<List<Package>> packages({bool discount = false}) async {
    if (debugPackages != null) return debugPackages!;
    if (!configured) return const [];
    try {
      final offerings = await Purchases.getOfferings();
      final offering = discount
          ? offerings.getOffering(IapConfig.discountOfferingId)
          : (offerings.getOffering(IapConfig.defaultOfferingId) ??
              offerings.current);
      final available = offering?.availablePackages ?? const <Package>[];
      Package? match(String id) {
        for (final p in available) {
          final storeId = p.storeProduct.identifier;
          if (storeId == id ||
              storeId.startsWith('$id:') ||
              storeId.endsWith('.$id')) {
            return p;
          }
        }
        return null;
      }

      return [
        for (final id
            in discount ? IapConfig.discountProductIds : IapConfig.productIds)
          if (match(id) != null) match(id)!,
      ];
    } catch (e) {
      lastError = '$e';
      return const [];
    }
  }

  static Future<bool> purchase(Package package) async {
    if (!configured) return false;
    try {
      final result = await Purchases.purchase(PurchaseParams.package(package));
      await _apply(result.customerInfo, await SharedPreferences.getInstance());
      return isPro.value;
    } catch (e) {
      lastError = '$e';
      return false;
    }
  }

  static Future<bool> restore() async {
    if (!configured) return isPro.value;
    try {
      await _apply(await Purchases.restorePurchases(),
          await SharedPreferences.getInstance());
      return isPro.value;
    } catch (e) {
      lastError = '$e';
      return false;
    }
  }
}
