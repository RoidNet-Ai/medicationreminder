import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:medicationreminder/core/monetize/ad_config.dart';
import 'package:medicationreminder/core/monetize/billing.dart';

/// The fail-closed contract: a build with no ids runs the free app, requests no
/// ad and offers nothing to buy, and the ad request can never be personalised.
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    Billing.debugPackages = null;
  });

  test('no ids in the build means no ad is requested', () {
    expect(AdConfig.isConfigured, isFalse,
        reason: 'a build without a real banner unit id must request nothing');
    expect(AdConfig.bannerUnitId, isEmpty);
  });

  test('the ad request is non-personalised by construction', () {
    expect(AdConfig.nonPersonalized, isTrue,
        reason: 'the store forms declare tracking No and no ATT prompt is shown');
  });

  test('an unconfigured store sells nothing and gates nothing', () async {
    await Billing.start();
    expect(Billing.configured, isFalse);
    expect(await Billing.packages(), isEmpty,
        reason: 'no price is invented when the store is not wired');
    expect(await Billing.restore(), isFalse);
  });

  test('every ad request in lib is non-personalised', () {
    final bare = <String>[];
    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final lines = entity.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (!lines[i].contains('AdRequest(')) continue;
        if (!lines[i].contains('nonPersonalizedAds')) bare.add('${entity.path}:${i + 1}');
      }
    }
    expect(bare, isEmpty,
        reason: 'a personalised ad request beside a Tracking No declaration is a '
            'false declaration: $bare');
  });

  test('a paid person stays unlocked with no store and no network', () async {
    SharedPreferences.setMockInitialValues({'pro_entitlement': true});
    await Billing.start();
    expect(Billing.isPro.value, isTrue,
        reason: 'the cached entitlement is the answer when the store is absent');
    Billing.debugSetPro(false);
  });
}
