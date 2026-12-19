// Arabic boot, not Arabic pixels.
//
// The delegate list named the material delegate and then the English-only
// widgets delegate, so the framework refused the 'ar' locale: "this
// application's locale, ar, is not supported by all of its localization
// delegates". The error is swallowed by the framework's error handling, so the
// app still rendered, the layout sweep still passed, and the store captures
// still came out - every screen looked right and the app was throwing on every
// Arabic boot. The only way to see it is to boot the real app in Arabic and
// read the exception, which is what this does.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:medicationreminder/app.dart';
import 'package:medicationreminder/core/state/app_state.dart';

Future<AppState> _boot(String lang) async {
  SharedPreferences.setMockInitialValues({'locale': lang, 'onboarded': true});
  final state = AppState();
  await state.load();
  return state;
}

void main() {
  testWidgets('the app boots in Arabic without a localization error', (tester) async {
    final state = await _boot('ar');
    await tester.pumpWidget(AppRoot(state: state));
    await tester.pumpAndSettle();

    // Nothing thrown, and in particular no "not supported by all of its
    // localization delegates" for 'ar'.
    expect(tester.takeException(), isNull);

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.supportedLocales, contains(const Locale('ar')));
    expect(app.locale, const Locale('ar'));

    final context = tester.element(find.byType(Scaffold).first);
    expect(Localizations.localeOf(context), const Locale('ar'));

    // A framework string, not one of ours: it has to come back in Arabic rather
    // than falling back to the English default.
    final material = MaterialLocalizations.of(context);
    expect(material.okButtonLabel, isNot('OK'));
    expect(material.okButtonLabel.trim(), isNotEmpty);
  });

  testWidgets('English still resolves to English', (tester) async {
    final state = await _boot('en');
    await tester.pumpWidget(AppRoot(state: state));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.locale, const Locale('en'));
    final context = tester.element(find.byType(Scaffold).first);
    expect(Localizations.localeOf(context), const Locale('en'));
    expect(MaterialLocalizations.of(context).okButtonLabel, 'OK');
  });
}
