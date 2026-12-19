// Entries a user already had before doses carried a key.
//
// The log form writes medicine, taken, missed, side effects and mood; it has
// never written a dose key, and neither did any version before 2026-12-19. So
// every entry a user stored before that update - and every entry typed into the
// log form after it - arrives with no `dose` value.
//
// buildAdherence and unrecordedDoses used to skip exactly those entries
// (`if (dose == null) continue`), so a user with months of history was told they
// had taken nothing, skipped nothing, and that every dose they had logged had
// "no record" - while the log screen went on listing the same entries and the
// home rail went on answering today. These tests are the guard: they build the
// pre-update shape, run the same arithmetic the week tab and the report run, and
// fail if an entry the app is holding stops being counted.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:medicationreminder/core/state/app_state.dart';
import 'package:medicationreminder/features/medicines/dose_plan.dart';
import 'package:medicationreminder/features/medicines/medicine_store.dart';
import 'package:medicationreminder/features/report/adherence.dart';

/// An entry in the shape the log form has always written: the medicine by name,
/// the counts, the side-effect scale and the mood. No dose key.
LogEntry typed(
  DateTime when,
  String medicine, {
  int taken = 0,
  int missed = 0,
  int side = 2,
  String mood = 'ok',
  String note = '',
}) =>
    LogEntry(
      date: when,
      values: {
        'medicine': medicine,
        'taken': taken,
        'missed': missed,
        'side': side,
        'mood': mood,
      },
      note: note,
    );

void main() {
  const metformin = Medicine(name: 'Metformin', rule: '', times: ['08:00', '20:00']);

  group('a history written before doses carried a key', () {
    // 21:00, so every dose in the window has already gone by: nothing is left
    // uncounted merely because it is still ahead.
    final now = DateTime(2026, 12, 19, 21, 0);
    final entries = [
      typed(DateTime(2026, 12, 19, 8, 10), 'Metformin', taken: 1, note: 'After breakfast.'),
      typed(DateTime(2026, 12, 19, 20, 5), 'Metformin', taken: 1),
      typed(DateTime(2026, 12, 18, 8, 0), 'Metformin', missed: 1, side: 4, mood: 'hard'),
      typed(DateTime(2026, 12, 17, 20, 40), 'Metformin', taken: 1),
    ];

    test('the week counts them: 3 taken, 1 skipped, 10 with no record', () {
      final summary = buildAdherence(
        medicines: const [metformin],
        entries: entries,
        now: now,
        days: 7,
      );
      // Two doses a day for seven days.
      expect(summary.due, 14);
      expect(summary.taken, 3);
      expect(summary.missed, 1);
      expect(summary.unrecorded, 10);
      expect(summary.takenShare, 0.75);
      // Nothing is counted twice and nothing goes missing.
      expect(summary.taken + summary.missed + summary.unrecorded, summary.due);
    });

    test('the report counts them over its own window', () {
      final summary = buildAdherence(
        medicines: const [metformin],
        entries: entries,
        now: now,
        days: 14,
      );
      expect(summary.due, 28);
      expect(summary.taken, 3);
      expect(summary.missed, 1);
      expect(summary.unrecorded, 24);
    });

    test('the doses they logged are not named as having no record', () {
      final missing = unrecordedDoses(
        medicines: const [metformin],
        entries: entries,
        now: now,
        days: 7,
      );
      final named = missing.toSet();
      expect(named, isNot(contains('2026-12-19T00:00:00.000|08:00|Metformin')));
      expect(named, isNot(contains('2026-12-19T00:00:00.000|20:00|Metformin')));
      expect(named, isNot(contains('2026-12-18T00:00:00.000|08:00|Metformin')));
      expect(named, isNot(contains('2026-12-17T00:00:00.000|20:00|Metformin')));
      // The ten doses they did not log are still named, so the list stays useful.
      expect(missing.length, 10);
      expect(named, contains('2026-12-18T00:00:00.000|20:00|Metformin'));
    });

    test('a keyed entry and a typed one for the same dose are both counted once', () {
      final both = [
        ...entries,
        LogEntry(date: DateTime(2026, 12, 19, 8, 3), values: {
          'medicine': 'Metformin',
          'dose': doseKey('Metformin', '08:00'),
          'taken': 1,
          'missed': 0,
        }),
      ];
      final summary = buildAdherence(
        medicines: const [metformin],
        entries: both,
        now: now,
        days: 7,
      );
      // The keyed entry answers 08:00 today, the typed one is left over and is
      // still a dose the person recorded: 4 logged entries, 4 counted.
      expect(summary.taken, 4);
      expect(summary.missed, 1);
      expect(summary.unrecorded, 9);
    });

    test('a typed entry for a medicine with no times still counts', () {
      final summary = buildAdherence(
        medicines: const [metformin],
        entries: [
          ...entries,
          typed(DateTime(2026, 12, 16, 13, 0), 'Ibuprofen', taken: 2),
        ],
        now: now,
        days: 7,
      );
      final row = summary.perMedicine.firstWhere((item) => item.name == 'Ibuprofen');
      // Two doses, as the entry says, and no due dose to place them on.
      expect(row.taken, 2);
      expect(row.due, 0);
      // A medicine with no times cannot have an unrecorded dose.
      expect(row.unrecorded, 0);
    });
  });

  group('the log form asked for a count, not a dose', () {
    final now = DateTime(2026, 12, 19, 21, 0);

    test('an entry saying two doses were taken answers both of that day\'s doses', () {
      // The commonest shape of stored history: one entry a day, "taken: 2", for
      // a medicine that is due twice.
      final entries = [
        for (final day in [19, 18, 17])
          typed(DateTime(2026, 12, day, 9, 0), 'Metformin', taken: 2),
      ];
      final summary = buildAdherence(
        medicines: const [metformin],
        entries: entries,
        now: now,
        days: 7,
      );
      expect(summary.due, 14);
      expect(summary.taken, 6);
      expect(summary.missed, 0);
      expect(summary.unrecorded, 8);
      final row = summary.perMedicine.firstWhere((item) => item.name == 'Metformin');
      expect(row.taken, 6);
      // The count and the named doses agree: the three logged days are not
      // offered back as work to do.
      final missing = unrecordedDoses(
        medicines: const [metformin],
        entries: entries,
        now: now,
        days: 7,
      );
      expect(missing.length, 8);
      expect(missing.where((dose) => dose.contains('2026-12-19T00:00:00.000')), isEmpty);
      expect(missing.where((dose) => dose.contains('2026-12-18T00:00:00.000')), isEmpty);
    });

    test('one claimed dose answers one dose, and the other stays with the clock', () {
      final entries = [typed(DateTime(2026, 12, 19, 9, 0), 'Metformin', taken: 1)];
      final summary = buildAdherence(
        medicines: const [metformin],
        entries: entries,
        now: now,
        days: 7,
      );
      expect(summary.taken, 1);
      expect(summary.unrecorded, 13);
      final missing = unrecordedDoses(
        medicines: const [metformin],
        entries: entries,
        now: now,
        days: 7,
      );
      // The evening dose is 11 hours from the entry: the window is not widened
      // to claim it, so it is named as having no record.
      expect(missing, contains('2026-12-19T00:00:00.000|20:00|Metformin'));
      expect(missing, isNot(contains('2026-12-19T00:00:00.000|08:00|Metformin')));
    });

    test('a claim bigger than the day counts every dose without inventing one', () {
      const once = Medicine(name: 'Ramipril', rule: '', times: ['08:00']);
      final summary = buildAdherence(
        medicines: const [once],
        entries: [typed(DateTime(2026, 12, 19, 9, 0), 'Ramipril', taken: 3)],
        now: now,
        days: 1,
      );
      expect(summary.due, 1);
      expect(summary.taken, 3);
      expect(summary.unrecorded, 0);
    });

    test('one taken and one skipped in the same entry are both counted', () {
      final entries = [
        typed(DateTime(2026, 12, 19, 9, 0), 'Metformin', taken: 1, missed: 1),
      ];
      final summary = buildAdherence(
        medicines: const [metformin],
        entries: entries,
        now: now,
        days: 1,
      );
      expect(summary.due, 2);
      expect(summary.taken, 1);
      expect(summary.missed, 1);
      expect(summary.unrecorded, 0);
      expect(
        unrecordedDoses(
          medicines: const [metformin],
          entries: entries,
          now: now,
          days: 1,
        ),
        isEmpty,
      );
    });


    test('a count entry that fits no dose counts, and the dose stays named', () {
      // Atorvastatin is due at 22:00; the person logged at 09:00. The count is
      // theirs and is counted, and the app does not claim the 22:00 dose was the
      // one taken - it says it cannot tell which. The named list can therefore
      // hold more doses than the no-record count, which is the app admitting
      // exactly that.
      const nightly = Medicine(name: 'Atorvastatin', rule: '', times: ['22:00']);
      final entries = [
        for (final day in [19, 18])
          typed(DateTime(2026, 12, day, 9, 0), 'Atorvastatin', taken: 1),
      ];
      final summary = buildAdherence(
        medicines: const [nightly],
        entries: entries,
        now: now,
        days: 7,
      );
      expect(summary.due, 7);
      expect(summary.taken, 2);
      expect(summary.unrecorded, 5);
      // The two doses are counted and neither is put on a time, which is what
      // the screen says in words under the medicine.
      final row = summary.perMedicine.single;
      expect(row.unplaced, 2);
      final missing = unrecordedDoses(
        medicines: const [nightly],
        entries: entries,
        now: now,
        days: 7,
      );
      // Six past doses are named; tonight's 22:00 is not due yet at 21:00.
      expect(missing.length, 6);
      expect(missing, contains('2026-12-18T00:00:00.000|22:00|Atorvastatin'));
      expect(missing, isNot(contains('2026-12-19T00:00:00.000|22:00|Atorvastatin')));
    });

    test('the rail marks both doses too, so the two screens agree', () {
      final rail = buildRail(
        medicines: const [metformin],
        entries: [typed(DateTime(2026, 12, 19, 9, 0), 'Metformin', taken: 2)],
        now: now,
      );
      expect(rail.length, 2);
      expect(rail.every((row) => row.status == DoseStatus.taken), isTrue);
    });
  });

  group('the backfill writes down the dose an entry already answers', () {
    Future<AppState> load(Map<String, Object> prefs) async {
      SharedPreferences.setMockInitialValues(prefs);
      final state = AppState();
      await state.load();
      return state;
    }

    Map<String, Object> prefsWith(List<LogEntry> entries) => {
          'entries': jsonEncode(entries.map((entry) => entry.toJson()).toList()),
          'medicines': jsonEncode(const [
            {'name': 'Metformin', 'rule': '', 'times': ['08:00', '20:00']},
          ]),
        };

    final now = DateTime(2026, 12, 19, 21, 0);
    final stored = [
      typed(DateTime(2026, 12, 19, 8, 10), 'Metformin', taken: 1, note: 'After breakfast.'),
      typed(DateTime(2026, 12, 18, 8, 0), 'Metformin', missed: 1, side: 4, mood: 'hard'),
    ];

    test('every entry that answers a dose gets that dose, and is saved', () async {
      final state = await load(prefsWith(stored));
      const medicines = [metformin];
      final before = buildAdherence(
          medicines: medicines, entries: state.entries, now: now, days: 7);

      final changed = await backfillDoseKeys(state: state, medicines: medicines);
      expect(changed, 2);
      expect(state.entries[0].values['dose'], doseKey('Metformin', '08:00'));
      expect(state.entries[1].values['dose'], doseKey('Metformin', '08:00'));
      // Nothing else about the entry is touched.
      expect(state.entries[1].values['side'], 4);
      expect(state.entries[1].values['mood'], 'hard');
      expect(state.entries[0].note, 'After breakfast.');

      final after = buildAdherence(
          medicines: medicines, entries: state.entries, now: now, days: 7);
      expect(after.taken, before.taken);
      expect(after.missed, before.missed);
      expect(after.unrecorded, before.unrecorded);

      // It survives a relaunch, and a second run changes nothing.
      final reloaded = await load(prefsWith(stored)..addAll({
            'entries': jsonEncode(
                state.entries.map((entry) => entry.toJson()).toList()),
          }));
      expect(reloaded.entries.first.values['dose'], doseKey('Metformin', '08:00'));
      expect(await backfillDoseKeys(state: reloaded, medicines: medicines), 0);
    });

    test('an entry no dose fits is left without a key, not given a guess', () async {
      final state = await load(prefsWith([
        typed(DateTime(2026, 12, 18, 13, 0), 'Metformin', taken: 1),
        typed(DateTime(2026, 12, 17, 9, 0), 'Ibuprofen', taken: 1),
      ]));
      final changed =
          await backfillDoseKeys(state: state, medicines: const [metformin]);
      expect(changed, 0);
      expect(state.entries[0].values.containsKey('dose'), isFalse);
      expect(state.entries[1].values.containsKey('dose'), isFalse);
    });

    test('an entry that already carries a key keeps it', () async {
      final keyed = LogEntry(date: DateTime(2026, 12, 19, 19, 55), values: {
        'medicine': 'Metformin',
        'dose': doseKey('Metformin', '20:00'),
        'taken': 1,
        'missed': 0,
      });
      final state = await load(prefsWith([keyed]));
      expect(await backfillDoseKeys(state: state, medicines: const [metformin]), 0);
      expect(state.entries.single.values['dose'], doseKey('Metformin', '20:00'));
    });
  });
}
