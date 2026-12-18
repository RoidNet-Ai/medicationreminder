import 'package:material_ui/material_ui.dart';

import '../../core/l10n/digits.dart';
import '../../core/state/app_state.dart';

/// Today's dose timeline: the day as a rail, with every recorded dose on it.
/// This screen exists only in this app.
class SignatureSection extends StatelessWidget {
  const SignatureSection({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final lang = state.lang;
    final today = DateTime.now();
    final todays = (state.showExample
            ? [
                for (final hour in const [8, 13, 20])
                  LogEntry(
                    date: DateTime(today.year, today.month, today.day, hour),
                    values: hour <= today.hour
                        ? const {'taken': 1, 'missed': 0}
                        : const {'taken': 0, 'missed': 0, 'pending': true},
                  ),
              ]
            : state.displayEntries)
        .where((entry) =>
            entry.date.year == today.year &&
            entry.date.month == today.month &&
            entry.date.day == today.day)
        .toList();
    final taken = todays.fold<int>(
        0, (sum, entry) => sum + ((entry.values['taken'] as num?)?.toInt() ?? 0));
    final missed = todays.fold<int>(
        0, (sum, entry) => sum + ((entry.values['missed'] as num?)?.toInt() ?? 0));
    final total = state.showExample ? todays.length : taken + missed;
    final scheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                lang == 'ar' ? 'جرعات اليوم' : "Today's doses",
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            Text(
              '${lat(taken)} / ${lat(total)}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          lang == 'ar'
              ? 'كل تسجيلة في سجل اليوم تظهر على الخط الزمني'
              : 'Every entry you log today appears on the rail',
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
        if (todays.isEmpty)
          Text(
            lang == 'ar'
                ? 'لا توجد جرعات مسجلة اليوم بعد.'
                : 'No doses recorded today yet.',
            style: Theme.of(context).textTheme.bodyMedium,
          )
        else
          for (final entry in todays.take(6))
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
                          color: ((entry.values['missed'] as num?)?.toInt() ?? 0) > 0
                              ? scheme.error
                              : scheme.primary,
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
                        Text(
                          '${lat(entry.date.hour.toString().padLeft(2, '0'))}:${lat(entry.date.minute.toString().padLeft(2, '0'))}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          entry.values['pending'] == true
                          ? (lang == 'ar' ? 'لم يحن بعد' : 'not due yet')
                          : '${lang == 'ar' ? 'أخذت' : 'taken'} ${lat((entry.values['taken'] as num?)?.toInt() ?? 0)} · '
                              '${lang == 'ar' ? 'فائتة' : 'missed'} ${lat((entry.values['missed'] as num?)?.toInt() ?? 0)}',
                          style: Theme.of(context).textTheme.bodySmall,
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
}
