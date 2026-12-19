import '../../core/state/app_state.dart';
import 'medicine_store.dart';

/// What a dose on the rail is, once the clock is compared with what was logged.
enum DoseStatus {
  /// Logged as taken.
  taken,

  /// Logged as missed, or its time has gone by with nothing logged.
  missed,

  /// Its time has just gone by and there is still a few minutes to take it.
  due,

  /// Still ahead today.
  upcoming,
}

/// One row of the day's rail: a clock time, the medicine due at it, and what
/// the app can say about it right now.
class RailDose {
  const RailDose({
    required this.hour,
    required this.minute,
    required this.medicine,
    required this.status,
    required this.rule,
    required this.planned,
    this.entry,
  });

  final int hour;
  final int minute;
  final String medicine;
  final DoseStatus status;
  final String rule;

  /// True when this row comes from a medicine's reminder times rather than
  /// from an entry that was logged on its own.
  final bool planned;

  /// The entry that answers this dose, when one does. The rail offers to undo
  /// it, and undo has to remove this exact entry rather than the newest one.
  final LogEntry? entry;

  String get clock => formatClock(hour, minute);

  /// The identity of this dose: its time and its medicine. A dose logged from
  /// the rail carries this string, so the row is answered by the entry that was
  /// written for it and not by a guess about which entry came nearest.
  String get key => doseKey(medicine, clock);

  bool get logged => entry != null;
}

/// The identity of one dose of one medicine on one day.
String doseKey(String medicine, String clock) =>
    '${clock.trim()}|${medicine.trim().toLowerCase()}';

/// How late a dose can be logged and still count as that dose. Without it the
/// rail would call a dose missed at the same minute the notification fired.
const Duration doseGrace = Duration(minutes: 30);

/// Builds the day's rail from the reminder times and today's entries.
///
/// An entry that names its dose answers that dose exactly. An entry written
/// before doses carried a key, or typed by hand, still answers the nearest
/// planned dose of the same medicine inside [matchWindow], so an older log is
/// not thrown away. An entry that matches nothing is still shown, so the rail
/// never hides a dose the person actually logged.
List<RailDose> buildRail({
  required List<Medicine> medicines,
  required List<LogEntry> entries,
  required DateTime now,
  Duration matchWindow = const Duration(minutes: 90),
}) {
  final today = DateTime(now.year, now.month, now.day);
  final todays = entries
      .where((entry) =>
          entry.date.year == today.year &&
          entry.date.month == today.month &&
          entry.date.day == today.day)
      .toList()
    ..sort((a, b) => a.date.compareTo(b.date));

  final rows = <RailDose>[];
  final consumed = <LogEntry>{};

  for (final medicine in medicines) {
    final plannedTimes = <(int, int)>[];
    for (final raw in medicine.times) {
      final parsed = parseClock(raw);
      if (parsed != null) plannedTimes.add(parsed);
    }
    plannedTimes.sort((a, b) => (a.$1 * 60 + a.$2).compareTo(b.$1 * 60 + b.$2));
    if (plannedTimes.isEmpty) continue;

    final mine = todays
        .where((entry) =>
            _nameOf(entry).toLowerCase() == medicine.name.toLowerCase())
        .toList();

    for (final time in plannedTimes) {
      final due = DateTime(today.year, today.month, today.day, time.$1, time.$2);
      final clock = formatClock(time.$1, time.$2);
      final wanted = doseKey(medicine.name, clock);
      LogEntry? match;
      for (final entry in mine) {
        if (consumed.contains(entry)) continue;
        if ((entry.values['dose'] as String?) == wanted) {
          match = entry;
          break;
        }
      }
      if (match == null) {
        var best = matchWindow;
        for (final entry in mine) {
          if (consumed.contains(entry)) continue;
          if ((entry.values['dose'] as String?) != null) continue;
          final gap = entry.date.difference(due).abs();
          if (gap <= best) {
            best = gap;
            match = entry;
          }
        }
      }
      if (match != null) consumed.add(match);
      rows.add(RailDose(
        hour: time.$1,
        minute: time.$2,
        medicine: medicine.name,
        status: _statusOf(match, due, now),
        rule: medicine.rule,
        planned: true,
        entry: match,
      ));
    }
  }

  for (final entry in todays) {
    if (consumed.contains(entry)) continue;
    rows.add(RailDose(
      hour: entry.date.hour,
      minute: entry.date.minute,
      medicine: _nameOf(entry),
      status: _statusOf(entry, entry.date, now),
      rule: _ruleFor(medicines, _nameOf(entry)),
      planned: false,
      entry: entry,
    ));
  }

  rows.sort((a, b) {
    final byClock = (a.hour * 60 + a.minute).compareTo(b.hour * 60 + b.minute);
    if (byClock != 0) return byClock;
    return a.medicine.toLowerCase().compareTo(b.medicine.toLowerCase());
  });
  return rows;
}

DoseStatus _statusOf(LogEntry? entry, DateTime due, DateTime now) {
  if (entry != null) {
    final missed = (entry.values['missed'] as num?)?.toInt() ?? 0;
    final taken = (entry.values['taken'] as num?)?.toInt() ?? 0;
    if (taken > 0) return DoseStatus.taken;
    if (missed > 0) return DoseStatus.missed;
    return DoseStatus.upcoming;
  }
  final late = now.difference(due);
  if (late.isNegative) return DoseStatus.upcoming;
  if (late >= doseGrace) return DoseStatus.missed;
  return DoseStatus.due;
}

String _nameOf(LogEntry entry) => (entry.values['medicine'] as String?) ?? '';

String _ruleFor(List<Medicine> medicines, String name) {
  final wanted = name.trim().toLowerCase();
  for (final medicine in medicines) {
    if (medicine.name.toLowerCase() == wanted) return medicine.rule;
  }
  return '';
}
