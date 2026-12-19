// What the two summary screens say, not only what they compute.
//
// The week and the report each put one headline number over the same four
// figures. The headline used to be a percentage of the doses that carried a
// record - "93%" beside a person who had logged a quarter of their doses - and
// that is the number anyone reads first. These tests hold the screens to the
// honest version: the headline is how much of the window carries a record at
// all, there is no bare percentage anywhere, the day list runs in one direction
// on both screens, both carry the colour key for the bars, and a dose the app
// counted but could not put on a time is said in words.
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:medicationreminder/core/l10n/digits.dart';
import 'package:medicationreminder/core/state/app_state.dart';
import 'package:medicationreminder/core/theme/app_theme.dart';
import 'package:medicationreminder/core/widgets/widgets.dart';
import 'package:medicationreminder/data/app_spec.dart';
import 'package:medicationreminder/features/program/program_page.dart';
import 'package:medicationreminder/features/report/report_page.dart';

Widget _host(Widget page, {String lang = 'en'}) {
  return MaterialApp(
    theme: buildTheme(spec),
    home: MediaQuery(
      data: const MediaQueryData(size: Size(390, 1400)),
      child: Directionality(
        textDirection: lang == 'ar' ? TextDirection.rtl : TextDirection.ltr,
        child: page,
      ),
    ),
  );
}

/// The screens are longer than a phone: scroll to the end so the list builds
/// the part under the fold before anything there is looked for.
Future<void> _scrollToEnd(WidgetTester tester) async {
  await tester.drag(find.byType(Scrollable).first, const Offset(0, -6000));
  await tester.pumpAndSettle();
}

Map<String, Object?> _entry(DateTime day, String medicine, int taken, int missed) => {
      'date': DateTime(day.year, day.month, day.day, 9).toIso8601String(),
      'values': {
        'medicine': medicine,
        'taken': taken,
        'missed': missed,
        'side': 2,
        'mood': 'ok',
      },
      'note': '',
    };

/// Two doses of Metformin a day, one of Atorvastatin at 22:00, and a person who
/// logged the way the pre-update form allowed: one entry a day, a count, at
/// 09:00 - which for Atorvastatin is nowhere near its dose.
Future<AppState> _boot({String lang = 'en', bool missedOnce = false}) async {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  SharedPreferences.setMockInitialValues({
    'onboarded': true,
    'example_cleared': true,
    'locale': lang,
    'flags': '{}',
    'medicines': jsonEncode([
      {'name': 'Metformin', 'rule': '', 'times': ['08:00', '20:00']},
      {'name': 'Atorvastatin', 'rule': '', 'times': ['22:00']},
    ]),
    'entries': jsonEncode([
      _entry(today.subtract(const Duration(days: 1)), 'Metformin', 2, 0),
      _entry(today.subtract(const Duration(days: 2)), 'Metformin', 2, 0),
      _entry(today.subtract(const Duration(days: 1)), 'Atorvastatin', 1, 0),
      if (missedOnce) _entry(today.subtract(const Duration(days: 3)), 'Metformin', 1, 1),
    ]),
  });
  final state = AppState();
  await state.load();
  return state;
}

void main() {
  testWidgets('the report headline is how much carries a record, and there is no bare percentage',
      (tester) async {
    final state = await _boot();
    await tester.pumpWidget(_host(ReportPage(state: state)));
    await tester.pumpAndSettle();

    // Two doses of Metformin and one of Atorvastatin a day for fourteen days,
    // and five doses logged: four Metformin, one Atorvastatin.
    expect(find.text('5 of 42 doses logged'), findsOneWidget);
    expect(find.textContaining('%'), findsNothing);
    await _scrollToEnd(tester);
    expect(find.byType(DayLegend), findsOneWidget);
  });

  testWidgets('the week headline uses the week\'s own denominator', (tester) async {
    final state = await _boot();
    await tester.pumpWidget(_host(ProgramPage(state: state)));
    await tester.pumpAndSettle();

    // Seven days: fourteen Metformin doses and seven Atorvastatin, five logged.
    expect(find.text('5 of 21 doses logged'), findsOneWidget);
    expect(find.textContaining('%'), findsNothing);
    await _scrollToEnd(tester);
    expect(find.byType(DayLegend), findsOneWidget);
  });

  testWidgets('a dose counted but not placed is said in words', (tester) async {
    final state = await _boot();
    await tester.pumpWidget(_host(ReportPage(state: state)));
    await tester.pumpAndSettle();

    // Atorvastatin's one dose sits eleven hours from the entry, so it is counted
    // and not placed - and the screen says so instead of leaving its own
    // numbers looking short.
    // The medicine cards are above the fold, so they are built already.
    expect(find.text('1 dose logged with no time'), findsOneWidget);
    expect(find.textContaining('2 doses logged with no time'), findsNothing);
  });

  testWidgets('the same sentence is on the week screen', (tester) async {
    final state = await _boot();
    await tester.pumpWidget(_host(ProgramPage(state: state)));
    await tester.pumpAndSettle();
    await _scrollToEnd(tester);
    expect(find.text('1 dose logged with no time'), findsOneWidget);
  });

  testWidgets('the Arabic screens say it in Arabic', (tester) async {
    final state = await _boot(lang: 'ar');
    await tester.pumpWidget(_host(ReportPage(state: state), lang: 'ar'));
    await tester.pumpAndSettle();
    expect(find.text('جرعة واحدة مسجّلة بدون وقت'), findsOneWidget);
    expect(find.textContaining('%'), findsNothing);
  });

  testWidgets('Arabic says one dose once, with no numeral in front of it',
      (tester) async {
    final state = await _boot(lang: 'ar', missedOnce: true);
    await tester.pumpWidget(_host(ReportPage(state: state), lang: 'ar'));
    await tester.pumpAndSettle();
    await _scrollToEnd(tester);
    // "جرعة واحدة" already says one dose; "1 جرعة واحدة" would say it twice.
    expect(find.textContaining('جرعة واحدة'), findsOneWidget);
    expect(find.textContaining('1 جرعة'), findsNothing);
    // And the overflow line counts with the noun, not with a pronoun.
    expect(find.textContaining('أخرى'), findsOneWidget);
    expect(find.textContaining('غيرها'), findsNothing);
  });

  testWidgets('both day lists run oldest first', (tester) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final oldest = today.subtract(const Duration(days: 13));
    final weekOldest = today.subtract(const Duration(days: 6));

    final state = await _boot();
    await tester.pumpWidget(_host(ReportPage(state: state)));
    await tester.pumpAndSettle();
    await _scrollToEnd(tester);
    final reportLabels = tester
        .widgetList<Text>(find.byType(Text))
        .map((text) => text.data ?? '')
        .toList();
    final reportOldest = reportLabels.indexOf(shortDate(oldest, 'en'));
    final reportNewest = reportLabels.indexOf(shortDate(today, 'en'));
    expect(reportOldest, isNonNegative);
    expect(reportNewest, greaterThan(reportOldest));

    await tester.pumpWidget(_host(ProgramPage(state: state)));
    await tester.pumpAndSettle();
    await _scrollToEnd(tester);
    final weekLabels = tester
        .widgetList<Text>(find.byType(Text))
        .map((text) => text.data ?? '')
        .toList();
    final weekFirst = weekLabels.indexWhere((text) => text.endsWith(' ${weekOldest.day}'));
    final weekLast = weekLabels.indexWhere((text) => text.endsWith(' ${today.day}'));
    expect(weekFirst, isNonNegative);
    expect(weekLast, greaterThan(weekFirst));
  });
}
