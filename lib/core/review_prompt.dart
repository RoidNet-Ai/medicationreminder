import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'config/app_config.dart';

/// Rating prompt, owner rule 2026-12-18: only after a real value
/// moment (a saved entry, a finished week), never at launch, at most
/// once per 90 days and 3 times ever, official store UI first with a
/// short timeout, silent skip when it does not respond. The settings
/// button always responds and opens the store page.
class ReviewPrompt {
  ReviewPrompt._();

  static const _lastKey = 'review_last_asked';
  static const _countKey = 'review_ask_count';

  static Future<void> maybeAskAfterValueMoment() async {
    if (kIsWeb) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final count = prefs.getInt(_countKey) ?? 0;
      if (count >= 3) return;
      final last = prefs.getString(_lastKey);
      if (last != null) {
        final at = DateTime.tryParse(last);
        if (at != null && clock.now().difference(at).inDays < 90) return;
      }
      final review = InAppReview.instance;
      final available =
          await review.isAvailable().timeout(const Duration(seconds: 3),
              onTimeout: () => false);
      if (!available) return;
      await prefs.setString(_lastKey, clock.now().toIso8601String());
      await prefs.setInt(_countKey, count + 1);
      await review.requestReview().timeout(const Duration(seconds: 5),
          onTimeout: () {});
    } catch (_) {
      // Silent: a rating prompt must never break the app.
    }
  }

  /// Settings button: official UI once, else the store listing page.
  static Future<void> openStoreListing() async {
    try {
      final review = InAppReview.instance;
      final available =
          await review.isAvailable().timeout(const Duration(seconds: 3),
              onTimeout: () => false);
      if (available) {
        await review.openStoreListing(
            appStoreId: const String.fromEnvironment('APPLE_APP_ID'));
        return;
      }
    } catch (_) {}
    final uri = Uri.parse(
        'https://play.google.com/store/apps/details?id=${AppConfig.packageName}');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
