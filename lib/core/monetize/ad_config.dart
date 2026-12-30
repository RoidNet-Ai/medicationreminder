import 'package:flutter/foundation.dart';

/// AdMob identifiers, injected by CI as dart-defines from repo secrets
/// (ADMOB_BANNER_ANDROID, ADMOB_INTERSTITIAL_ANDROID, ...). Nothing is
/// committed and an empty/malformed id leaves that format off instead of
/// shipping a build that looks wired and earns nothing.
///
/// Proof builds may pass --dart-define=ADMOB_PROOF=true to use Google's
/// public test units on the emulator. The gate also requires
/// !kReleaseMode, so no release build can reach a test unit; without
/// it the test publisher is refused everywhere.
class AdConfig {
  AdConfig._();

  /// Non-personalised, always: no ATT, tracking declared No.
  static const bool nonPersonalized = true;

  static const bool captureMode =
      bool.fromEnvironment('CAPTURE_MODE') && !kReleaseMode;

  static const bool proofTestAds =
      bool.fromEnvironment('ADMOB_PROOF') && !kReleaseMode;

  static const String testPublisher = 'ca-app-pub-3940256099942544';

  static const String _androidBanner =
      String.fromEnvironment('ADMOB_BANNER_ANDROID');
  static const String _iosBanner = String.fromEnvironment('ADMOB_BANNER_IOS');
  static const String _androidInterstitial =
      String.fromEnvironment('ADMOB_INTERSTITIAL_ANDROID');
  static const String _iosInterstitial =
      String.fromEnvironment('ADMOB_INTERSTITIAL_IOS');
  static const String _androidRewarded =
      String.fromEnvironment('ADMOB_REWARDED_ANDROID');
  static const String _iosRewarded =
      String.fromEnvironment('ADMOB_REWARDED_IOS');
  static const String _androidNative =
      String.fromEnvironment('ADMOB_NATIVE_ANDROID');
  static const String _iosNative = String.fromEnvironment('ADMOB_NATIVE_IOS');
  static const String _androidAppOpen =
      String.fromEnvironment('ADMOB_APPOPEN_ANDROID');
  static const String _androidAppOpenAlt =
      String.fromEnvironment('ADMOB_APP_OPEN_ANDROID');
  static const String _iosAppOpen = String.fromEnvironment('ADMOB_APPOPEN_IOS');
  static const String _iosAppOpenAlt =
      String.fromEnvironment('ADMOB_APP_OPEN_IOS');

  // Google's public test units, proof builds only.
  static const String _testBannerAndroid =
      'ca-app-pub-3940256099942544/6300978111';
  static const String _testBannerIos = 'ca-app-pub-3940256099942544/2934735716';
  static const String _testInterstitialAndroid =
      'ca-app-pub-3940256099942544/1033173712';
  static const String _testInterstitialIos =
      'ca-app-pub-3940256099942544/4411468910';
  static const String _testRewardedAndroid =
      'ca-app-pub-3940256099942544/5224354917';
  static const String _testRewardedIos =
      'ca-app-pub-3940256099942544/1712485313';
  static const String _testNativeAndroid =
      'ca-app-pub-3940256099942544/2247696110';
  static const String _testNativeIos = 'ca-app-pub-3940256099942544/3986624511';
  static const String _testAppOpenAndroid =
      'ca-app-pub-3940256099942544/9257395921';
  static const String _testAppOpenIos =
      'ca-app-pub-3940256099942544/5575463023';

  static bool get isIos => defaultTargetPlatform == TargetPlatform.iOS;

  static String _pick(String real, String test) => proofTestAds ? test : real;

  static String get bannerUnitId => _pick(
      isIos ? _iosBanner : _androidBanner,
      isIos ? _testBannerIos : _testBannerAndroid);
  static String get interstitialUnitId => _pick(
      isIos ? _iosInterstitial : _androidInterstitial,
      isIos ? _testInterstitialIos : _testInterstitialAndroid);
  static String get rewardedUnitId => _pick(
      isIos ? _iosRewarded : _androidRewarded,
      isIos ? _testRewardedIos : _testRewardedAndroid);
  static String get nativeUnitId => _pick(
      isIos ? _iosNative : _androidNative,
      isIos ? _testNativeIos : _testNativeAndroid);
  static String get appOpenUnitId {
    final real = isIos
        ? (_iosAppOpen.isNotEmpty ? _iosAppOpen : _iosAppOpenAlt)
        : (_androidAppOpen.isNotEmpty ? _androidAppOpen : _androidAppOpenAlt);
    return _pick(real, isIos ? _testAppOpenIos : _testAppOpenAndroid);
  }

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
