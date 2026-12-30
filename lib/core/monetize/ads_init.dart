import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_config.dart';

enum AdsState { unconfigured, consentFailed, consentDenied, initFailed, ready }

/// Consent first (UMP where required), then the ads SDK. Every failure is a
/// named state with a log line a device run can grep; a silent no-ads build
/// is how a green CI once proved nothing.
class AdsInit {
  AdsInit._();

  static final ValueNotifier<bool> adsReady = ValueNotifier<bool>(false);

  /// Backwards-compatible alias used by the banner.
  static ValueNotifier<bool> get ready => adsReady;

  static final Completer<void> _readyCompleter = Completer<void>();

  static Future<void> whenReady() =>
      adsReady.value ? Future<void>.value() : _readyCompleter.future;

  static AdsState state = AdsState.unconfigured;
  static String? error;

  /// Pro removes every ad; set from Billing in main.
  static bool pro = false;

  static DateTime? lastFullscreenDismissedAt;

  static const String logTag = 'AdsInit';

  static String get logLine =>
      error == null ? '$logTag: ${state.name}' : '$logTag: ${state.name} $error';

  static Future<AdsState> start({
    Future<bool> Function()? askConsent,
    Future<bool> Function()? canRequestAds,
    Future<void> Function()? initialize,
    bool? configured,
  }) async {
    adsReady.value = false;
    error = null;
    if (kIsWeb || !(configured ?? AdConfig.isConfigured)) {
      state = AdsState.unconfigured;
      debugPrint('$logTag: unconfigured missing=${AdConfig.missingFormats}');
      return state;
    }
    final check =
        canRequestAds ?? () => ConsentInformation.instance.canRequestAds();
    var allowed = false;
    try {
      allowed = await (askConsent ?? _askConsent)();
    } catch (e) {
      error = '$e';
      state = AdsState.consentFailed;
      debugPrint('$logTag: consent update failed $error');
      try {
        allowed = await check();
      } catch (_) {
        allowed = false;
      }
    }
    if (!allowed) {
      state = AdsState.consentDenied;
      debugPrint(logLine);
      return state;
    }
    debugPrint('$logTag: canRequestAds=$allowed');
    try {
      await MobileAds.instance.updateRequestConfiguration(
        RequestConfiguration(
          ageRestrictedTreatment: AgeRestrictedTreatment.unspecified,
          maxAdContentRating: MaxAdContentRating.t,
        ),
      );
      await (initialize ?? MobileAds.instance.initialize)();
    } catch (e) {
      state = AdsState.initFailed;
      error = '$e';
      debugPrint(logLine);
      return state;
    }
    state = AdsState.ready;
    adsReady.value = true;
    if (!_readyCompleter.isCompleted) _readyCompleter.complete();
    debugPrint(logLine);
    return state;
  }

  static Future<bool> _askConsent() async {
    await _updateConsentInfo(retries: 1);
    await ConsentForm.loadAndShowConsentFormIfRequired((FormError? e) {
      if (e != null) debugPrint('$logTag: consent form ${e.message}');
    });
    return ConsentInformation.instance.canRequestAds();
  }

  static Future<void> _updateConsentInfo({required int retries}) async {
    final done = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () {
        if (!done.isCompleted) done.complete();
      },
      (FormError e) {
        if (!done.isCompleted) {
          done.completeError(StateError('consent ${e.errorCode}: ${e.message}'));
        }
      },
    );
    try {
      await done.future;
    } catch (_) {
      if (retries <= 0) rethrow;
      await Future<void>.delayed(const Duration(seconds: 3));
      await _updateConsentInfo(retries: retries - 1);
    }
  }

  /// Privacy options (consent change) for Settings, where required.
  static Future<bool> privacyOptionsRequired() async {
    try {
      final status = await ConsentInformation.instance
          .getPrivacyOptionsRequirementStatus();
      return status == PrivacyOptionsRequirementStatus.required;
    } catch (_) {
      return false;
    }
  }

  static void showPrivacyOptions() {
    ConsentForm.loadConsentForm(
      (form) => form.show((e) {
        if (e != null) debugPrint('$logTag: privacy form ${e.message}');
      }),
      (e) => debugPrint('$logTag: privacy form load ${e.message}'),
    );
  }
}
