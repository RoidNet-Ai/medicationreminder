import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:medicationreminder/features/medicines/medicine_store.dart';

void main() {
  test('a rule is found for the medicine that was saved, whatever the case', () async {
    SharedPreferences.setMockInitialValues({});
    final store = MedicineStore();
    await store.load();
    expect(store.items, isEmpty);

    await store.save('Metformin', 'Skip it if more than six hours late.');
    expect(store.ruleFor('metformin'), contains('Skip it'));
    expect(store.ruleFor('  METFORMIN '), contains('Skip it'));
    expect(store.ruleFor('Insulin'), isNull);

    // Saving the same medicine again edits it rather than adding a second one.
    await store.save('metformin', 'Take half the dose.');
    expect(store.items.length, 1);
    expect(store.ruleFor('Metformin'), 'Take half the dose.');

    await store.remove('Metformin');
    expect(store.items, isEmpty);
    expect(store.ruleFor('Metformin'), isNull);
  });

  test('a medicine with no rule does not pretend to have one', () async {
    SharedPreferences.setMockInitialValues({});
    final store = MedicineStore();
    await store.load();
    await store.save('Atorvastatin', '');
    expect(store.items.length, 1);
    expect(store.ruleFor('Atorvastatin'), isNull);
  });
}
