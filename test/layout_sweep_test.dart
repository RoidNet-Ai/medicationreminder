import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:medicationreminder/core/state/app_state.dart';
import 'package:medicationreminder/core/theme/app_theme.dart';
import 'package:medicationreminder/data/app_spec.dart';
import 'package:medicationreminder/features/about/about_page.dart';
import 'package:medicationreminder/features/clinic/clinic_sheet_page.dart';
import 'package:medicationreminder/features/guide/guide_page.dart';
import 'package:medicationreminder/features/history/history_page.dart';
import 'package:medicationreminder/features/home/home_page.dart';
import 'package:medicationreminder/features/home/today_page.dart';
import 'package:medicationreminder/features/log/log_page.dart';
import 'package:medicationreminder/features/medicines/medicine_store.dart';
import 'package:medicationreminder/features/medicines/medicines_page.dart';
import 'package:medicationreminder/features/signature/signature_section.dart';
import 'package:medicationreminder/features/program/program_page.dart';
import 'package:medicationreminder/features/report/report_page.dart';
import 'package:medicationreminder/features/settings/settings_page.dart';

Widget _host(Widget page, String lang, double scale, Size size) {
  return MaterialApp(
    theme: buildTheme(spec),
    home: MediaQuery(
      data: MediaQueryData(size: size, textScaler: TextScaler.linear(scale)),
      child: Directionality(
        textDirection: lang == 'ar' ? TextDirection.rtl : TextDirection.ltr,
        child: page,
      ),
    ),
  );
}

Future<void> _sweep(WidgetTester tester, String lang) async {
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
    'section': () => SectionPage(section: spec.sections.first, state: state),
    'log': () => LogPage(state: state),
    'report': () => ReportPage(state: state),
    'about': () => AboutPage(state: state),
    'settings': () => SettingsPage(state: state),
    'programme': () => ProgramPage(state: state),
    'clinic': () => ClinicSheetPage(state: state),
    'medicines': () => MedicinesPage(store: store, arabic: lang == 'ar'),
    'today': () => Scaffold(body: TodayPage(state: state, store: store, onTab: (_) {})),
    'history': () => HistoryPage(state: state, store: store),
    'signature': () => Scaffold(
          body: ListView(padding: const EdgeInsets.all(16), children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: SignatureSection(state: state, store: store),
              ),
            ),
          ]),
        ),
  };

  final failures = <String>[];
  for (final width in [320.0, 360.0]) {
    for (final scale in [1.0, 1.3]) {
      final size = Size(width, 720);
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      for (final entry in pages.entries) {
        await tester.pumpWidget(_host(entry.value(), lang, scale, size));
        await tester.pump(const Duration(milliseconds: 300));
        Object? error;
        while ((error = tester.takeException()) != null) {
          final diag = error is FlutterError
              ? error.diagnostics.map((d) => d.toStringDeep()).join(' || ')
              : '';
          final text = '$error || $diag'.split('\n').where((l) => l.contains('creator') || l.contains('RenderFlex') || l.contains('constraints') || l.contains('size:')).take(20).join(' | ');
          failures.add('${entry.key} @${width.toInt()} x$scale $lang: $text');
        }
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      }
    }
  }
  for (final failure in failures) {
    // ignore: avoid_print
    print('LAYOUT $failure');
  }
  expect(failures, isEmpty, reason: failures.join('\n'));
}

void main() {
  testWidgets('every screen lays out in English on a narrow phone',
      (tester) async {
    await _sweep(tester, 'en');
  });

  testWidgets('every screen lays out in Arabic on a narrow phone',
      (tester) async {
    await _sweep(tester, 'ar');
  });

  // The owner rule this checks: no English inside an Arabic page. The check
  // runs over every string the screens actually render, so a source title, a
  // badge or a button label that never got an Arabic form fails here instead
  // of reaching a phone.
  testWidgets('no English prose on the Arabic screens', (tester) async {
    SharedPreferences.setMockInitialValues({
      'onboarded': true,
      'locale': 'ar',
      'flags': '{}',
      'medicines':
          '[{"name":"ميتفورمين","rule":"تجاوزها إن تأخرت أكثر من ست ساعات ثم تابع كالمعتاد.","times":["08:00","20:00"]}]',
    });
    final state = AppState();
    await state.load();
    final store = MedicineStore();
    await store.load();

    final pages = <String, Widget>{
      'home': HomePage(state: state),
      'guide': GuidePage(state: state),
      'section': SectionPage(section: spec.sections.first, state: state),
      'log': LogPage(state: state),
      'report': ReportPage(state: state),
      'about': AboutPage(state: state),
      'settings': SettingsPage(state: state),
      'programme': ProgramPage(state: state),
      'clinic': ClinicSheetPage(state: state),
      'medicines': MedicinesPage(store: store, arabic: true),
    };

    // Words that are addresses rather than prose: a domain, a package id, and
    // the abbreviations the content itself uses.
    final allowed = <String>{'GOS', 'FODMAP', 'NHS', 'FDA', 'WHO', 'NICE', 'MHRA', 'RoidNet', 'English'};
    final latin = RegExp(r'[A-Za-z]{4,}');
    final failures = <String>[];

    for (final entry in pages.entries) {
      await tester.pumpWidget(_host(entry.value, 'ar', 1.0, const Size(390, 844)));
      await tester.pump(const Duration(milliseconds: 300));
      for (final element in find.byType(Text).evaluate()) {
        final widget = element.widget as Text;
        var text = widget.data ?? '';
        if (text.isEmpty) {
          final span = widget.textSpan;
          text = span?.toPlainText() ?? '';
        }
        if (text.isEmpty) continue;
        text = text
            .replaceAll(RegExp(r'https?://\S+'), ' ')
            .replaceAll(RegExp(r'\b[a-z0-9-]+(\.[a-z0-9-]+)+\b'), ' ')
            .replaceAll(RegExp(r'com\.roidnet\.\S+'), ' ');
        for (final match in latin.allMatches(text)) {
          final word = match.group(0)!;
          if (allowed.contains(word)) continue;
          failures.add('${entry.key}: "$word" in "$text"');
        }
      }
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    }
    for (final failure in failures) {
      // ignore: avoid_print
      print('ARABIC $failure');
    }
    expect(failures, isEmpty, reason: failures.join('\n'));
  });
}
