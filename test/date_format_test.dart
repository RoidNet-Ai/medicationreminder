import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:medicationreminder/core/l10n/digits.dart';
import 'package:medicationreminder/core/state/app_state.dart';
import 'package:medicationreminder/core/theme/app_theme.dart';
import 'package:medicationreminder/data/app_spec.dart';
import 'package:medicationreminder/features/report/report_page.dart';

Widget _host(Widget page) => MaterialApp(
      theme: buildTheme(spec),
      home: MediaQuery(
        data: const MediaQueryData(size: Size(390, 844)),
        child: Directionality(textDirection: TextDirection.rtl, child: page),
      ),
    );

void main() {
  test('a date is written, not printed from the stored string', () {
    final date = DateTime(2026, 12, 20);
    expect(readableDate(date, 'en'), '20 December 2026');
    expect(readableDate(date, 'ar'), '20 ديسمبر 2026');
    expect(shortDate(date, 'en'), '20 Dec');
    expect(shortDate(date, 'ar'), '20 ديسمبر');
  });

  testWidgets('the Arabic report carries no machine dates', (tester) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day, 8);
    SharedPreferences.setMockInitialValues({
      'onboarded': true,
      'locale': 'ar',
      'flags': '{}',
      'medicines': jsonEncode([
        {
          'name': 'Ramipril',
          'rule': 'خذه حال تذكّرك له.',
          'times': ['08:00'],
        },
      ]),
      'entries': jsonEncode([
        {
          'date': today.toIso8601String(),
          'values': {'dose': '08:00|ramipril', 'medicine': 'Ramipril', 'taken': 1},
          'note': '',
        },
      ]),
    });
    final state = AppState();
    await state.load();

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_host(ReportPage(state: state)));
    await tester.pump(const Duration(milliseconds: 400));

    // The purity guard passes an ISO date because the digits are Latin in both
    // languages. A person reading Arabic sees a machine's date, so this checks
    // the shape of the date itself.
    final iso = RegExp(r'\d{4}-\d{2}-\d{2}');
    final texts = tester.widgetList<Text>(find.byType(Text)).map((t) => t.data ?? '');
    expect(texts.where(iso.hasMatch), isEmpty);
    expect(texts.any((t) => t.contains('ديسمبر') || t.contains('يناير')), isTrue);
  });
}
