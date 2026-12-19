import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../core/l10n/digits.dart';
import '../../core/l10n/strings.dart';
import '../../core/state/app_state.dart';
import '../../data/app_spec.dart';
import '../../spec.dart';

class ReportPage extends StatelessWidget {
  const ReportPage({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final lang = state.lang;
    final entries = state.entries;
    final lines = _buildLines(entries, lang);
    return Scaffold(
      appBar: AppBar(title: Text(spec.reportTitle(lang))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: SelectableText(lines.join('\n'),
                  style: const TextStyle(height: 1.6)),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.tonalIcon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: lines.join('\n')));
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

  List<String> _buildLines(List<LogEntry> entries, String lang) {
    final ar = lang == 'ar';
    final lines = <String>[];
    lines.add('${spec.name(lang)} - ${spec.reportTitle(lang)}');
    lines.add('${t('entries', lang)}: ${lat(entries.length)}');
    if (entries.isNotEmpty) {
      lines.add('${t('history', lang)}: ${latDate(entries.first.date)} - ${latDate(entries.last.date)}');
    }
    // A dose logged from the timeline is one dose, and its own record. Those
    // entries are counted as doses; the daily form is averaged separately, so
    // one tap on the rail cannot drag the "doses taken today" average down.
    final doseEntries = entries
        .where((entry) => (entry.values['dose'] as String?) != null)
        .toList();
    final dailyEntries = entries
        .where((entry) => (entry.values['dose'] as String?) == null)
        .toList();
    if (doseEntries.isNotEmpty) {
      final taken = doseEntries
          .where((entry) => ((entry.values['taken'] as num?)?.toInt() ?? 0) > 0)
          .length;
      final missed = doseEntries.length - taken;
      final pct = (taken * 100 / doseEntries.length).round();
      lines.add(ar
          ? 'الجرعات المسجّلة على الخط الزمني: ${lat(taken)} متناولة، ${lat(missed)} فائتة (${lat(pct)}%)'
          : 'Doses logged on the timeline: ${lat(taken)} taken, ${lat(missed)} missed (${lat(pct)}%)');
    }
    for (final field in spec.logFields) {
      final numbers = dailyEntries
          .map((entry) => entry.values[field.key])
          .whereType<num>()
          .map((value) => value.toDouble())
          .toList();
      if (numbers.isEmpty) continue;
      final avg = numbers.reduce((a, b) => a + b) / numbers.length;
      final rounded = (avg * 10).round() / 10;
      lines.add('${field.label(lang)}: ${t('average', lang)} ${lat(rounded)}');
    }
    lines.add('');
    for (final entry in entries.take(30)) {
      final parts = <String>[latDate(entry.date)];
      for (final field in spec.logFields) {
        final value = entry.values[field.key];
        if (value == null || value.toString().isEmpty) continue;
        var text = value.toString();
        if (field.kind == FieldKind.choice) {
          for (final choice in field.choices) {
            if (choice.value == text) text = choice.label(lang);
          }
        }
        parts.add('${field.label(lang)} ${lat(text)}');
      }
      if (entry.note.isNotEmpty) parts.add(entry.note);
      lines.add(parts.join(' | '));
    }
    return lines;
  }
}
