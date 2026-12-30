import 'package:material_ui/material_ui.dart';

import '../../core/l10n/digits.dart';
import '../../core/state/app_state.dart';
import '../medicines/dose_plan.dart';
import '../medicines/medicine_store.dart';
import '../medicines/reminders.dart';
import '../../core/review_prompt.dart';
import 'package:clock/clock.dart';

/// Today's dose timeline: the day as a rail, built from the times set on the
/// medicines and the entries logged against them. A dose whose time has gone
/// by with nothing logged is shown as missed, with this medicine's own rule
/// beside it.
///
/// The rail is also where a dose is logged. Tapping a dose opens it with Taken
/// and Skipped, and the tick on the row records Taken in one tap: the timeline
/// used to say "missed" and leave the person to find the log form and type the
/// medicine's name back in.
class SignatureSection extends StatefulWidget {
  const SignatureSection({super.key, required this.state, this.store, this.onLogged});

  final AppState state;
  final MedicineStore? store;
  final VoidCallback? onLogged;

  @override
  State<SignatureSection> createState() => _SignatureSectionState();
}

class _SignatureSectionState extends State<SignatureSection> {
  late final MedicineStore _store = widget.store ?? MedicineStore();
  bool _showAll = false;

  @override
  void initState() {
    super.initState();
    if (!_store.loaded) {
      _store.load().then((_) {
        if (mounted) setState(() {});
      });
    }
    ReminderService.openedDose.addListener(_onReminderOpened);
  }

  @override
  void dispose() {
    ReminderService.openedDose.removeListener(_onReminderOpened);
    super.dispose();
  }

  /// A reminder was tapped. The payload names the dose, so the app opens that
  /// dose instead of dropping the person on the home screen to find it.
  void _onReminderOpened() {
    final payload = ReminderService.openedDose.value;
    if (payload == null || payload.isEmpty || !mounted) return;
    ReminderService.openedDose.value = null;
    if (payload == 'test') return;
    final rows = _rows();
    for (final row in rows) {
      if (row.key == payload) {
        _openDose(row);
        return;
      }
    }
  }

  List<RailDose> _rows() {
    final state = widget.state;
    return state.showExample && _store.activeItems.isEmpty
        ? _exampleRail(state.lang == 'ar')
        : buildRail(
            medicines: _store.activeItems
                .where((m) => m.profileId == _store.selectedProfileId)
                .toList(),
            entries: state.entries,
            now: clock.now(),
          );
  }

  /// Records one dose. The entry carries the dose's own key, so the row it was
  /// written for is the row that answers it - not whichever entry happened to
  /// land nearest in time.
  Future<void> _log(RailDose row, {required bool taken}) async {
    final ar = widget.state.lang == 'ar';
    final entry = LogEntry(
      date: clock.now(),
      values: {
        'medicine': row.medicine,
        'medicineId': row.medicineId,
        'profileId': row.profileId,
        'dose': row.key,
        'taken': taken ? 1 : 0,
        'missed': taken ? 0 : 1,
      },
    );
    await widget.state.addEntry(entry);
    if (taken && row.medicineId.isNotEmpty) {
      await _store.decrementStock(row.medicineId);
    }
    widget.onLogged?.call();
    if (taken) ReviewPrompt.maybeAskAfterValueMoment();
    if (!mounted) return;
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          taken
              ? (ar
                  ? 'سُجّلت جرعة ${row.clock} كمتناولة'
                  : '${row.clock} dose logged as taken')
              : (ar
                  ? 'سُجّلت جرعة ${row.clock} كمتخطّاة'
                  : '${row.clock} dose logged as skipped'),
        ),
        action: SnackBarAction(
          label: ar ? 'تراجع' : 'Undo',
          onPressed: () => _undo(entry),
        ),
      ),
    );
  }

  Future<void> _undo(LogEntry entry) async {
    final index = widget.state.entries.indexOf(entry);
    if (index < 0) return;
    await widget.state.removeEntry(index);
    if (mounted) setState(() {});
  }

  void _openDose(RailDose row) {
    final ar = widget.state.lang == 'ar';
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${lat(row.clock)} · ${row.medicine}',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 6),
              Text(
                switch (row.status) {
                  DoseStatus.taken => ar ? 'مسجلة: أُخذت' : 'Logged as taken',
                  DoseStatus.missed =>
                    ar ? 'فائتة، لا تسجيل لها' : 'Missed, nothing logged',
                  DoseStatus.due => ar ? 'حان وقتها الآن' : 'Due now',
                  DoseStatus.upcoming => ar ? 'لم يحن بعد' : 'Not due yet',
                },
                style: Theme.of(context).textTheme.bodySmall,
              ),
              if (row.rule.isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    color: Theme.of(context)
                        .colorScheme
                        .surfaceContainerHighest
                        .withValues(alpha: 0.6),
                  ),
                  child: Text(
                    (ar ? 'قاعدة هذا الدواء: ' : 'This medicine\'s rule: ') +
                        row.rule,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () {
                  Navigator.of(sheetContext).pop();
                  _log(row, taken: true);
                },
                icon: const Icon(Icons.check_circle_outline),
                label: Text(ar ? 'أخذتها' : 'I took it'),
              ),
              const SizedBox(height: 8),
              FilledButton.tonalIcon(
                onPressed: () {
                  Navigator.of(sheetContext).pop();
                  _log(row, taken: false);
                },
                icon: const Icon(Icons.skip_next_outlined),
                label: Text(ar ? 'تخطّيتها' : 'I skipped it'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () async {
                  Navigator.of(sheetContext).pop();
                  final ok = await ReminderService.instance
                      .snooze(row.medicine, arabic: ar);
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text(ok
                          ? (ar
                              ? 'سنذكّرك بعد 15 دقيقة.'
                              : 'We will remind you in 15 minutes.')
                          : (ar
                              ? 'الإشعارات متوقفة. اسمح بها من إعدادات الهاتف.'
                              : 'Notifications are off. Allow them in phone settings.'))));
                },
                icon: const Icon(Icons.snooze_outlined),
                label: Text(ar ? 'ذكّرني بعد 15 دقيقة' : 'Remind me in 15 minutes'),
              ),
              if (row.logged) ...[
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    _undo(row.entry!);
                  },
                  icon: const Icon(Icons.undo),
                  label: Text(ar ? 'امسح تسجيل هذه الجرعة' : 'Clear this dose'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final lang = state.lang;
    final ar = lang == 'ar';
    final rows = _rows();
    final taken = rows.where((row) => row.status == DoseStatus.taken).length;
    final missed = rows.where((row) => row.status == DoseStatus.missed).length;
    final total = rows.length;
    final scheme = Theme.of(context).colorScheme;
    final visible = _showAll ? rows : rows.take(8).toList();
    // The next dose still to come, or the one due now: the single line most
    // days need, so it does not have to be read off the whole rail.
    RailDose? nextDose;
    for (final row in rows) {
      if (row.status == DoseStatus.due || row.status == DoseStatus.upcoming) {
        nextDose = row;
        break;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 6,
          children: [
            if (missed > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  color: scheme.errorContainer,
                ),
                child: Text(
                  ar ? '${lat(missed)} فائتة' : '$missed missed',
                  style: Theme.of(context)
                      .textTheme
                      .labelSmall
                      ?.copyWith(color: scheme.onErrorContainer),
                ),
              ),
            // A slash between numbers reorders in a right-to-left line, so
            // Arabic gets the word.
            Text(
              ar ? 'أُخذت ${lat(taken)} من ${lat(total)}' : '$taken / $total',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          ar
              ? 'جرعات اليوم هنا. اضغط جرعة لتسجيلها.'
              : 'Today\'s doses are here. Tap a dose to log it.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: total == 0 ? 0 : taken / total,
            minHeight: 8,
            backgroundColor: scheme.surfaceContainerHighest,
          ),
        ),
        const SizedBox(height: 14),
        if (nextDose != null) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: scheme.primary.withValues(alpha: 0.08),
            ),
            child: Row(
              children: [
                Icon(Icons.schedule, size: 18, color: scheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    ar
                        ? 'الجرعة القادمة ${lat(nextDose.clock)} · ${nextDose.medicine}'
                        : 'Next dose ${lat(nextDose.clock)} · ${nextDose.medicine}',
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (rows.isEmpty)
          Text(
            ar
                ? 'لا توجد جرعات اليوم بعد. أضف دواءً ومواعيده من شاشة الأدوية.'
                : 'No doses today yet. Add a medicine and its times on the medicines screen.',
            style: Theme.of(context).textTheme.bodyMedium,
          )
        else
          for (final row in visible) _DoseRow(
            row: row,
            arabic: ar,
            onTap: () {
              if (_store.activeItems.isNotEmpty) _openDose(row);
            },
            onTake: () {
              if (_store.activeItems.isNotEmpty && !row.logged) {
                _log(row, taken: true);
              }
            },
          ),
        if (rows.length > visible.length || _showAll && rows.length > 8)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: () => setState(() => _showAll = !_showAll),
              child: Text(
                _showAll
                    ? (ar ? 'اعرض أقل' : 'Show fewer')
                    : (ar
                        ? 'اعرض كل الجرعات (${lat(rows.length)})'
                        : 'Show all ${lat(rows.length)} doses'),
              ),
            ),
          ),
      ],
    );
  }

  /// The first-run sample: three doses around the current clock, one of them
  /// missed, so the rail shows what it does before there is anything to log.
  List<RailDose> _exampleRail(bool ar) {
    final now = clock.now();
    DateTime shift(int minutes) => now.add(Duration(minutes: minutes));
    return [
      RailDose(
        hour: shift(-200).hour,
        minute: shift(-200).minute,
        medicine: ar ? 'دواء تجريبي' : 'Example medicine',
        status: DoseStatus.taken,
        rule: '',
        planned: true,
      ),
      RailDose(
        hour: shift(-50).hour,
        minute: shift(-50).minute,
        medicine: ar ? 'دواء تجريبي' : 'Example medicine',
        status: DoseStatus.missed,
        rule: ar
            ? 'يُكتب هنا ما يقوله الصيدلي عن هذا الدواء'
            : 'Your pharmacist\'s rule for this medicine goes here',
        planned: true,
      ),
      RailDose(
        hour: shift(240).hour,
        minute: shift(240).minute,
        medicine: ar ? 'دواء تجريبي' : 'Example medicine',
        status: DoseStatus.upcoming,
        rule: '',
        planned: true,
      ),
    ];
  }
}

/// One row of the rail: the dot and its line, the time, the medicine, the
/// state, and the one-tap tick.
class _DoseRow extends StatelessWidget {
  const _DoseRow({
    required this.row,
    required this.arabic,
    required this.onTap,
    required this.onTake,
  });

  final RailDose row;
  final bool arabic;
  final VoidCallback onTap;
  final VoidCallback onTake;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colour = switch (row.status) {
      DoseStatus.taken => scheme.primary,
      DoseStatus.missed => scheme.error,
      DoseStatus.due => scheme.tertiary,
      DoseStatus.upcoming => scheme.outlineVariant,
    };
    final state = switch (row.status) {
      DoseStatus.taken => arabic ? 'أُخذت' : 'taken',
      DoseStatus.missed => arabic ? 'فائتة، لم تُسجّل' : 'missed, nothing logged',
      DoseStatus.due => arabic ? 'حان وقتها الآن' : 'due now',
      DoseStatus.upcoming => arabic ? 'لم يحن بعد' : 'not due yet',
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Semantics(
        container: true,
        button: true,
        label: '${row.medicine} ${row.clock} $state',
        child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    margin: const EdgeInsets.only(top: 5),
                    decoration: BoxDecoration(shape: BoxShape.circle, color: colour),
                  ),
                  Container(width: 2, height: 30, color: scheme.outlineVariant),
                ],
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          lat(row.clock),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        if (row.medicine.isNotEmpty) ...[
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              row.medicine,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ],
                    ),
                    Text(
                      state,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: row.status == DoseStatus.missed
                                ? scheme.error
                                : null,
                          ),
                    ),
                    // The rule for this medicine, at the only moment it is
                    // useful: when the dose has actually been missed.
                    if (row.status == DoseStatus.missed && row.rule.isNotEmpty)
                      Container(
                        margin: const EdgeInsets.only(top: 4),
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          color: scheme.errorContainer.withValues(alpha: 0.35),
                        ),
                        child: Text(
                          (arabic
                                  ? 'قاعدة هذا الدواء: '
                                  : 'This medicine\'s rule: ') +
                              row.rule,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                onPressed: row.status == DoseStatus.taken ? null : onTake,
                icon: Icon(
                  row.status == DoseStatus.taken
                      ? Icons.check_circle
                      : Icons.check_circle_outline,
                  color: row.status == DoseStatus.taken ? scheme.primary : null,
                ),
                tooltip: arabic ? 'أخذتها' : 'I took it',
              ),
            ],
          ),
        ),
        ),
      ),
    );
  }
}
