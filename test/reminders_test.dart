import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:medicationreminder/core/state/app_state.dart';
import 'package:medicationreminder/features/medicines/dose_plan.dart';
import 'package:medicationreminder/features/medicines/medicine_store.dart';

void main() {
  test('a medicine keeps its dose times, sorted, across a reload', () async {
    SharedPreferences.setMockInitialValues({});
    final store = MedicineStore();
    await store.load();
    await store.save('Metformin', 'Skip it if more than six hours late.',
        times: ['20:00', '08:00', '08:00', 'not a time']);
    expect(store.items.single.times, ['08:00', '20:00']);
    expect(store.hasTimes, isTrue);

    final reloaded = MedicineStore();
    await reloaded.load();
    expect(reloaded.items.single.times, ['08:00', '20:00']);
    expect(reloaded.ruleFor('metformin'), contains('six hours'));
  });

  test('editing the rule alone does not wipe the reminder times', () async {
    SharedPreferences.setMockInitialValues({});
    final store = MedicineStore();
    await store.load();
    await store.save('Metformin', 'First rule.', times: ['08:00']);
    await store.save('Metformin', 'Second rule.');
    expect(store.items.single.times, ['08:00']);
    expect(store.ruleFor('Metformin'), 'Second rule.');
  });

  test('a dose time that went by with nothing logged is missed', () {
    final now = DateTime(2026, 5, 4, 14, 0);
    final medicines = [
      const Medicine(name: 'Metformin', rule: 'Ask the pharmacist.', times: ['08:00', '20:00']),
    ];
    final rail = buildRail(medicines: medicines, entries: const [], now: now);
    expect(rail.length, 2);
    expect(rail.first.clock, '08:00');
    expect(rail.first.status, DoseStatus.missed);
    expect(rail.first.rule, 'Ask the pharmacist.');
    expect(rail.last.clock, '20:00');
    expect(rail.last.status, DoseStatus.upcoming);
  });

  test('a dose logged a few minutes late counts as that dose, not as a miss', () {
    final now = DateTime(2026, 5, 4, 14, 0);
    final medicines = [
      const Medicine(name: 'Metformin', rule: '', times: ['08:00']),
    ];
    final entries = [
      LogEntry(
        date: DateTime(2026, 5, 4, 8, 7),
        values: const {'taken': 1, 'missed': 0, 'medicine': 'metformin'},
      ),
    ];
    final rail = buildRail(medicines: medicines, entries: entries, now: now);
    expect(rail.length, 1);
    expect(rail.single.status, DoseStatus.taken);
  });

  test('a dose logged as missed stays missed and carries the rule', () {
    final now = DateTime(2026, 5, 4, 14, 0);
    final medicines = [
      const Medicine(name: 'Metformin', rule: 'Take half the dose.', times: ['08:00']),
    ];
    final entries = [
      LogEntry(
        date: DateTime(2026, 5, 4, 9, 30),
        values: const {'taken': 0, 'missed': 1, 'medicine': 'Metformin'},
      ),
    ];
    final rail = buildRail(medicines: medicines, entries: entries, now: now);
    expect(rail.single.status, DoseStatus.missed);
    expect(rail.single.rule, 'Take half the dose.');
  });

  test('a dose inside the grace window is due, not missed', () {
    final now = DateTime(2026, 5, 4, 8, 10);
    final medicines = [
      const Medicine(name: 'Metformin', rule: '', times: ['08:00']),
    ];
    final rail = buildRail(medicines: medicines, entries: const [], now: now);
    expect(rail.single.status, DoseStatus.due);
  });

  test('a dose logged for a medicine with no times still appears', () {
    final now = DateTime(2026, 5, 4, 14, 0);
    final entries = [
      LogEntry(
        date: DateTime(2026, 5, 4, 11, 0),
        values: const {'taken': 1, 'missed': 0, 'medicine': 'Vitamin D'},
      ),
    ];
    final rail = buildRail(medicines: const [], entries: entries, now: now);
    expect(rail.single.medicine, 'Vitamin D');
    expect(rail.single.status, DoseStatus.taken);
    expect(rail.single.planned, isFalse);
  });

  test('yesterday does not leak into today', () {
    final now = DateTime(2026, 5, 4, 14, 0);
    final medicines = [
      const Medicine(name: 'Metformin', rule: '', times: ['08:00']),
    ];
    final entries = [
      LogEntry(
        date: DateTime(2026, 5, 3, 8, 0),
        values: const {'taken': 1, 'missed': 0, 'medicine': 'Metformin'},
      ),
    ];
    final rail = buildRail(medicines: medicines, entries: entries, now: now);
    expect(rail.length, 1);
    expect(rail.single.status, DoseStatus.missed);
  });
}
