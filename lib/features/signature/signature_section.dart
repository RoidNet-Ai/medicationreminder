import 'package:material_ui/material_ui.dart';

import '../../core/l10n/digits.dart';
import '../../core/state/app_state.dart';
import '../medicines/dose_plan.dart';
import '../medicines/medicine_store.dart';

/// Today's dose timeline: the day as a rail, built from the times set on the
/// medicines and the entries logged against them. A dose whose time has gone
/// by with nothing logged is shown as missed, with this medicine's own rule
/// beside it. This screen exists only in this app.
class SignatureSection extends StatefulWidget {
  const SignatureSection({super.key, required this.state});

  final AppState state;

  @override
  State<SignatureSection> createState() => _SignatureSectionState();
}

class _SignatureSectionState extends State<SignatureSection> {
  final MedicineStore _store = MedicineStore();

  @override
  void initState() {
    super.initState();
    _store.load().then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final lang = state.lang;
    final ar = lang == 'ar';
    final now = DateTime.now();
    final rows = state.showExample
        ? _exampleRail(ar)
        : buildRail(
            medicines: _store.items,
            entries: state.entries,
            now: now,
          );
    final taken = rows.where((row) => row.status == DoseStatus.taken).length;
    final missed = rows.where((row) => row.status == DoseStatus.missed).length;
    final total = rows.length;
    final scheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (missed > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  color: scheme.errorContainer,
                ),
                child: Text(
                  ar ? 'فائتة ${lat(missed)}' : '$missed missed',
                  style: Theme.of(context)
                      .textTheme
                      .labelSmall
                      ?.copyWith(color: scheme.onErrorContainer),
                ),
              ),
            const Spacer(),
            // A slash between numbers reorders in a right-to-left line, so
            // Arabic gets the word.
            Text(
              ar ? '${lat(taken)} من ${lat(total)}' : '$taken / $total',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          ar
              ? 'كل جرعة في مواعيدك تظهر على الخط الزمني، وما فات منها يُعلَّم عليها'
              : 'Every dose at your times appears on the rail, and a missed one is marked',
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
        if (rows.isEmpty)
          Text(
            ar
                ? 'لا توجد جرعات اليوم بعد. أضف دواءً ومواعيده من شاشة الأدوية.'
                : 'No doses today yet. Add a medicine and its times on the medicines screen.',
            style: Theme.of(context).textTheme.bodyMedium,
          )
        else
          for (final row in rows.take(8))
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        margin: const EdgeInsets.only(top: 5),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: switch (row.status) {
                            DoseStatus.taken => scheme.primary,
                            DoseStatus.missed => scheme.error,
                            DoseStatus.due => scheme.tertiary,
                            DoseStatus.upcoming => scheme.outlineVariant,
                          },
                        ),
                      ),
                      Container(
                        width: 2,
                        height: 30,
                        color: scheme.outlineVariant,
                      ),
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
                          switch (row.status) {
                            DoseStatus.taken => ar ? 'أُخذت' : 'taken',
                            DoseStatus.missed =>
                              ar ? 'فائتة، لم تُسجّل' : 'missed, nothing logged',
                            DoseStatus.due => ar ? 'حان وقتها الآن' : 'due now',
                            DoseStatus.upcoming => ar ? 'لم يحن بعد' : 'not due yet',
                          },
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
                              (ar ? 'قاعدة هذا الدواء: ' : 'This medicine\'s rule: ') +
                                  row.rule,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
      ],
    );
  }

  /// The first-run sample: three doses around the current clock, one of them
  /// missed, so the rail shows what it does before there is anything to log.
  List<RailDose> _exampleRail(bool ar) {
    final now = DateTime.now();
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
            ? 'قاعدة الصيدلي لهذا الدواء تُكتب هنا'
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
