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

/// How far an entry with no dose key can sit from a planned dose and still be
/// taken to answer it. Ninety minutes covers a dose taken late after a meal; a
/// wider window starts borrowing a dose the entry may not belong to.
const Duration defaultMatchWindow = Duration(minutes: 90);

/// The entries that answer the planned doses of one medicine on one day.
class DayDoseMatch {
  const DayDoseMatch({required this.answered, required this.used});

  /// The entry that answers each dose, keyed by [doseKey].
  final Map<String, LogEntry> answered;

  /// The entries that answered a dose. Anything else on the day is left over.
  final Set<LogEntry> used;
}

/// Matches one medicine's planned doses on one day to the entries that answer
/// them.
///
/// An entry that carries the dose key answers that dose exactly. An entry with
/// no key - written before doses carried one, or typed into the log form, which
/// has never written a key - answers the nearest planned dose of the same
/// medicine inside [matchWindow]. That is the only thing the app can honestly
/// infer about it, and it is what the rail, the week tab and the report all
/// have to agree on: one rule, in one place, so a dose cannot be taken on the
/// rail and invisible in the report.
///
/// One entry answers one dose, and an entry that answers no dose inside the
/// window is left over rather than forced onto a dose it may not belong to.
DayDoseMatch matchDayDoses({
  required Medicine medicine,
  required Iterable<LogEntry> entries,
  required DateTime day,
  Duration matchWindow = defaultMatchWindow,
}) {
  final answered = <String, LogEntry>{};
  final used = <LogEntry>{};
  final planned = <(int, int)>[];
  for (final raw in medicine.times) {
    final parsed = parseClock(raw);
    if (parsed != null) planned.add(parsed);
  }
  planned.sort((a, b) => (a.$1 * 60 + a.$2).compareTo(b.$1 * 60 + b.$2));
  if (planned.isEmpty) return DayDoseMatch(answered: answered, used: used);

  final wanted = medicine.name.trim().toLowerCase();
  final mine = entries
      .where((entry) =>
          _sameDay(entry.date, day) &&
          _nameOf(entry).trim().toLowerCase() == wanted)
      .toList()
    ..sort((a, b) => a.date.compareTo(b.date));

  for (final time in planned) {
    final clock = formatClock(time.$1, time.$2);
    final key = doseKey(medicine.name, clock);
    LogEntry? match;
    for (final entry in mine) {
      if (used.contains(entry)) continue;
      if ((entry.values['dose'] as String?) == key) {
        match = entry;
        break;
      }
    }
    if (match == null) {
      final due = DateTime(day.year, day.month, day.day, time.$1, time.$2);
      var best = matchWindow;
      for (final entry in mine) {
        if (used.contains(entry)) continue;
        if ((entry.values['dose'] as String?) != null) continue;
        final gap = entry.date.difference(due).abs();
        if (gap <= best) {
          best = gap;
          match = entry;
        }
      }
    }
    if (match != null) {
      used.add(match);
      answered[key] = match;
    }
  }
  return DayDoseMatch(answered: answered, used: used);
}

/// Builds the day's rail from the reminder times and today's entries.
///
/// A dose is answered by the entry [matchDayDoses] gives it, so the rail and the
/// week tab can never disagree about which dose an entry is. An entry that
/// matches no planned dose is still shown, so the rail never hides a dose the
/// person actually logged.
List<RailDose> buildRail({
  required List<Medicine> medicines,
  required List<LogEntry> entries,
  required DateTime now,
  Duration matchWindow = defaultMatchWindow,
}) {
  final today = DateTime(now.year, now.month, now.day);
  final todays = entries.where((entry) => _sameDay(entry.date, today)).toList()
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

    final match = matchDayDoses(
      medicine: medicine,
      entries: todays,
      day: today,
      matchWindow: matchWindow,
    );
    consumed.addAll(match.used);

    for (final time in plannedTimes) {
      final due = DateTime(today.year, today.month, today.day, time.$1, time.$2);
      final clock = formatClock(time.$1, time.$2);
      final entry = match.answered[doseKey(medicine.name, clock)];
      rows.add(RailDose(
        hour: time.$1,
        minute: time.$2,
        medicine: medicine.name,
        status: _statusOf(entry, due, now),
        rule: medicine.rule,
        planned: true,
        entry: entry,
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

/// Gives every entry that has no dose key the dose it already answers, so the
/// log stops being ambiguous: the guess is made once and written down, and a
/// dose the person logged cannot drift away from its entry when the screen is
/// rebuilt.
///
/// Only a dose inside [matchWindow] is written. An entry that fits no planned
/// dose keeps its empty key rather than borrowing a dose it may not belong to -
/// nothing is invented, and such an entry is still counted by the week and the
/// report under its own medicine.
({List<LogEntry> entries, int changed}) withDoseKeys({
  required List<Medicine> medicines,
  required List<LogEntry> entries,
  Duration matchWindow = defaultMatchWindow,
}) {
  final byDay = <String, List<LogEntry>>{};
  for (final entry in entries) {
    byDay.putIfAbsent(_dayKey(entry.date), () => <LogEntry>[]).add(entry);
  }
  final keys = <LogEntry, String>{};
  for (final medicine in medicines) {
    if (medicine.times.isEmpty) continue;
    for (final dayEntries in byDay.values) {
      final day = DateTime(
        dayEntries.first.date.year,
        dayEntries.first.date.month,
        dayEntries.first.date.day,
      );
      final match = matchDayDoses(
        medicine: medicine,
        entries: dayEntries,
        day: day,
        matchWindow: matchWindow,
      );
      match.answered.forEach((key, entry) {
        if ((entry.values['dose'] as String?) == null) keys[entry] = key;
      });
    }
  }
  if (keys.isEmpty) return (entries: entries, changed: 0);
  var changed = 0;
  final out = <LogEntry>[];
  for (final entry in entries) {
    final key = keys[entry];
    if (key == null) {
      out.add(entry);
      continue;
    }
    out.add(entry.copyWithDose(key));
    changed++;
  }
  return (entries: out, changed: changed);
}

/// The dose-key backfill as the app runs it on launch: writes down the dose each
/// stored entry already answers, saves once, and reports how many entries
/// changed. A second launch finds nothing to do.
Future<int> backfillDoseKeys({
  required AppState state,
  required List<Medicine> medicines,
}) async {
  if (state.entries.isEmpty || medicines.isEmpty) return 0;
  final result = withDoseKeys(medicines: medicines, entries: state.entries);
  if (result.changed == 0) return 0;
  await state.replaceEntries(result.entries);
  return result.changed;
}

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

String _dayKey(DateTime date) =>
    DateTime(date.year, date.month, date.day).toIso8601String();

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
