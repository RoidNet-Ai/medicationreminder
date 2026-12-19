import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:medicationreminder/core/monetize/ad_config.dart';
import 'package:medicationreminder/core/monetize/billing.dart';

/// Code only: line and block comments blanked, string literals masked, and the
/// line count kept so an offence reports the line a person can open. ad_config
/// documents the rule with the words "AdRequest() is a personalised request",
/// and a scan over raw text reads that sentence as an offence.
List<String> codeLines(String source) {
  final out = <String>[];
  var inBlock = false;
  for (final raw in source.split('\n')) {
    final line = StringBuffer();
    var i = 0;
    while (i < raw.length) {
      if (inBlock) {
        final end = raw.indexOf('*/', i);
        if (end < 0) {
          i = raw.length;
        } else {
          inBlock = false;
          i = end + 2;
        }
        continue;
      }
      if (raw.startsWith('/*', i)) {
        inBlock = true;
        i += 2;
        continue;
      }
      if (raw.startsWith('//', i)) break;
      final ch = raw[i];
      if (ch == "'" || ch == '"') {
        line.write(ch);
        i++;
        while (i < raw.length) {
          final c = raw[i];
          line.write(c);
          i++;
          if (c == '\\') {
            if (i < raw.length) {
              line.write(raw[i]);
              i++;
            }
          } else if (c == ch) {
            break;
          }
        }
        continue;
      }
      line.write(ch);
      i++;
    }
    out.add(line.toString());
  }
  return out;
}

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
      final lines = codeLines(entity.readAsStringSync());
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
    final file = File('docs/store-copy.md');
    expect(file.existsSync(), isTrue,
        reason: 'the store page reads docs/store-copy.md from the repo');
    final text = file.readAsStringSync();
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
