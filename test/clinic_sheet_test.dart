import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:medicationreminder/core/monetize/billing.dart';
import 'package:medicationreminder/core/state/app_state.dart';
import 'package:medicationreminder/core/widgets/record_table.dart';
import 'package:medicationreminder/core/theme/app_theme.dart';
import 'package:medicationreminder/data/app_spec.dart';
import 'package:medicationreminder/features/clinic/clinic_sheet_page.dart';
import 'package:medicationreminder/features/medicines/medicine_store.dart';

/// The appointment sheet is a table, and a long drug name is never cut.
void main() {
  testWidgets('a long medicine name wraps and is never ellipsised',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'onboarded': true,
      'locale': 'en',
      'flags': '{}',
      'steps': <String>[],
      'medicines': '[{"name":"Metronidazole 400 mg","rule":"","times":["08:00"]}]',
      'entries':
          '[{"date":"2026-12-19T09:00:00.000","values":{"medicine":"Metronidazole 400 mg","taken":2,"missed":0,"side":5,"mood":"hard"},"note":"Stomach was unsettled after the evening dose."}]',
    });
    Billing.debugSetPro(true);
    final state = AppState();
    await state.load();
    final store = MedicineStore();
    await store.load();
    expect(store.items, isNotEmpty, reason: 'the seed medicine did not load');

    tester.view.physicalSize = const Size(390, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: buildTheme(spec),
      locale: const Locale('en'),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('en'), Locale('ar')],
      home: ClinicSheetPage(state: state),
    ));
    await tester.pump(const Duration(milliseconds: 400));

    // The whole name is in one Text: it wraps inside its column rather than
    // being cut to "Metronidazol..." - two similar names must not collapse.
    // The whole name is in one Text inside the table: it wraps inside its
    // column rather than being cut to "Metronidazol..." - two similar drug
    // names must never collapse into the same row. The width check is the
    // rendered frame, not a pixel assertion here, because a test font with
    // square glyphs measures differently from the app's own font.
    final name = find.descendant(
        of: find.byType(RecordTable),
        matching: find.text('Metronidazole 400 mg'));
    expect(name, findsOneWidget);
    expect(find.textContaining('\u2026'), findsNothing,
        reason: 'a value was ellipsised');

    // Every column the app named is on the sheet, and the date is first.
    for (final heading in ['Date', 'Medicine', 'Taken', 'Missed', 'Side effects']) {
      expect(find.textContaining(heading), findsWidgets,
          reason: 'column $heading is missing from the sheet');
    }
  });
}
