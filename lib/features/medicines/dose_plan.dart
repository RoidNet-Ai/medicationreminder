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
    this.medicineId = '',
    this.profileId = 'me',
    this.colorIndex = 0,
    this.form = 'tablet',
    this.doseText = '', 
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
  final String medicineId;
  final String profileId;
  final int colorIndex;
  final String form;
  final String doseText;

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

/// One dose's answer: the entry it came from, and whether that dose was taken or
/// skipped.
class DoseAnswer {
  const DoseAnswer({
    required this.entry,
    required this.taken,
    required this.missed,
  });

  final LogEntry entry;
  final bool taken;
  final bool missed;
}

/// The entries that answer the planned doses of one medicine on one day.
class DayDoseMatch {
  const DayDoseMatch({
    required this.answered,
    required this.loose,
    required this.seen,
  });

  /// The answer to each planned dose, keyed by [doseKey].
  final Map<String, DoseAnswer> answered;

  /// Doses an entry claims that no planned dose was left to take. A person who
  /// logs three doses on a two-dose day took three; the third is counted, it
  /// just has no place on the schedule to sit.
  final List<DoseAnswer> loose;

  /// Every entry this medicine-day considered, so a caller can tell an entry it
  /// has already accounted for from one it has not.
  final Set<LogEntry> seen;
}

/// How many doses one entry speaks for, how many are still unspent, and how many
/// have already answered a dose.
class _Claim {
  _Claim(this.takenLeft, this.missedLeft);

  int takenLeft;
  int missedLeft;
  int placed = 0;

  int get left => takenLeft + missedLeft;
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
/// One entry can speak for more than one dose, because the log form asked for a
/// count - "doses taken today" - not for a dose. That count is the person's own
/// statement about the day, so an entry claiming two doses answers two of that
/// medicine's doses, nearest the entry's own time first. What the app places is
/// the number the person gave; it never claims to know the clock time of a dose
/// beyond the one nearest the entry.
///
/// An entry that claims nothing answers no dose, and its doses fall to the time
/// of day as before.
DayDoseMatch matchDayDoses({
  required Medicine medicine,
  required Iterable<LogEntry> entries,
  required DateTime day,
  Duration matchWindow = defaultMatchWindow,
}) {
  final answered = <String, DoseAnswer>{};
  final loose = <DoseAnswer>[];
  final wanted = medicine.name.trim().toLowerCase();
  final mine = entries
      .where((entry) =>
          _sameDay(entry.date, day) &&
          _nameOf(entry).trim().toLowerCase() == wanted)
      .toList()
    ..sort((a, b) => a.date.compareTo(b.date));
  final seen = mine.toSet();
  final claim = <LogEntry, _Claim>{
    for (final entry in mine)
      entry: _Claim(_count(entry, 'taken'), _count(entry, 'missed')),
  };

  final planned = <(int, int)>[];
  for (final raw in medicine.timesForDay(day)) {
    final parsed = parseClock(raw);
    if (parsed != null) planned.add(parsed);
  }
  planned.sort((a, b) => (a.$1 * 60 + a.$2).compareTo(b.$1 * 60 + b.$2));

  if (planned.isEmpty) {
    for (final entry in mine) {
      _drain(claim[entry]!, entry, loose);
    }
    return DayDoseMatch(answered: answered, loose: loose, seen: seen);
  }

  DateTime dueAt((int, int) time) =>
      DateTime(day.year, day.month, day.day, time.$1, time.$2);

  DoseAnswer take(LogEntry entry) {
    final units = claim[entry]!;
    units.placed++;
    if (units.takenLeft > 0) {
      units.takenLeft--;
      return DoseAnswer(entry: entry, taken: true, missed: false);
    }
    units.missedLeft--;
    return DoseAnswer(entry: entry, taken: false, missed: true);
  }

  // A key answers its own dose, before any entry without one is considered.
  for (final time in planned) {
    final clock = formatClock(time.$1, time.$2);
    final key = doseKey(medicine.name, clock);
    for (final entry in mine) {
      if (claim[entry]!.left == 0) continue;
      if ((entry.values['dose'] as String?) == key) {
        answered[key] = take(entry);
        break;
      }
    }
  }

  // Then an entry without a key, if it sits close enough to the dose to be
  // evidence for it.
  for (final time in planned) {
    final clock = formatClock(time.$1, time.$2);
    final key = doseKey(medicine.name, clock);
    if (answered.containsKey(key)) continue;
    final due = dueAt(time);
    var best = matchWindow;
    LogEntry? pick;
    for (final entry in mine) {
      if (claim[entry]!.left == 0) continue;
      if ((entry.values['dose'] as String?) != null) continue;
      final gap = entry.date.difference(due).abs();
      if (gap <= best) {
        best = gap;
        pick = entry;
      }
    }
    if (pick != null) answered[key] = take(pick);
  }

  // Finally an entry that claims more doses than the window could place answers
  // the ones left, nearest its own time first: the count is the person's, the
  // clock time is not. An entry that has placed nothing yet is not used here - a
  // claim of one dose is evidence for a dose near its time, not for one eleven
  // hours away - so its doses stay with the clock.
  for (final time in planned) {
    final clock = formatClock(time.$1, time.$2);
    final key = doseKey(medicine.name, clock);
    if (answered.containsKey(key)) continue;
    final due = dueAt(time);
    Duration? best;
    LogEntry? pick;
    for (final entry in mine) {
      if (claim[entry]!.left == 0) continue;
      if (claim[entry]!.placed == 0) continue;
      final gap = entry.date.difference(due).abs();
      if (best == null || gap < best) {
        best = gap;
        pick = entry;
      }
    }
    if (pick != null) answered[key] = take(pick);
  }

  for (final entry in mine) {
    _drain(claim[entry]!, entry, loose);
  }
  return DayDoseMatch(answered: answered, loose: loose, seen: seen);
}

void _drain(_Claim units, LogEntry entry, List<DoseAnswer> into) {
  while (units.left > 0) {
    final taken = units.takenLeft > 0;
    if (taken) {
      units.takenLeft--;
    } else {
      units.missedLeft--;
    }
    into.add(DoseAnswer(entry: entry, taken: taken, missed: !taken));
  }
}

int _count(LogEntry entry, String key) {
  final value = (entry.values[key] as num?)?.toInt() ?? 0;
  return value < 0 ? 0 : value;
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
    if (medicine.archived) continue;
    final plannedTimes = <(int, int)>[];
    for (final raw in medicine.timesForDay(today)) {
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
    consumed.addAll(match.answered.values.map((answer) => answer.entry));

    for (final time in plannedTimes) {
      final due = DateTime(today.year, today.month, today.day, time.$1, time.$2);
      final clock = formatClock(time.$1, time.$2);
      final answer = match.answered[doseKey(medicine.name, clock)];
      rows.add(RailDose(
        hour: time.$1,
        minute: time.$2,
        medicine: medicine.name,
        status: answer == null
            ? _statusOf(null, due, now)
            : (answer.taken ? DoseStatus.taken : DoseStatus.missed),
        rule: medicine.rule,
        planned: true,
        entry: answer?.entry,
        medicineId: medicine.stableId,
        profileId: medicine.profileId,
        colorIndex: medicine.colorIndex,
        form: medicine.form,
        doseText: medicine.doseText,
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
    if (medicine.archived || medicine.times.isEmpty) continue;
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
      match.answered.forEach((key, answer) {
        if ((answer.entry.values['dose'] as String?) == null) {
          keys[answer.entry] = key;
        }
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
