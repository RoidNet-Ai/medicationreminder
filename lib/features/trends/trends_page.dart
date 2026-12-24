import 'package:material_ui/material_ui.dart';

import '../../core/l10n/arabic_counts.dart';
import '../../core/l10n/digits.dart';
import '../../core/state/app_state.dart';
import '../../data/app_spec.dart';
import 'trends.dart';
import 'package:clock/clock.dart';

/// The trend screen: the last fortnight of the counted symptom, the other
/// numbers logged beside it, and the notes that were written on the worse
/// days. It reads the person's own record back to them; it does not explain
/// the cause of anything, and it says so at the top.
class TrendsPage extends StatelessWidget {
  const TrendsPage({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final lang = state.lang;
    final ar = lang == 'ar';
    final scheme = Theme.of(context).colorScheme;
    final now = clock.now();
    final entries = state.showExample ? _exampleEntries(now, ar) : state.entries;
    final days = lastTrends(
      entries,
      now: now,
      countKey: spec.trendCountKey,
      tagKey: spec.trendTagKey,
      sideKeys: spec.trendSideKeys,
    );
    final stats = tagStats(days);
    final counts = days.map((day) => day.count).whereType<double>().toList();
    final peak = counts.isEmpty ? 1.0 : counts.reduce((a, b) => a > b ? a : b);
    final series = seriesFor(days, now: now);
    final countLabel = _fieldLabel(spec.trendCountKey, lang);
    final sideLabels = {
      for (final key in spec.trendSideKeys) key: _fieldLabel(key, lang),
    };

    return Scaffold(
      appBar: AppBar(title: Text(ar ? spec.trendTitleAr : spec.trendTitleEn, maxLines: 2, overflow: TextOverflow.ellipsis)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          Text(
            ar
                ? 'هذا سجلك أنت، لا تشخيص ولا سبب. يعرض ما سجّلته على مدى أسبوعين، لتأخذه إلى طبيبك أو إلى الممرضة إن أردت.'
                : 'This is your own record, not a diagnosis and not a cause. It shows what you logged over a fortnight, so you can take it to your doctor or nurse if you want to.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ar ? 'آخر 14 يوماً' : 'The last 14 days',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    ar
                        ? 'كل عمود يوم، وطوله متوسط $countLabel فيه، والعمود الفارغ يوم بلا تسجيل'
                        : 'One column per day, as tall as the day\'s mean $countLabel. An empty column is a day with no entry.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 110,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        for (final day in series)
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 2),
                              child: _Bar(day: day, peak: peak),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          // A colour that means something and is not explained is worse than
          // no colour, so the key is part of the chart, not a tooltip.
          // A Wrap, not a Row: at 320 dp the three labels plus the sentence
          // did not fit on one line, and a legend that overflows is worse than
          // no legend. Wrapped, it reads as one block at any width.
          Wrap(
            spacing: 10,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _KeyDot(colour: scheme.primary, label: ar ? 'أخفّ' : 'lighter'),
              _KeyDot(colour: scheme.tertiary, label: ar ? 'أوسط' : 'middle'),
              _KeyDot(colour: scheme.error, label: ar ? 'أثقل' : 'heavier'),
              Text(
                ar
                    ? 'مقارنةً بأثقل يوم لك في هذه الأسبوعين'
                    : 'against your own heaviest day in this fortnight',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (stats.isNotEmpty) ...[
            Text(
              ar
                  ? 'ما كتبته في أيامك الأسوأ'
                  : 'What you noted on your worse days',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            for (final stat in stats.take(6))
              Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              stat.tag,
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            Text(
                              ar
                                  ? 'مذكور في ${arabicDayCount(stat.days)}'
                                  : 'noted on ${stat.days} ${stat.days == 1 ? 'day' : 'days'}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            ar
                                ? 'معها ${lat(_trim(stat.meanWith))}'
                                : 'with ${_trim(stat.meanWith)}',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            ar
                                ? 'في غيرها ${lat(_trim(stat.meanWithout))}'
                                : 'without ${_trim(stat.meanWithout)}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
          ] else if (days.isNotEmpty)
            Text(
              ar
                  ? 'لم تكتب ملاحظة في هذه الأيام، فلا شيء يُرتَّب. اكتب ما تعتقد أنه أثّر في حقل الملاحظة عند التسجيل.'
                  : 'No note was written on these days, so there is nothing to rank. Write what you think played a part in the note field when you log.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          const SizedBox(height: 10),
          Row(
            children: [
              SizedBox(
                width: 56,
                child: Text(ar ? 'اليوم' : 'Day',
                    style: Theme.of(context).textTheme.bodySmall),
              ),
              SizedBox(
                width: 44,
                child: Text(ar ? 'العدد' : 'Count',
                    style: Theme.of(context).textTheme.bodySmall),
              ),
              for (final label in sideLabels.values)
                Expanded(
                  child: Text(
                    label,
                    textAlign: TextAlign.end,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          for (final day in days)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  SizedBox(
                    width: 56,
                    child: Text(
                      shortDate(day.day, lang),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  SizedBox(
                    width: 44,
                    child: Text(
                      day.count == null ? '—' : lat(_trim(day.count!)),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                  for (final key in spec.trendSideKeys)
                    Expanded(
                      child: Text(
                        day.sides[key] == null ? '—' : lat(_trim(day.sides[key]!)),
                        textAlign: TextAlign.end,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// The field's own label, without the "today" a log field carries: the
  /// chart already says it is one column per day.
  String _fieldLabel(String key, String lang) {
    for (final field in spec.logFields) {
      if (field.key != key) continue;
      return field
          .label(lang)
          .replaceAll(RegExp(r'\s+today$', caseSensitive: false), '')
          .replaceAll(RegExp(r'\s+اليوم$'), '');
    }
    return key;
  }

  /// One decimal only where the number has one, so a count of 6 reads as 6.
  static String trim(double value) => trimNumber(value);

  String _trim(double value) => trimNumber(value);

  /// The first-run sample: a fortnight with counts, side numbers and notes, so
  /// the chart and the ranking show what they do before there is a record.
  List<LogEntry> _exampleEntries(DateTime now, bool ar) {
    final sample = <(int, int, int, int, String?)>[
      (0, 6, 4, 5, ar ? 'قهوة مساءً' : 'Coffee in the evening'),
      (1, 7, 3, 4, ar ? 'قهوة مساءً' : 'Coffee in the evening'),
      (2, 3, 7, 7, ar ? 'مشي' : 'A walk'),
      (3, 8, 4, 3, ar ? 'ليل حار' : 'A hot night'),
      (4, 2, 8, 8, ar ? 'مشي' : 'A walk'),
      (5, 5, 5, 5, null),
      (6, 4, 6, 6, ar ? 'مشي' : 'A walk'),
      (7, 9, 3, 4, ar ? 'ليل حار' : 'A hot night'),
      (8, 3, 7, 7, null),
    ];
    return [
      for (final row in sample)
        LogEntry(
          date: now.subtract(Duration(days: row.$1, hours: 4)),
          values: {
            spec.trendCountKey: row.$2,
            if (spec.trendSideKeys.isNotEmpty) spec.trendSideKeys[0]: row.$3,
            if (spec.trendSideKeys.length > 1) spec.trendSideKeys[1]: row.$4,
            if (row.$5 != null) spec.trendTagKey: row.$5,
          },
        ),
    ];
  }
}

/// One column of the trend chart: the day's count as a bar, its label above,
/// and a thin stub for a day with no entry, so a gap reads as a gap.
class _Bar extends StatelessWidget {
  const _Bar({required this.day, required this.peak});

  final DayTrend? day;
  final double peak;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final count = day?.count;
    final color = count == null
        ? scheme.outlineVariant
        : count >= peak * 0.66
            ? scheme.error
            : count >= peak * 0.33
                ? scheme.tertiary
                : scheme.primary;
    final height = count == null
        ? 3.0
        : peak == 0
            ? 4.0
            : (count / peak) * 72 + 4;
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Text(
          count == null ? '' : TrendsPage.trim(count),
          style: Theme.of(context).textTheme.labelSmall?.copyWith(fontSize: 9),
        ),
        const SizedBox(height: 2),
        Container(
          height: height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            color: color,
          ),
        ),
      ],
    );
  }
}

/// One decimal only where the number has one, so a count of 6 reads as 6.
String trimNumber(double value) {
  final rounded = (value * 10).round() / 10;
  return rounded == rounded.roundToDouble()
      ? rounded.toStringAsFixed(0)
      : rounded.toStringAsFixed(1);
}


/// One entry in the chart key: a dot and its word.
class _KeyDot extends StatelessWidget {
  const _KeyDot({required this.colour, required this.label});

  final Color colour;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.circle, size: 9, color: colour),
        const SizedBox(width: 4),
        // Two points larger than bodySmall. At the smaller size the three
        // dots on the ث of "أثقل" merge into one stroke and the word reads as
        // a different word on a rendered frame - the string is right and the
        // rendering is not.
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontSize:
                    (Theme.of(context).textTheme.bodySmall?.fontSize ?? 12) + 2,
              ),
        ),
      ],
    );
  }
}
