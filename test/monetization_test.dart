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

  test('pinned real ids configure all five formats, never test ids', () {
    // Before the admob_pin workflow runs, ids may be empty; after it, all
    // five must be real. Either way a test publisher id must not appear.
    for (final id in [
      AdConfig.bannerUnitId,
      AdConfig.interstitialUnitId,
      AdConfig.rewardedUnitId,
      AdConfig.nativeUnitId,
      AdConfig.appOpenUnitId,
    ]) {
      expect(id.startsWith(AdConfig.testPublisher), isFalse);
    }
    if (AdConfig.bannerUnitId.isNotEmpty) {
      expect(AdConfig.isConfigured, isTrue);
      expect(AdConfig.missingFormats, isEmpty);
    }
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

  test('the store page copy has both languages in one file', () {
    // Resolved from the working directory and then its parents, so a tree that
    // runs the tests from a subdirectory still finds the file it committed.
    File? file;
    var dir = Directory.current;
    for (var i = 0; i < 4; i++) {
      final candidate = File('${dir.path}/docs/store-copy.md');
      if (candidate.existsSync()) {
        file = candidate;
        break;
      }
      dir = dir.parent;
    }
    expect(file, isNotNull,
        reason: 'the store page reads docs/store-copy.md from the repo; looked in '
            'and above ${Directory.current.path}');
    final text = file!.readAsStringSync();
    expect(text.contains('## English'), isTrue);
    expect(text.contains('## Arabic'), isTrue);
    final arabic = RegExp(r'[؀-ۿ]').allMatches(text).length;
    expect(arabic, greaterThan(600),
        reason: 'the Arabic listing must be real text, not a heading; found '
            '$arabic Arabic characters');
    expect(text.contains('Contains ads: yes'), isTrue,
        reason: 'the page and the code must agree that the app shows ads');
  });

  test('a paid person stays unlocked with no store and no network', () async {
    SharedPreferences.setMockInitialValues({'pro_entitlement': true});
    await Billing.start();
    expect(Billing.isPro.value, isTrue,
        reason: 'the cached entitlement is the answer when the store is absent');
    Billing.debugSetPro(false);
  });
}
