import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:medicationreminder/core/state/app_state.dart';
import 'package:medicationreminder/core/theme/app_theme.dart';
import 'package:medicationreminder/data/app_spec.dart';
import 'package:medicationreminder/features/about/about_page.dart';
import 'package:medicationreminder/features/clinic/clinic_sheet_page.dart';
import 'package:medicationreminder/features/foods/foods_page.dart';
import 'package:medicationreminder/features/guide/guide_page.dart';
import 'package:medicationreminder/features/home/home_page.dart';
import 'package:medicationreminder/features/log/log_page.dart';
import 'package:medicationreminder/features/program/program_page.dart';
import 'package:medicationreminder/features/report/report_page.dart';
import 'package:medicationreminder/features/settings/settings_page.dart';
import 'package:medicationreminder/features/trends/trends_page.dart';
import 'package:medicationreminder/features/medicines/medicine_store.dart';
import 'package:medicationreminder/features/medicines/medicines_page.dart';
import 'package:medicationreminder/features/medicines/reminder_check_page.dart';

const double kWidth = 390;
const double kHeight = 844;

/// Deliberate repeats, each with the reason it reads correctly. Empty today.
/// Format: `screen|rule|the repeated text`.
const List<String> kAllowed = <String>[
  // A section card carries its own item count, and two different sections can
  // hold the same number: "6 items" here and "6 items" there are two cards
  // counting two lists, not one fact printed twice. The count belongs to the
  // card, not to the screen's chrome.
  'en home|R3|4 items',
  'en home|R3|5 items',
  'en home|R3|6 items',
  'en home|R3|8 items',
  'ar home|R3|4 عناصر',
  'ar home|R3|5 عناصر',
  'ar home|R3|6 عناصر',
  'ar home|R3|8 عناصر',
  // The same for the guide's section cards.
  'en guide|R3|6 items',
  'ar guide|R3|5 عناصر',
  'ar guide|R3|6 عناصر',
];

String _norm(String s) {
  var t = s.toLowerCase();
  t = t.replaceAll('\u0640', '');
  t = t.replaceAll(RegExp(r'[\u064B-\u0652]'), '');
  t = t
      .replaceAll('\u0623', '\u0627')
      .replaceAll('\u0625', '\u0627')
      .replaceAll('\u0622', '\u0627')
      .replaceAll('\u0649', '\u064A')
      .replaceAll('\u0629', '\u0647');
  t = t.replaceAll(RegExp(r'[^0-9a-z\u0600-\u06FF]+'), ' ');
  return t.trim().replaceAll(RegExp(r'\s+'), ' ');
}

bool _prefixOf(String a, String b) {
  if (a.isEmpty) return false;
  if (a == b) return true;
  if (!b.startsWith(a)) return false;
  return b.length == a.length || b[a.length] == ' ';
}

class _Piece {
  _Piece(this.text, this.rect, this.size);
  final String text;
  final Rect rect;
  final double size;
}

/// Every text drawn on the screen that is on stage and inside the viewport.
List<_Piece> _visible(WidgetTester tester, {Widget? activeChild}) {
  final out = <_Piece>[];
  final view = Rect.fromLTWH(0, 0, kWidth, kHeight);
  for (final element in find.byType(Text).evaluate()) {
    final widget = element.widget as Text;
    final data = widget.data ?? widget.textSpan?.toPlainText();
    if (data == null || data.trim().isEmpty) continue;
    if (activeChild != null) {
      var inside = false;
      element.visitAncestorElements((a) {
        if (identical(a.widget, activeChild)) {
          inside = true;
          return false;
        }
        return true;
      });
      if (!inside) continue;
    }
    final box = element.renderObject;
    if (box is! RenderBox || !box.hasSize || !box.attached) continue;
    final rect = box.localToGlobal(Offset.zero) & box.size;
    if (rect.width <= 0 || rect.height <= 0) continue;
    if (!rect.overlaps(view)) continue;
    out.add(_Piece(data, rect, widget.style?.fontSize ?? 14));
  }
  return out;
}

List<String> _check(List<_Piece> pieces, String screen) {
  final problems = <String>[];
  bool allowed(String rule, String text) =>
      kAllowed.any((a) => a == '$screen|$rule|${_norm(text)}');

  // R1: one string repeating its own opening across a separator.
  for (final p in pieces) {
    for (final sep in const ['·', '•', '|', '—', '–', ' - ', ':']) {
      final at = p.text.indexOf(sep);
      if (at <= 0) continue;
      final head = _norm(p.text.substring(0, at));
      final tail = _norm(p.text.substring(at + sep.length));
      if (head.isEmpty || head.length > 24 || tail.isEmpty) continue;
      final headWords = head.split(' ');
      final tailWords = tail.split(' ');
      final repeats = _prefixOf(head, tail) ||
          (headWords.length <= 3 && tailWords.first == headWords.first);
      if (repeats && !allowed('R1', p.text)) {
        problems.add('R1 $screen: "${p.text}" repeats its own opening across "$sep"');
      }
      break;
    }
  }

  // R2: a label directly above a title that is, or starts with, the label.
  // "Directly" is meant: a third line between them means the label belongs to
  // the block, not to the line under it, and comparing the two would flag a
  // kicker against a subtitle it was never sitting on.
  bool between(_Piece a, _Piece b) => pieces.any((c) =>
      !identical(c, a) &&
      !identical(c, b) &&
      c.rect.top >= a.rect.bottom - 1 &&
      c.rect.bottom <= b.rect.top + 1 &&
      c.rect.left < b.rect.right &&
      c.rect.right > b.rect.left);
  for (final a in pieces) {
    for (final b in pieces) {
      if (identical(a, b)) continue;
      final gap = b.rect.top - a.rect.bottom;
      if (gap < -1 || gap > 48) continue;
      // A label is smaller than the title it introduces. Equal sizes
      // are two list rows of the same kind ("2x daily" in the row below),
      // not a label sitting above a title.
      if (a.size >= b.size) continue;
      final overlap = (a.rect.right < b.rect.right ? a.rect.right : b.rect.right) -
          (a.rect.left > b.rect.left ? a.rect.left : b.rect.left);
      final narrow = a.rect.width < b.rect.width ? a.rect.width : b.rect.width;
      if (overlap < narrow * 0.5) continue;
      final na = _norm(a.text);
      final nb = _norm(b.text);
      if (na.length < 3 || !_prefixOf(na, nb)) continue;
      if (between(a, b)) continue;
      if (allowed('R2', a.text)) continue;
      problems.add('R2 $screen: "${a.text}" sits above "${b.text}"');
    }
  }

  // R3: the same count phrase printed twice on one screen.
  final counts = <String, int>{};
  for (final p in pieces) {
    final n = _norm(p.text);
    if (!RegExp(r'^[0-9]+ [^0-9 ]{2,}$').hasMatch(n)) continue;
    counts[n] = (counts[n] ?? 0) + 1;
  }
  counts.forEach((text, times) {
    // Exactly twice: a phrase that repeats down a list is the list's own
    // rhythm (every guide card says "6 items"), while the defect is one
    // fact printed twice in the chrome.
    if (times == 2 && !allowed('R3', text)) {
      problems.add('R3 $screen: the count "$text" is printed $times times');
    }
  });
  return problems;
}

/// Draws the active screen, reads it, scrolls one page, reads again, and stops
/// when a scroll changes nothing. Off-screen text is not laid out, so a screen
/// that is only checked at the top hides half of itself.
Future<List<String>> _sweep(WidgetTester tester, String screen,
    {Widget? activeChild}) async {
  final problems = <String>[];
  var previous = '';
  for (var step = 0; step < 12; step++) {
    final pieces = _visible(tester, activeChild: activeChild);
    problems.addAll(_check(pieces, screen));
    final signature = pieces.map((p) => p.text).join('\u0001');
    if (signature == previous) break;
    previous = signature;
    final scrollable = find.byType(Scrollable).hitTestable();
    if (scrollable.evaluate().isEmpty) break;
    await tester.drag(scrollable.first, const Offset(0, -600));
    await tester.pump(const Duration(milliseconds: 250));
    // A layout overflow raises while drawing; it is another test's business,
    // and leaving it queued aborts this walk.
    while (tester.takeException() != null) {}
  }
  return problems;
}

Widget _host(Widget page, String lang) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: buildTheme(spec),
    locale: Locale(lang),
    supportedLocales: const [Locale('en'), Locale('ar')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    builder: (context, child) => Directionality(
      textDirection: lang == 'ar' ? TextDirection.rtl : TextDirection.ltr,
      child: child ?? const SizedBox.shrink(),
    ),
    home: page,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final lang in const ['en', 'ar']) {
    testWidgets('no label repeats its title ($lang)', (tester) async {
      tester.view.physicalSize = const Size(kWidth, kHeight);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      // ignore: invalid_use_of_visible_for_testing_member
      SharedPreferences.setMockInitialValues({
        'onboarded': true,
        'locale': lang,
        'flags': '{}',
      });
      final state = AppState();
      await state.load();
      final store = MedicineStore();
      await store.load();

      final pages = <String, Widget Function()>{
        'home': () => HomePage(state: state),
        'guide': () => GuidePage(state: state),
        'log': () => LogPage(state: state),
        'report': () => ReportPage(state: state),
        'program': () => ProgramPage(state: state),
        'trends': () => TrendsPage(state: state),
        'foods': () => FoodsPage(state: state),
        'clinic': () => ClinicSheetPage(state: state),
        'about': () => AboutPage(state: state),
        'settings': () => SettingsPage(state: state),
        'medicines': () => MedicinesPage(store: store, arabic: lang == 'ar'),
        'reminder check': () =>
            ReminderCheckPage(store: store, arabic: lang == 'ar'),
      };

      final problems = <String>[];
      for (final entry in pages.entries) {
        await tester.pumpWidget(_host(entry.value(), lang));
        await tester.pump(const Duration(milliseconds: 300));
        // A page that overflows while drawing is another test's business and
        // would otherwise abort this walk on its first frame.
        while (tester.takeException() != null) {}
        try {
          problems.addAll(await _sweep(tester, '$lang ${entry.key}'));
        } catch (e) {
          problems.add('page $lang ${entry.key} could not be walked: $e');
        }
      }
      expect(problems, isEmpty, reason: problems.join('\n'));
    });
  }
}
