import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_config.dart';

/// How far the ads path got. A banner shows only in [ready].
enum AdsState { unconfigured, initFailed, ready }

/// The ads SDK, started once and never allowed to break the app.
///
/// No consent form is loaded: the request is non-personalised (see
/// [AdConfig.nonPersonalized]) and the apps are published in Arabic-speaking
/// markets. If one is ever published in the EEA or the UK, the UMP form has to
/// be added before that release; the decision is written down in docs.
class AdsInit {
  AdsInit._();

  static final ValueNotifier<bool> ready = ValueNotifier<bool>(false);
  static AdsState state = AdsState.unconfigured;
  static String? error;

  static String get logLine =>
      error == null ? 'Ads: ${state.name}' : 'Ads: ${state.name} $error';

  /// Never throws. A build with no ids, no network or a failing SDK runs with
  /// ads off and every screen unchanged.
  static Future<AdsState> start() async {
    ready.value = false;
    error = null;
    if (kIsWeb || !AdConfig.isConfigured) {
      state = AdsState.unconfigured;
      debugPrint(logLine);
      return state;
    }
    try {
      await MobileAds.instance.initialize();
      state = AdsState.ready;
      ready.value = true;
    } catch (e) {
      error = '$e';
      state = AdsState.initFailed;
      ready.value = false;
    }
    debugPrint(logLine);
    return state;
  }
}
