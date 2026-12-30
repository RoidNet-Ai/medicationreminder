import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:medicationreminder/app.dart';
import 'package:medicationreminder/core/state/app_state.dart';
import 'package:medicationreminder/data/app_spec.dart';

void main() {
  testWidgets('home renders the app name and the guide entry', (tester) async {
    SharedPreferences.setMockInitialValues({'onboarded': true});
    final state = AppState();
    await state.load();
    await tester.pumpWidget(AppRoot(state: state));
    await tester.pumpAndSettle();
    expect(find.text(spec.nameEn), findsOneWidget);
    expect(find.text(spec.taglineEn), findsOneWidget);
  });
}
