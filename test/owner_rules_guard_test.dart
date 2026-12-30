// Owner-rules guard test (Muhammad, 2026-12-15) — copy to
// test/owner_rules_guard_test.dart in every RoidNet app and keep green
// in CI. Do not weaken it to pass; fix the app instead.
// Fails on: Arabic-Indic digits in lib/ (incl. ARB), a Turkish (+90)
// number in lib/, a phone number rendered as text, an Arabic-locale
// NumberFormat (digit conversion), a WhatsApp prefilled message
// that is not the approved app-development text, a fat bottom bar
// (height literal >= 80 in a file with a bottom navigation bar),
// icon-only delete/edit with no text label in the same file, a
// reserved banner placeholder height, or (when ARB files exist)
// no first-entry explanation strings, or a multi-digit hyphen range
// ("0-10") inside an Arabic string, which bidi renders reversed as
// "10-0". Store-image freshness after a redesign cannot be
// unit-tested; it is a flutter-review visual checklist item — never
// fake a test for it.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final libDir = Directory('lib');
  final files = libDir
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) =>
          f.path.endsWith('.dart') ||
          f.path.endsWith('.arb') ||
          f.path.endsWith('.json'))
      .toList();
  String read(File f) => f.readAsStringSync();
  bool isConfig(File f) => f.path.endsWith('app_config.dart');

  test('no multi-digit hyphen range inside an Arabic string', () {
    // "0-10" renders as "10-0" in an RTL paragraph: the digits of a
    // multi-digit number on one side of the hyphen break the run apart
    // and the hyphen carries the paragraph direction. Write the range
    // in words instead ("من 0 إلى 10"). Single-digit runs such as the
    // 5-4-3-2-1 grounding name are unaffected and allowed.
    final range = RegExp(r'(?<!\d)(\d+)\s*-\s*(\d+)(?!\d)');
    final arabic = RegExp(r'[\u0600-\u06FF]');
    for (final f in files) {
      var lineNo = 0;
      for (final line in read(f).split('\n')) {
        lineNo++;
        if (!arabic.hasMatch(line)) continue;
        for (final m in range.allMatches(line)) {
          final wide = m.group(1)!.length > 1 || m.group(2)!.length > 1;
          expect(wide, isFalse,
              reason: '${f.path}:$lineNo has the range "${m.group(0)}" in an '
                  'Arabic line; it renders reversed. Use words: من 0 إلى 10');
        }
      }
    }
  });

  test('no Arabic-Indic digits in lib (Latin 0-9 only)', () {
    for (final f in files) {
      for (final rune in read(f).runes) {
        final eastern = (rune >= 0x0660 && rune <= 0x0669) ||
            (rune >= 0x06F0 && rune <= 0x06F9);
        expect(eastern, isFalse,
            reason: '${f.path} contains Arabic-Indic digits; use 0-9');
      }
    }
  });

  test('no Turkish number and no number rendered as text', () {
    final turkish = RegExp(r'\+90[\s\-]?5|9055\d|0090');
    final rendered = RegExp(r'Text\([^)]*(whatsappNumber|contactPhone)');
    for (final f in files) {
      final src = read(f);
      expect(turkish.hasMatch(src), isFalse,
          reason: '${f.path} contains a Turkish (+90) number');
      expect(rendered.hasMatch(src), isFalse,
          reason: '${f.path} renders a phone number as text');
      if (!isConfig(f)) {
        expect(src.contains('+963') || src.contains('963933'), isFalse,
            reason:
                '${f.path} hardcodes the WhatsApp number outside AppConfig');
      }
    }
  });

  test('no Arabic-locale NumberFormat (digit conversion)', () {
    final arabicFormat = RegExp(r"NumberFormat[^;]*'ar");
    for (final f in files.where((f) => f.path.endsWith('.dart'))) {
      expect(arabicFormat.hasMatch(read(f)), isFalse,
          reason:
              "${f.path} formats numbers with an Arabic locale; use 'en'");
    }
  });

  test('WhatsApp message is the approved app-development text', () {
    final all = files.map(read).join('\n');
    expect(all.contains('أرغب في الاستفسار عن خدمات تطوير التطبيقات'),
        isTrue,
        reason: 'approved Arabic WhatsApp message missing');
    // Contact by market (2026-12-18): English leads with support email and
    // WhatsApp is support only, never a development-services pitch.
    expect(all.contains('info@roidnet.com'), isTrue,
        reason: 'English support email missing');
    expect(all.contains('I need help with the Medication Reminder app'),
        isTrue,
        reason: 'English WhatsApp support message missing');
    expect(all.contains('ملاحظات تطبيق'), isFalse,
        reason: 'app-notes WhatsApp message is forbidden');
  });

  test('slim bottom bar (no fat height literal)', () {
    final fat = RegExp(r'height:\s*(8\d|9\d|1\d\d)(\.0)?\b');
    for (final f in files.where((f) => f.path.endsWith('.dart'))) {
      final src = read(f);
      final hasBar = src.contains('NavigationBar') ||
          src.contains('BottomNavigationBar') ||
          src.contains('bottomNavigationBar');
      if (hasBar) {
        expect(fat.hasMatch(src), isFalse,
            reason:
                '${f.path} sets a fat bottom-bar height; keep it slim '
                '(~56-64dp incl. safe area)');
      }
    }
  });

  test('edit/delete are clear text actions, not icon-only', () {
    // A per-file regex cannot see the widget tree. It catches an obvious
    // icon-only action, and it cannot prove that a file which passes has a label
    // on the widget that matters: it reads green on the strength of any 'delete'
    // or 'edit' anywhere in the file, including the icon's own name, which is why
    // settings_page.dart passes on Icons.delete_forever alone. Treat a pass as
    // "nothing obvious", never as proof.
    //
    // Exact identifiers, not substrings: 'Icons.edit' matched Icons.edit_note (a
    // category glyph) and 'Icons.remove_circle' matched a stepper's minus, so two
    // apps failed on pictures rather than on actions.
    final actionIcon = RegExp(
        r'Icons\.(edit|edit_outlined|delete|delete_outline|delete_forever|'
        r'remove_circle|remove_circle_outline)\b');
    for (final f in files.where((f) => f.path.endsWith('.dart'))) {
      final src = read(f);
      final hasIcon = actionIcon.hasMatch(src);
      if (hasIcon) {
        final hasText = src.contains('Text(') &&
            (src.contains('delete') ||
                src.contains('edit') ||
                src.contains('حذف') ||
                src.contains('تعديل'));
        expect(hasText, isTrue,
            reason:
                '${f.path} has icon-only edit/delete; add clear text '
                'buttons (Edit/Delete, تعديل/حذف)');
      }
    }
  });

  test('no reserved banner placeholder height', () {
    final reserved = RegExp(
        r'(banner|BannerAd|adWidget)[^;]{0,200}SizedBox\(\s*height:\s*[4-9]\d',
        dotAll: true);
    for (final f in files.where((f) => f.path.endsWith('.dart'))) {
      expect(reserved.hasMatch(read(f)), isFalse,
          reason:
              '${f.path} reserves empty banner space; collapse to '
              'SizedBox.shrink() while loading/no-fill/Pro');
    }
  });

  test('first-entry explanation strings exist (when ARB present)', () {
    final arb = files.where((f) => f.path.endsWith('.arb')).toList();
    if (arb.isEmpty) return;
    final all = arb.map(read).join('\n').toLowerCase();
    final explained = all.contains('howitworks') ||
        all.contains('how_it_works') ||
        all.contains('explain') ||
        all.contains('firsttime') ||
        all.contains('first_time') ||
        all.contains('onboarding');
    expect(explained, isTrue,
        reason:
            'no first-entry explanation/onboarding strings in ARB; '
            'non-obvious features must explain themselves on first '
            'entry with a simple example');
  });
}
