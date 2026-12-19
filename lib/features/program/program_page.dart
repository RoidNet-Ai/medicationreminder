import 'package:material_ui/material_ui.dart';

import '../../core/l10n/digits.dart';
import '../../core/l10n/strings.dart';
import '../../core/state/app_state.dart';
import '../../core/widgets/widgets.dart';
import '../medicines/medicine_store.dart';
import '../report/adherence.dart';

/// The week view.
///
/// This app has no weekly plan steps, so the tab used to open on an empty page
/// and a fraction with a zero in it ("3 / 0 completed"), which reads as a
/// broken screen. For a medication app the thing worth looking at once a week
/// is adherence: how many doses the schedule asked for, how many were logged,
/// and which day slipped.
class ProgramPage extends StatefulWidget {
  const ProgramPage({super.key, required this.state});

  final AppState state;

  @override
  State<ProgramPage> createState() => _ProgramPageState();
}

class _ProgramPageState extends State<ProgramPage> {
  static const _windowDays = 7;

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

    return Scaffold(
      appBar: AppBar(title: Text(ar ? 'هذا الأسبوع' : 'This week')),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: [
                Text(
                  ar
                      ? 'المواعيد التي وضعتها، وما سُجّل منها في آخر ${lat(_windowDays)} أيام.'
                      : 'The times you set, and what was logged against them over the last ${lat(_windowDays)} days.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                if (summary.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        ar
                            ? 'لا مواعيد بعد. أضف دواءً ووقتاً له من شاشة الأدوية، وسيبدأ هذا الأسبوع بالعدّ من نفسه.'
                            : 'No times yet. Add a medicine and a time on the medicines screen and this week starts counting itself.',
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
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  ar
                                      ? '${lat(summary.taken)} من ${lat(summary.due)} جرعة'
                                      : '${lat(summary.taken)} of ${lat(summary.due)} doses',
                                  style: Theme.of(context).textTheme.titleMedium,
                                ),
                              ),
                              Pill(
                                summary.takenShare == null
                                    ? (ar ? 'لا سجل' : 'no record')
                                    : percentLabel(
                                        (summary.takenShare! * 100).round()),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: summary.takenShare ?? 0,
                              minHeight: 10,
                              backgroundColor: scheme.surfaceContainerHighest,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            ar
                                ? 'من الجرعات المسجّلة: ${lat(summary.taken)} مأخوذة و${lat(summary.missed)} متجاوزة. والجرعة بلا سجل ليست فشلاً ولا نجاحاً.'
                                : 'Of the doses logged: ${lat(summary.taken)} taken and ${lat(summary.missed)} skipped. A dose with no record is neither a failure nor a success.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                  SectionLabel(ar ? 'اليوم بيوم' : 'Day by day'),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        children: [
                          for (final day in summary.perDay)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 68,
                                    child: Text(
                                      _dayLabel(day.day, ar),
                                      style: Theme.of(context).textTheme.bodySmall,
                                    ),
                                  ),
                                  Expanded(child: _DayBar(day: day)),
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
                  if (summary.perMedicine.isNotEmpty) ...[
                    SectionLabel(ar ? 'لكل دواء' : 'By medicine'),
                    for (final item in summary.perMedicine)
                      Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          title: Text(
                            item.name,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            ar
                                ? 'مأخوذة ${lat(item.taken)} · متجاوزة ${lat(item.missed)} · بلا سجل ${lat(item.unrecorded)}'
                                : 'taken ${lat(item.taken)} · skipped ${lat(item.missed)} · no record ${lat(item.unrecorded)}',
                          ),
                        ),
                      ),
                  ],
                ],
                const SizedBox(height: 12),
                Text(
                  ar
                      ? 'الخطة الأسبوعية هنا هي الالتزام بالجرعات، لا تمارين. سجّل من الخط الزمني في الصفحة الرئيسية.'
                      : 'The weekly plan in this app is the doses themselves, not exercises. Log them from the timeline on the home screen.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 6),
                Text(
                  t('offline_note', lang),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
    );
  }
}

const _weekdaysEn = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _weekdaysAr = [
  'الاثنين',
  'الثلاثاء',
  'الأربعاء',
  'الخميس',
  'الجمعة',
  'السبت',
  'الأحد',
];

/// "Fri 18" / "الجمعة 18": over seven days the weekday is what a person
/// actually remembers, and a bare "12-18" makes them count back.
String _dayLabel(DateTime day, bool ar) {
  final names = ar ? _weekdaysAr : _weekdaysEn;
  return '${names[day.weekday - 1]} ${lat(day.day)}';
}

class _DayBar extends StatelessWidget {
  const _DayBar({required this.day});

  final DayAdherence day;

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
