import 'package:flutter_test/flutter_test.dart';
import 'package:medicationreminder/core/state/app_state.dart';
import 'package:medicationreminder/features/medicines/dose_plan.dart';
import 'package:medicationreminder/features/medicines/medicine_store.dart';
import 'package:medicationreminder/features/report/adherence.dart';

LogEntry dose(DateTime when, String medicine, String clock,
        {bool taken = true}) =>
    LogEntry(date: when, values: {
      'medicine': medicine,
      'dose': doseKey(medicine, clock),
      'taken': taken ? 1 : 0,
      'missed': taken ? 0 : 1,
    });

void main() {
  final now = DateTime(2026, 12, 19, 21, 0);
  const metformin = Medicine(name: 'Metformin', rule: '', times: ['08:00', '20:00']);
  const statin = Medicine(name: 'Atorvastatin', rule: '', times: ['21:00']);

  test('every time on every day of the window is due', () {
    final summary = buildAdherence(
      medicines: const [metformin, statin],
      entries: const [],
      now: now,
      days: 7,
    );
    // 2 + 1 doses a day for 7 days.
    expect(summary.due, 21);
    expect(summary.taken, 0);
    expect(summary.missed, 0);
    expect(summary.unrecorded, 21);
    expect(summary.takenShare, isNull);
  });

  test('taken and skipped come from the dose keys, not from the count field', () {
    final entries = [
      dose(DateTime(2026, 12, 19, 8, 5), 'Metformin', '08:00'),
      dose(DateTime(2026, 12, 18, 8, 10), 'Metformin', '08:00', taken: false),
    ];
    final summary = buildAdherence(
      medicines: const [metformin],
      entries: entries,
      now: now,
      days: 7,
    );
    expect(summary.taken, 1);
    expect(summary.missed, 1);
    expect(summary.due, 14);
    expect(summary.unrecorded, 12);
    expect(summary.takenShare, 0.5);
  });

  test('a dose outside the window is not counted', () {
    final entries = [dose(DateTime(2026, 11, 1, 8, 5), 'Metformin', '08:00')];
    final summary = buildAdherence(
      medicines: const [metformin],
      entries: entries,
      now: now,
      days: 7,
    );
    expect(summary.taken, 0);
    expect(summary.unrecorded, 14);
  });

  test('per medicine rows name each medicine and its own numbers', () {
    final entries = [
      dose(DateTime(2026, 12, 19, 21, 2), 'Atorvastatin', '21:00', taken: false),
    ];
    final summary = buildAdherence(
      medicines: const [metformin, statin],
      entries: entries,
      now: now,
      days: 7,
    );
    final row = summary.perMedicine.firstWhere((item) => item.name == 'Atorvastatin');
    expect(row.due, 7);
    expect(row.missed, 1);
    expect(row.unrecorded, 6);
    expect(mostSkipped(summary)?.name, 'Atorvastatin');
  });

  test('nothing skipped means no worst medicine', () {
    final summary = buildAdherence(
      medicines: const [metformin],
      entries: const [],
      now: now,
      days: 7,
    );
    expect(mostSkipped(summary), isNull);
  });

  test('doses with no record are the past ones only, and skip the answered', () {
    final entries = [dose(DateTime(2026, 12, 19, 8, 5), 'Metformin', '08:00')];
    final missing = unrecordedDoses(
      medicines: const [metformin],
      entries: entries,
      now: now,
      days: 2,
    );
    // Yesterday: 08:00 and 20:00 unanswered. Today: 08:00 answered, 20:00
    // answered too by the entry above? No - only 08:00 is answered, and 20:00
    // today is past the grace window at 21:00, so it counts.
    expect(missing.length, 3);
    expect(missing.any((row) => row.contains('08:00|Metformin')), isTrue);
  });

  test('a dose that is not due yet today is not called missing', () {
    final missing = unrecordedDoses(
      medicines: const [statin],
      entries: const [],
      now: DateTime(2026, 12, 19, 9, 0),
      days: 1,
    );
    expect(missing, isEmpty);
  });
}
