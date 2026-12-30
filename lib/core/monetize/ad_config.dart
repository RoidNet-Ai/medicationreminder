import 'package:flutter/foundation.dart';

/// AdMob ids pinned from the live AdMob records for medicationreminder
/// (Android and iOS, five units each), fetched by CI by exact name and
/// platform. Dart-defines may override; release never uses a test id.
/// Proof builds (ADMOB_PROOF and not release) use Google test units.
class AdConfig {
  AdConfig._();
  static const bool nonPersonalized = true;
  static const bool captureMode =
      bool.fromEnvironment('CAPTURE_MODE') && !kReleaseMode;
  static const bool proofTestAds =
      bool.fromEnvironment('ADMOB_PROOF') && !kReleaseMode;
  static const String testPublisher = 'ca-app-pub-3940256099942544';

  static const String _pinnedBannerAndroid = 'ca-app-pub-1953373847953177/7515298283';
  static const String _pinnedBannerIos = 'ca-app-pub-1953373847953177/6175752723';
  static const String _pinnedInterAndroid = 'ca-app-pub-1953373847953177/3304590538';
  static const String _pinnedInterIos = 'ca-app-pub-1953373847953177/1302699996';
  static const String _pinnedRewardedAndroid = 'ca-app-pub-1953373847953177/4595077741';
  static const String _pinnedRewardedIos = 'ca-app-pub-1953373847953177/3549589382';
  static const String _pinnedNativeAndroid = 'ca-app-pub-1953373847953177/1968914405';
  static const String _pinnedNativeIos = 'ca-app-pub-1953373847953177/2071399913';
  static const String _pinnedOpenAndroid = 'ca-app-pub-1953373847953177/9129219123';
  static const String _pinnedOpenIos = 'ca-app-pub-1953373847953177/8937647439';

  static const String _envBannerAndroid = String.fromEnvironment('ADMOB_BANNER_ANDROID');
  static const String _envBannerIos = String.fromEnvironment('ADMOB_BANNER_IOS');
  static const String _envInterAndroid = String.fromEnvironment('ADMOB_INTERSTITIAL_ANDROID');
  static const String _envInterIos = String.fromEnvironment('ADMOB_INTERSTITIAL_IOS');
  static const String _envRewardedAndroid = String.fromEnvironment('ADMOB_REWARDED_ANDROID');
  static const String _envRewardedIos = String.fromEnvironment('ADMOB_REWARDED_IOS');
  static const String _envNativeAndroid = String.fromEnvironment('ADMOB_NATIVE_ANDROID');
  static const String _envNativeIos = String.fromEnvironment('ADMOB_NATIVE_IOS');
  static const String _envOpenAndroid = String.fromEnvironment('ADMOB_APP_OPEN_ANDROID');
  static const String _envOpenIos = String.fromEnvironment('ADMOB_APP_OPEN_IOS');

  static bool get isIos => defaultTargetPlatform == TargetPlatform.iOS;
  static String _real(String env, String pinned) => env.isNotEmpty ? env : pinned;
  static String _pick(String real, String test) => proofTestAds ? test : real;

  static String get bannerUnitId => _pick(
      isIos ? _real(_envBannerIos, _pinnedBannerIos) : _real(_envBannerAndroid, _pinnedBannerAndroid),
      isIos ? 'ca-app-pub-3940256099942544/2934735716' : 'ca-app-pub-3940256099942544/6300978111');
  static String get interstitialUnitId => _pick(
      isIos ? _real(_envInterIos, _pinnedInterIos) : _real(_envInterAndroid, _pinnedInterAndroid),
      isIos ? 'ca-app-pub-3940256099942544/4411468910' : 'ca-app-pub-3940256099942544/1033173712');
  static String get rewardedUnitId => _pick(
      isIos ? _real(_envRewardedIos, _pinnedRewardedIos) : _real(_envRewardedAndroid, _pinnedRewardedAndroid),
      isIos ? 'ca-app-pub-3940256099942544/1712485313' : 'ca-app-pub-3940256099942544/5224354917');
  static String get nativeUnitId => _pick(
      isIos ? _real(_envNativeIos, _pinnedNativeIos) : _real(_envNativeAndroid, _pinnedNativeAndroid),
      isIos ? 'ca-app-pub-3940256099942544/3986624511' : 'ca-app-pub-3940256099942544/2247696110');
  static String get appOpenUnitId => _pick(
      isIos ? _real(_envOpenIos, _pinnedOpenIos) : _real(_envOpenAndroid, _pinnedOpenAndroid),
      isIos ? 'ca-app-pub-3940256099942544/5575463023' : 'ca-app-pub-3940256099942544/9257395921');

  static final RegExp _shape = RegExp(r'^ca-app-pub-\d{16}[~/]\d+$');
  static bool isUsable(String id) =>
      _shape.hasMatch(id) && (proofTestAds || !id.startsWith(testPublisher));
  static bool get isConfigured =>
      !captureMode &&
      isUsable(bannerUnitId) &&
      isUsable(interstitialUnitId) &&
      isUsable(rewardedUnitId) &&
      isUsable(nativeUnitId) &&
      isUsable(appOpenUnitId);
  static List<String> get missingFormats => [
        if (!isUsable(bannerUnitId)) 'banner',
        if (!isUsable(interstitialUnitId)) 'interstitial',
        if (!isUsable(rewardedUnitId)) 'rewarded',
        if (!isUsable(nativeUnitId)) 'native',
        if (!isUsable(appOpenUnitId)) 'appOpen',
      ];
}
