import '../../core/state/app_state.dart';
import '../medicines/dose_plan.dart';
import '../medicines/medicine_store.dart';

/// How the doses actually went, over a window of days.
///
/// This is the arithmetic behind both the report and the programme tab: for
/// every medicine, how many doses the schedule asked for, how many were logged
/// as taken, how many as skipped, and how many have no record at all. A dose
/// with no record is counted as nothing, not as a miss and not as a success -
/// the app cannot know, and saying either would be inventing data.
class AdherenceSummary {
  const AdherenceSummary({
    required this.days,
    required this.due,
    required this.taken,
    required this.missed,
    required this.unrecorded,
    required this.perMedicine,
    required this.perDay,
  });

  final int days;
  final int due;
  final int taken;
  final int missed;

  /// Doses the schedule asked for that carry no entry: not a miss, not a
  /// success, just no record.
  final int unrecorded;

  final List<MedicineAdherence> perMedicine;
  final List<DayAdherence> perDay;

  bool get isEmpty => due == 0;

  /// Taken as a share of the doses that were logged, 0 to 1. Null when nothing
  /// was logged, so the screen can say "nothing logged" instead of "0%".
  double? get takenShare {
    final logged = taken + missed;
    if (logged == 0) return null;
    return taken / logged;
  }

  int get logged => taken + missed;
}

class MedicineAdherence {
  const MedicineAdherence({
    required this.name,
    required this.due,
    required this.taken,
    required this.missed,
    this.unplaced = 0,
  });

  final String name;
  final int due;
  final int taken;
  final int missed;

  /// Doses an entry claimed that no scheduled dose was left to take. They are
  /// counted in [taken] and [missed]; this is how many of those the app could
  /// not put on a time, so the screen can say so instead of leaving its own
  /// numbers looking short.
  final int unplaced;

  /// Doses due with nothing against them. A medicine whose times were removed
  /// or edited can carry entries with no due dose left, so this never reads
  /// below zero.
  int get unrecorded {
    final count = due - taken - missed;
    return count < 0 ? 0 : count;
  }
}

class DayAdherence {
  const DayAdherence({
    required this.day,
    required this.due,
    required this.taken,
    required this.missed,
  });

  final DateTime day;
  final int due;
  final int taken;
  final int missed;
}

/// Builds the summary over the last [days] days, today included.
///
/// Every planned dose is counted once, and the entry that answers it is the one
/// [matchDayDoses] gives it - the same rule the rail uses. An entry with no dose
/// key is therefore counted, not skipped: a history written before doses carried
/// a key, and every entry typed into the log form, answers the dose nearest it.
/// Entries the schedule has no dose for are still counted under their own
/// medicine, so a dose a person recorded cannot disappear from their report.
AdherenceSummary buildAdherence({
  required List<Medicine> medicines,
  required List<LogEntry> entries,
  required DateTime now,
  int days = 7,
}) {
  final today = DateTime(now.year, now.month, now.day);
  final start = today.subtract(Duration(days: days - 1));
  final byDay = _entriesByDay(entries);

  // Doses the schedule asked for, and the entries that answer them.
  final dueByMedicine = <String, int>{};
  final dueByDay = <String, int>{};
  final takenByMedicine = <String, int>{};
  final missedByMedicine = <String, int>{};
  final takenByDay = <String, int>{};
  final missedByDay = <String, int>{};
  final unplacedByMedicine = <String, int>{};
  final seen = <LogEntry>{};

  for (final medicine in medicines) {
    if (medicine.archived) continue;
    for (var i = 0; i < days; i++) {
      final day = start.add(Duration(days: i));
      final times = medicine.timesForDay(day).length;
      if (times == 0) continue;
      final key = day.toIso8601String();
      dueByMedicine[medicine.name] = (dueByMedicine[medicine.name] ?? 0) + times;
      dueByDay[key] = (dueByDay[key] ?? 0) + times;
      final match = matchDayDoses(
        medicine: medicine,
        entries: byDay[key] ?? const [],
        day: day,
      );
      seen.addAll(match.seen);
      unplacedByMedicine[medicine.name] =
          (unplacedByMedicine[medicine.name] ?? 0) + match.loose.length;
      for (final answer in [...match.answered.values, ...match.loose]) {
        if (answer.taken) {
          takenByMedicine[medicine.name] = (takenByMedicine[medicine.name] ?? 0) + 1;
          takenByDay[key] = (takenByDay[key] ?? 0) + 1;
        } else if (answer.missed) {
          missedByMedicine[medicine.name] = (missedByMedicine[medicine.name] ?? 0) + 1;
          missedByDay[key] = (missedByDay[key] ?? 0) + 1;
        }
      }
    }
  }

  // Entries no medicine-day above accounted for: a medicine with no times set,
  // or a name no medicine carries any more. Each dose such an entry claims is
  // still a dose the person recorded, so it is counted under the name it gives.
  for (final entry in entries) {
    if (seen.contains(entry)) continue;
    final day = DateTime(entry.date.year, entry.date.month, entry.date.day);
    if (day.isBefore(start) || day.isAfter(today)) continue;
    final key = day.toIso8601String();
    final name = (entry.values['medicine'] as String?) ?? '';
    for (var unit = _taken(entry); unit > 0; unit--) {
      takenByMedicine[name] = (takenByMedicine[name] ?? 0) + 1;
      takenByDay[key] = (takenByDay[key] ?? 0) + 1;
    }
    for (var unit = _missed(entry); unit > 0; unit--) {
      missedByMedicine[name] = (missedByMedicine[name] ?? 0) + 1;
      missedByDay[key] = (missedByDay[key] ?? 0) + 1;
    }
  }

  final names = <String>{...dueByMedicine.keys, ...takenByMedicine.keys, ...missedByMedicine.keys}.toList()
    ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

  final perMedicine = [
    for (final name in names)
      MedicineAdherence(
        name: name,
        due: dueByMedicine[name] ?? 0,
        taken: takenByMedicine[name] ?? 0,
        missed: missedByMedicine[name] ?? 0,
        unplaced: unplacedByMedicine[name] ?? 0,
      ),
  ];

  final perDay = <DayAdherence>[];
  for (var i = 0; i < days; i++) {
    final day = start.add(Duration(days: i));
    final key = day.toIso8601String();
    perDay.add(DayAdherence(
      day: day,
      due: dueByDay[key] ?? 0,
      taken: takenByDay[key] ?? 0,
      missed: missedByDay[key] ?? 0,
    ));
  }

  final taken = takenByMedicine.values.fold<int>(0, (a, b) => a + b);
  final missed = missedByMedicine.values.fold<int>(0, (a, b) => a + b);
  final due = dueByMedicine.values.fold<int>(0, (a, b) => a + b);

  return AdherenceSummary(
    days: days,
    due: due,
    taken: taken,
    missed: missed,
    unrecorded: due - taken - missed < 0 ? 0 : due - taken - missed,
    perMedicine: perMedicine,
    perDay: perDay,
  );
}

/// Which medicine was skipped most in the window, or null when nothing was.
MedicineAdherence? mostSkipped(AdherenceSummary summary) {
  MedicineAdherence? worst;
  for (final item in summary.perMedicine) {
    if (item.missed == 0) continue;
    if (worst == null || item.missed > worst.missed) worst = item;
  }
  return worst;
}

/// The doses that carry no record, named so the person can go and fix them.
/// Only days that are already past count: today's later doses are not missing.
///
/// A dose an entry answers is answered whether that entry carries a dose key or
/// not, so a history written before doses carried one is not offered back to the
/// person as work to redo.
List<String> unrecordedDoses({
  required List<Medicine> medicines,
  required List<LogEntry> entries,
  required DateTime now,
  int days = 7,
}) {
  final today = DateTime(now.year, now.month, now.day);
  final start = today.subtract(Duration(days: days - 1));
  final byDay = _entriesByDay(entries);
  final out = <String>[];
  for (var i = 0; i < days; i++) {
    final day = start.add(Duration(days: i));
    final key = day.toIso8601String();
    final isToday = day == today;
    for (final medicine in medicines) {
      if (medicine.times.isEmpty) continue;
      final match = matchDayDoses(
        medicine: medicine,
        entries: byDay[key] ?? const [],
        day: day,
      );
      for (final raw in medicine.times) {
        final parsed = parseClock(raw);
        if (parsed == null) continue;
        final clock = formatClock(parsed.$1, parsed.$2);
        if (isToday) {
          final dueAt = DateTime(day.year, day.month, day.day, parsed.$1, parsed.$2);
          if (now.isBefore(dueAt.add(doseGrace))) continue;
        }
        if (match.answered.containsKey(doseKey(medicine.name, clock))) continue;
        out.add('$key|$clock|${medicine.name}');
      }
    }
  }
  return out;
}

/// How many doses an entry claims, as the log form's count fields record them.
int _taken(LogEntry entry) {
  final value = (entry.values['taken'] as num?)?.toInt() ?? 0;
  return value < 0 ? 0 : value;
}

int _missed(LogEntry entry) {
  final value = (entry.values['missed'] as num?)?.toInt() ?? 0;
  return value < 0 ? 0 : value;
}

/// The window's entries by day, so each medicine-day is matched against its own
/// day rather than the whole log.
Map<String, List<LogEntry>> _entriesByDay(Iterable<LogEntry> entries) {
  final out = <String, List<LogEntry>>{};
  for (final entry in entries) {
    final day = DateTime(entry.date.year, entry.date.month, entry.date.day);
    out.putIfAbsent(day.toIso8601String(), () => <LogEntry>[]).add(entry);
  }
  return out;
}
