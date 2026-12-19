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
  });

  final String name;
  final int due;
  final int taken;
  final int missed;

  int get unrecorded => due - taken - missed;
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
AdherenceSummary buildAdherence({
  required List<Medicine> medicines,
  required List<LogEntry> entries,
  required DateTime now,
  int days = 7,
}) {
  final today = DateTime(now.year, now.month, now.day);
  final start = today.subtract(Duration(days: days - 1));

  // Doses the schedule asked for, by medicine and by day.
  final dueByMedicine = <String, int>{};
  final dueByDay = <String, int>{};
  for (final medicine in medicines) {
    final times = medicine.times.length;
    if (times == 0) continue;
    for (var i = 0; i < days; i++) {
      final day = start.add(Duration(days: i));
      dueByMedicine[medicine.name] = (dueByMedicine[medicine.name] ?? 0) + times;
      dueByDay[day.toIso8601String()] = (dueByDay[day.toIso8601String()] ?? 0) + times;
    }
  }

  final takenByMedicine = <String, int>{};
  final missedByMedicine = <String, int>{};
  final takenByDay = <String, int>{};
  final missedByDay = <String, int>{};

  for (final entry in entries) {
    final dose = entry.values['dose'] as String?;
    if (dose == null) continue;
    final day = DateTime(entry.date.year, entry.date.month, entry.date.day);
    if (day.isBefore(start) || day.isAfter(today)) continue;
    final key = day.toIso8601String();
    final name = (entry.values['medicine'] as String?) ?? '';
    final taken = ((entry.values['taken'] as num?)?.toInt() ?? 0) > 0;
    final missed = ((entry.values['missed'] as num?)?.toInt() ?? 0) > 0;
    if (taken) {
      takenByMedicine[name] = (takenByMedicine[name] ?? 0) + 1;
      takenByDay[key] = (takenByDay[key] ?? 0) + 1;
    } else if (missed) {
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
List<String> unrecordedDoses({
  required List<Medicine> medicines,
  required List<LogEntry> entries,
  required DateTime now,
  int days = 7,
}) {
  final today = DateTime(now.year, now.month, now.day);
  final start = today.subtract(Duration(days: days - 1));
  final answered = <String>{};
  for (final entry in entries) {
    final dose = entry.values['dose'] as String?;
    if (dose == null) continue;
    final day = DateTime(entry.date.year, entry.date.month, entry.date.day);
    answered.add('${day.toIso8601String()}|$dose');
  }
  final out = <String>[];
  for (var i = 0; i < days; i++) {
    final day = start.add(Duration(days: i));
    final isToday = day == today;
    for (final medicine in medicines) {
      for (final raw in medicine.times) {
        final parsed = parseClock(raw);
        if (parsed == null) continue;
        final clock = formatClock(parsed.$1, parsed.$2);
        if (isToday) {
          final dueAt = DateTime(day.year, day.month, day.day, parsed.$1, parsed.$2);
          if (now.isBefore(dueAt.add(doseGrace))) continue;
        }
        final key = '${day.toIso8601String()}|${doseKey(medicine.name, clock)}';
        if (answered.contains(key)) continue;
        out.add('${day.toIso8601String()}|$clock|${medicine.name}');
      }
    }
  }
  return out;
}
