import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../core/l10n/arabic.dart';
import '../../core/l10n/digits.dart';
import '../../core/l10n/strings.dart';
import '../../core/state/app_state.dart';
import '../../core/widgets/widgets.dart';
import '../../data/app_spec.dart';
import '../medicines/medicine_store.dart';
import 'adherence.dart';

/// The dose report: what the schedule asked for, what was logged, and what has
/// no record.
///
/// It used to print the raw field list - "entries: 8", then three unlabelled
/// averages - which told the person nothing about their own medicines. The
/// question behind the screen is "am I taking what I am supposed to, and where
/// am I slipping", so that is what it answers.
class ReportPage extends StatefulWidget {
  const ReportPage({super.key, required this.state});

  final AppState state;

  @override
  State<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends State<ReportPage> {
  static const _windowDays = 14;

  final MedicineStore _store = MedicineStore();
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _store.load().then((_) {
      if (mounted) setState(() => _loaded = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final lang = state.lang;
    final ar = lang == 'ar';
    final scheme = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final summary = buildAdherence(
      medicines: _store.items,
      entries: state.entries,
      now: now,
      days: _windowDays,
    );
    final missing = unrecordedDoses(
      medicines: _store.items,
      entries: state.entries,
      now: now,
      days: _windowDays,
    );
    final worst = mostSkipped(summary);

    return Scaffold(
      appBar: AppBar(title: Text(spec.reportTitle(lang))),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: [
                Text(
                  ar
                      ? 'آخر ${lat(_windowDays)} يوماً، من المواعيد التي وضعتها والجرعات التي سجلتها.'
                      : 'The last ${lat(_windowDays)} days, from the times you set and the doses you logged.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                if (summary.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        ar
                            ? 'لا توجد مواعيد بعد. أضف دواءً ومواعيده من شاشة الأدوية، وسيتكوّن هذا التقرير من نفسه.'
                            : 'No times set yet. Add a medicine and its times on the medicines screen and this report builds itself.',
                        style: const TextStyle(height: 1.5),
                      ),
                    ),
                  )
                else ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // The headline is how much of the window carries a
                          // record at all. A percentage of the doses logged
                          // used to sit here instead, and a person who had
                          // logged a quarter of their doses read "93%" and
                          // concluded they were doing well.
                          Text(
                            ar
                                ? '${lat(summary.logged)} من ${lat(summary.due)} جرعة مسجّلة'
                                : '${lat(summary.logged)} of ${lat(summary.due)} ${summary.due == 1 ? 'dose' : 'doses'} logged',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 18,
                            runSpacing: 8,
                            children: [
                              _Figure(
                                label: ar ? 'مأخوذة' : 'taken',
                                value: lat(summary.taken),
                                tone: scheme.primary,
                              ),
                              _Figure(
                                label: ar ? 'متجاوزة' : 'skipped',
                                value: lat(summary.missed),
                                tone: scheme.error,
                              ),
                              _Figure(
                                label: ar ? 'بلا سجل' : 'no record',
                                value: lat(summary.unrecorded),
                                tone: scheme.outline,
                              ),
                              _Figure(
                                label: ar ? 'مستحقة' : 'due',
                                value: lat(summary.due),
                                tone: scheme.onSurfaceVariant,
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            ar
                                ? 'المأخوذة والمتجاوزة محسوبتان على الجرعات المسجّلة. والجرعة بلا سجل ليست فشلاً ولا نجاحاً: التطبيق لا يعرف.'
                                : 'Taken and skipped are counted against the doses logged. A dose with no record is neither a failure nor a success: the app does not know which it was.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (summary.perMedicine.isNotEmpty) ...[
                    SectionLabel(ar ? 'لكل دواء' : 'By medicine'),
                    for (final item in summary.perMedicine)
                      Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.name,
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 14,
                                runSpacing: 4,
                                children: [
                                  _Figure(
                                    label: ar ? 'مأخوذة' : 'taken',
                                    value: lat(item.taken),
                                    tone: scheme.primary,
                                  ),
                                  _Figure(
                                    label: ar ? 'متجاوزة' : 'skipped',
                                    value: lat(item.missed),
                                    tone: scheme.error,
                                  ),
                                  _Figure(
                                    label: ar ? 'بلا سجل' : 'no record',
                                    value: lat(item.unrecorded),
                                    tone: scheme.outline,
                                  ),
                                ],
                              ),
                              UnplacedDoses(count: item.unplaced, arabic: ar),
                            ],
                          ),
                        ),
                      ),
                  ],
                  SectionLabel(ar ? 'اليوم بيوم' : 'Day by day'),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final day in summary.perDay)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 92,
                                    child: Text(
                                      shortDate(day.day, lang),
                                      style: Theme.of(context).textTheme.bodySmall,
                                    ),
                                  ),
                                  Expanded(
                                    child: _DayBar(day: day, arabic: ar),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    day.due == 0
                                        ? (ar ? 'لا مواعيد' : 'none due')
                                        : (ar
                                            ? '${lat(day.taken)} من ${lat(day.due)} مأخوذة'
                                            : '${lat(day.taken)} of ${lat(day.due)} taken'),
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  DayLegend(arabic: ar),
                  if (worst != null) ...[
                    const SizedBox(height: 12),
                    Card(
                      color: scheme.errorContainer.withValues(alpha: 0.35),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Text(
                          _skippedLine(worst, ar),
                          style: const TextStyle(height: 1.5),
                        ),
                      ),
                    ),
                  ],
                  if (missing.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              ar ? 'جرعات بلا سجل' : 'Doses with no record',
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              ar
                                  ? 'هذه أوقات مضت ولم يُسجَّل لها شيء. سجّلها من الخط الزمني، أو تجاهلها إن كنت لا تتذكر.'
                                  : 'These times have passed with nothing logged. Record them from the timeline, or leave them if you do not remember.',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 8),
                            for (final row in missing.take(8))
                              Padding(
                                padding: const EdgeInsets.only(bottom: 3),
                                child: Text(
                                  _describeMissing(row, lang),
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ),
                            if (missing.length > 8)
                              Text(
                                ar
                                    ? 'و${lat(missing.length - 8)} أخرى'
                                    : 'and ${lat(missing.length - 8)} more',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
                const SizedBox(height: 12),
                FilledButton.tonalIcon(
                  onPressed: () async {
                    await Clipboard.setData(
                      ClipboardData(text: _lines(summary, ar).join('\n')),
                    );
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text(t('saved', lang))));
                  },
                  icon: const Icon(Icons.copy_all_outlined),
                  label: Text(t('share_report', lang)),
                ),
                const SizedBox(height: 12),
                Text(
                  spec.disclaimer(lang),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
    );
  }

  /// "3 doses" / "3 جرعات": one dose is not "1 doses", and Arabic agrees its
  /// noun with the number.
  String _doses(int n, bool ar) => countWithUnit(
        n,
        ar ? 'ar' : 'en',
        one: 'جرعة واحدة',
        two: 'جرعتان',
        few: 'جرعات',
        many: 'جرعة',
        singular: 'dose',
        plural: 'doses',
      );

  String _skippedLine(MedicineAdherence worst, bool ar) => ar
      ? 'الأكثر تجاوزاً: ${worst.name}، ${_doses(worst.missed, true)}. إن كان التجاوز في الوقت نفسه كل مرة، فغيّر ذلك الموعد بدل أن تعِد نفسك بالالتزام.'
      : 'Skipped most: ${worst.name}, ${_doses(worst.missed, false)}. If they were skipped at the same time each day, move that time rather than promising yourself to do better.';

  String _describeMissing(String row, String lang) {
    final parts = row.split('|');
    final day = DateTime.tryParse(parts[0]);
    final clock = parts.length > 1 ? parts[1] : '';
    final name = parts.length > 2 ? parts[2] : '';
    final date = day == null ? '' : readableDate(day, lang);
    return '$date · ${lat(clock)} · $name';
  }

  List<String> _lines(AdherenceSummary summary, bool ar) {
    final lines = <String>[];
    lines.add('${spec.name(ar ? 'ar' : 'en')} - ${spec.reportTitle(ar ? 'ar' : 'en')}');
    lines.add(ar
        ? 'آخر ${lat(summary.days)} يوماً'
        : 'The last ${lat(summary.days)} days');
    lines.add(ar
        ? 'مأخوذة ${lat(summary.taken)} · متجاوزة ${lat(summary.missed)} · بلا سجل ${lat(summary.unrecorded)} · مستحقة ${lat(summary.due)}'
        : 'taken ${lat(summary.taken)} · skipped ${lat(summary.missed)} · no record ${lat(summary.unrecorded)} · due ${lat(summary.due)}');
    lines.add(ar
        ? '${lat(summary.logged)} من ${lat(summary.due)} جرعة مسجّلة'
        : '${lat(summary.logged)} of ${lat(summary.due)} ${summary.due == 1 ? 'dose' : 'doses'} logged');
    for (final item in summary.perMedicine) {
      lines.add(ar
          ? '${item.name}: مأخوذة ${lat(item.taken)} · متجاوزة ${lat(item.missed)} · بلا سجل ${lat(item.unrecorded)}'
          : '${item.name}: taken ${lat(item.taken)} · skipped ${lat(item.missed)} · no record ${lat(item.unrecorded)}');
      if (item.unplaced > 0) {
        lines.add(ar
            ? '${item.name}: ${lat(item.unplaced)} جرعة مسجّلة بدون وقت'
            : '${item.name}: ${lat(item.unplaced)} ${item.unplaced == 1 ? 'dose' : 'doses'} logged with no time');
      }
    }
    return lines;
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.label, required this.value, required this.tone});

  final String label;
  final String value;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.w700, color: tone),
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

/// One day of the window: a bar as tall as the doses taken against the doses
/// due, with the skipped part in the error colour.
class _DayBar extends StatelessWidget {
  const _DayBar({required this.day, required this.arabic});

  final DayAdherence day;
  final bool arabic;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (day.due == 0) {
      return Container(
        height: 8,
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(4),
        ),
      );
    }
    // Each part of the bar is a share of the doses due. A part with no doses is
    // left out entirely: a zero-flex child in a Row is not laid out as a flex
    // child at all, so it used to draw nothing and leave the bar blank.
    final takenFlex = (day.taken / day.due * 100).round();
    final missedFlex = (day.missed / day.due * 100).round();
    final restFlex = 100 - takenFlex - missedFlex;
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: SizedBox(
        height: 8,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (takenFlex > 0)
              Expanded(
                flex: takenFlex,
                child: ColoredBox(color: scheme.primary),
              ),
            if (missedFlex > 0)
              Expanded(
                flex: missedFlex,
                child: ColoredBox(color: scheme.error),
              ),
            if (restFlex > 0)
              Expanded(
                flex: restFlex,
                child: ColoredBox(color: scheme.surfaceContainerHighest),
              ),
          ],
        ),
      ),
    );
  }
}
