import 'package:flutter/foundation.dart';

/// The AdMob identifiers this app is wired to, and the one rule that cannot be
/// forgotten at a call site.
///
/// Real ids arrive at build time from CI (`--dart-define=ADMOB_BANNER_*`), never
/// committed. An empty or malformed id leaves ads off rather than shipping a
/// build that looks wired and earns nothing: [isConfigured] is false and no
/// request is ever made.
class AdConfig {
  AdConfig._();

  /// Non-personalised, always. Both store forms declare tracking "No" and no
  /// App Tracking Transparency prompt is shown, so a personalised request would
  /// be a false declaration. It is a constant rather than an argument, so a
  /// banner cannot ask for a personalised ad by forgetting to pass it.
  static const bool nonPersonalized = true;

  /// Capture builds run with ads off: a screenshot may not carry an ad.
  static const bool captureMode =
      bool.fromEnvironment('CAPTURE_MODE') && !kReleaseMode;

  static const String _androidBanner = String.fromEnvironment(
    'ADMOB_BANNER_ANDROID',
  );
  static const String _iosBanner = String.fromEnvironment('ADMOB_BANNER_IOS');

  /// Google's public test publisher. Accepted nowhere: a store build that
  /// serves test ads earns nothing and looks wired.
  static const String testPublisher = 'ca-app-pub-3940256099942544';

  static bool get isIos => defaultTargetPlatform == TargetPlatform.iOS;

  static String get bannerUnitId => isIos ? _iosBanner : _androidBanner;

  static final RegExp _shape = RegExp(r'^ca-app-pub-\d{16}[~/]\d+$');

  static bool isUsable(String id) =>
      _shape.hasMatch(id) && !id.startsWith(testPublisher);

  /// False until a real banner unit id is in the build. Everything downstream
  /// reads this before touching the ads SDK.
  static bool get isConfigured => !captureMode && isUsable(bannerUnitId);
}
