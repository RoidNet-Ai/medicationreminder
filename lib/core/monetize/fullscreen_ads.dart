import 'package:flutter/foundation.dart';
import 'package:clock/clock.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_config.dart';
import 'ads_init.dart';
import 'billing.dart';

/// Interstitial at a natural break (after a saved diary entry / finished
/// reading), capped; app-open only on warm resume after 15s away, never
/// cold start, 4-hour expiry, 30s cooldown after any fullscreen ad.
/// Pro gets neither. Health-safe: never inside the log wizard,
/// never on the report/export screen, never mid-task.
class FullscreenAds {
  FullscreenAds._();

  static InterstitialAd? _interstitial;
  static AppOpenAd? _appOpen;
  static DateTime? _appOpenLoadedAt;
  static DateTime? _lastInterstitialShownAt;
  static bool _showing = false;
  static bool _loadingInterstitial = false;
  static bool _loadingAppOpen = false;
  static DateTime? _interstitialFailedAt;
  static DateTime? _appOpenFailedAt;

  static bool get _eligible =>
      !kIsWeb &&
      AdConfig.isConfigured &&
      AdsInit.adsReady.value &&
      !AdsInit.pro &&
      !Billing.isPro.value;

  static void preload() {
    if (!_eligible) return;
    _loadInterstitial();
    _loadAppOpen();
  }

  static void _loadInterstitial() {
    if (_interstitial != null || _loadingInterstitial || !_eligible) return;
    final failed = _interstitialFailedAt;
    if (failed != null && clock.now().difference(failed) < const Duration(minutes: 30)) return;
    _loadingInterstitial = true;
    InterstitialAd.load(
      adUnitId: AdConfig.interstitialUnitId,
      request: const AdRequest(nonPersonalizedAds: true),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _loadingInterstitial = false;
          _interstitial = ad;
          debugPrint('${AdsInit.logTag}: interstitial loaded');
        },
        onAdFailedToLoad: (error) {
          _loadingInterstitial = false;
          _interstitialFailedAt = clock.now();
          debugPrint('${AdsInit.logTag}: interstitial load failed ${error.code}');
        },
      ),
    );
  }

  static void _loadAppOpen() {
    if (_appOpen != null || _loadingAppOpen || !_eligible) return;
    final failed = _appOpenFailedAt;
    if (failed != null && clock.now().difference(failed) < const Duration(minutes: 30)) return;
    _loadingAppOpen = true;
    AppOpenAd.load(
      adUnitId: AdConfig.appOpenUnitId,
      request: const AdRequest(nonPersonalizedAds: true),
      adLoadCallback: AppOpenAdLoadCallback(
        onAdLoaded: (ad) {
          _loadingAppOpen = false;
          debugPrint('${AdsInit.logTag}: appOpen loaded');
          _appOpen = ad;
          _appOpenLoadedAt = clock.now();
        },
        onAdFailedToLoad: (error) {
          _loadingAppOpen = false;
          _appOpenFailedAt = clock.now();
          debugPrint('${AdsInit.logTag}: appOpen load failed ${error.code}');
        },
      ),
    );
  }

  static void maybeShowInterstitial() {
    if (!_eligible || _showing) return;
    final last = _lastInterstitialShownAt;
    if (last != null &&
        clock.now().difference(last) < const Duration(minutes: 3)) {
      return;
    }
    final ad = _interstitial;
    if (ad == null) {
      _loadInterstitial();
      return;
    }
    _interstitial = null;
    _showing = true;
    _lastInterstitialShownAt = clock.now();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        AdsInit.lastFullscreenDismissedAt = clock.now();
        _showing = false;
        ad.dispose();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        _showing = false;
        ad.dispose();
      },
    );
    debugPrint('${AdsInit.logTag}: interstitial showing');
    ad.show();
  }

  static void maybeShowAppOpen(Duration backgroundFor) {
    if (!_eligible || _showing) {
      debugPrint(
          '${AdsInit.logTag}: appOpen skipped eligible=$_eligible showing=$_showing');
      return;
    }
    if (backgroundFor < const Duration(seconds: 15)) {
      debugPrint(
          '${AdsInit.logTag}: appOpen skipped short background ${backgroundFor.inSeconds}s');
      return;
    }
    final dismissed = AdsInit.lastFullscreenDismissedAt;
    if (dismissed != null &&
        clock.now().difference(dismissed) < const Duration(seconds: 30)) {
      debugPrint('${AdsInit.logTag}: appOpen cooldown after fullscreen ad');
      return;
    }
    final ad = _appOpen;
    final loadedAt = _appOpenLoadedAt;
    if (ad == null || loadedAt == null) {
      debugPrint('${AdsInit.logTag}: appOpen not loaded yet, loading');
      _loadAppOpen();
      return;
    }
    if (clock.now().difference(loadedAt) > const Duration(hours: 4)) {
      ad.dispose();
      _appOpen = null;
      _loadAppOpen();
      return;
    }
    _appOpen = null;
    _showing = true;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        AdsInit.lastFullscreenDismissedAt = clock.now();
        _showing = false;
        ad.dispose();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        _showing = false;
        ad.dispose();
      },
    );
    debugPrint('${AdsInit.logTag}: appOpen showing');
    ad.show();
  }
}
