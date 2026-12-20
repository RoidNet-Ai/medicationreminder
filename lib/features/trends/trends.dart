import '../../core/state/app_state.dart';

/// One day of the log, as the trend screen reads it: the count the app is
/// about, the other numbers logged that day, and the note the person wrote.
///
/// There is no combined score here on purpose. Flushes are counted, sleep and
/// mood are rated, and adding those into one number would need a weight this
/// app has no source for. The trend shows each on its own terms.
class DayTrend {
  const DayTrend({
    required this.day,
    required this.count,
    required this.sides,
    required this.tags,
  });

  final DateTime day;

  /// The day's mean of the counted symptom, or null when it was not logged.
  final double? count;

  /// The other numbers logged that day, by field key.
  final Map<String, double> sides;

  /// What the person wrote in the note field that day, without duplicates.
  final List<String> tags;
}

/// The last [days] days, newest first, one row per day that has an entry.
List<DayTrend> lastTrends(
  List<LogEntry> entries, {
  required DateTime now,
  required String countKey,
  required String tagKey,
  required List<String> sideKeys,
  int days = 14,
}) {
  final today = DateTime(now.year, now.month, now.day);
  final start = today.subtract(Duration(days: days - 1));
  final byDay = <String, List<LogEntry>>{};
  for (final entry in entries) {
    final day = DateTime(entry.date.year, entry.date.month, entry.date.day);
    if (day.isBefore(start) || day.isAfter(today)) continue;
    byDay.putIfAbsent(day.toIso8601String(), () => []).add(entry);
  }

  final out = <DayTrend>[];
  byDay.forEach((key, list) {
    final day = DateTime.parse(key);
    final counts = <double>[];
    final sides = <String, List<double>>{};
    final tags = <String>[];
    for (final entry in list) {
      final count = (entry.values[countKey] as num?)?.toDouble();
      if (count != null) counts.add(count);
      for (final side in sideKeys) {
        final value = (entry.values[side] as num?)?.toDouble();
        if (value != null) sides.putIfAbsent(side, () => []).add(value);
      }
      // Both free-text boxes are read. The trigger field and the notes box
      // look equally like a place to write what set a day off, and a person
      // who used the notes box got an empty ranking and concluded the app did
      // not work. One line can name more than one trigger, so they split.
      for (final source in [entry.values[tagKey], entry.note]) {
        final raw = (source as String?) ?? '';
        for (final part in raw.split(RegExp(r'[,;،؛]'))) {
          final tag = part.trim();
          if (tag.isNotEmpty && !tags.contains(tag)) tags.add(tag);
        }
      }
    }
    out.add(DayTrend(
      day: day,
      count: counts.isEmpty ? null : counts.reduce((a, b) => a + b) / counts.length,
      sides: sides.map((key, values) => MapEntry(key, _mean(values))),
      tags: tags,
    ));
  });
  out.sort((a, b) => b.day.compareTo(a.day));
  return out;
}

/// One note, the days it was written, and the mean counted symptom on those
/// days against the mean on the days it was not.
class TagStat {
  const TagStat({
    required this.tag,
    required this.days,
    required this.meanWith,
    required this.meanWithout,
  });

  final String tag;
  final int days;
  final double meanWith;
  final double meanWithout;

  double get difference => meanWith - meanWithout;
}

/// Notes ranked by how much worse the days they were written on were. Only
/// days that carry a count are used, so a day with a note and no number does
/// not silently score as zero.
List<TagStat> tagStats(List<DayTrend> days, {int minDays = 1}) {
  final scored = days.where((day) => day.count != null).toList();
  final tags = <String>[];
  for (final day in scored) {
    for (final tag in day.tags) {
      final known = tags.any((name) => name.toLowerCase() == tag.toLowerCase());
      if (!known) tags.add(tag);
    }
  }
  final out = <TagStat>[];
  for (final tag in tags) {
    final withTag = <double>[];
    final without = <double>[];
    for (final day in scored) {
      final has = day.tags.any((name) => name.toLowerCase() == tag.toLowerCase());
      (has ? withTag : without).add(day.count!);
    }
    if (withTag.length < minDays) continue;
    out.add(TagStat(
      tag: tag,
      days: withTag.length,
      meanWith: _mean(withTag),
      meanWithout: _mean(without),
    ));
  }
  out.sort((a, b) {
    final byDifference = b.difference.compareTo(a.difference);
    if (byDifference != 0) return byDifference;
    return b.days.compareTo(a.days);
  });
  return out;
}

double _mean(List<double> values) {
  if (values.isEmpty) return 0;
  return values.reduce((a, b) => a + b) / values.length;
}

/// The window as a calendar: oldest first, one slot per day, and null for a
/// day with no entry. The chart draws this, so a bar's position is its date
/// and not its place in the list of days that happen to have a record.
List<DayTrend?> seriesFor(
  List<DayTrend> days, {
  required DateTime now,
  int window = 14,
}) {
  final today = DateTime(now.year, now.month, now.day);
  final byDay = <String, DayTrend>{
    for (final day in days) day.day.toIso8601String(): day,
  };
  return [
    for (var back = window - 1; back >= 0; back--)
      byDay[today.subtract(Duration(days: back)).toIso8601String()],
  ];
}
