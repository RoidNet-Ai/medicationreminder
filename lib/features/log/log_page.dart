import 'package:material_ui/material_ui.dart';

import '../../core/l10n/digits.dart';
import '../../core/l10n/strings.dart';
import '../../core/state/app_state.dart';
import '../../core/widgets/widgets.dart';
import '../../data/app_spec.dart';
import '../../spec.dart';
import 'package:clock/clock.dart';

class LogPage extends StatefulWidget {
  const LogPage({super.key, required this.state});
  final AppState state;

  @override
  State<LogPage> createState() => _LogPageState();
}

class _LogPageState extends State<LogPage> {
  late final Map<String, Object?> _values = {
    for (final field in spec.logFields)
      field.key: field.kind == FieldKind.choice
          ? (field.choices.isEmpty ? '' : field.choices.first.value)
          : field.kind == FieldKind.text
              ? ''
              : field.min,
  };
  final TextEditingController _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final entry = LogEntry(
      date: clock.now(),
      values: Map<String, Object?>.from(_values),
      note: _note.text.trim(),
    );
    await widget.state.addEntry(entry);
    if (!mounted) return;
    setState(() {
      for (final field in spec.logFields) {
        _values[field.key] = field.kind == FieldKind.choice
            ? (field.choices.isEmpty ? '' : field.choices.first.value)
            : field.kind == FieldKind.text
                ? ''
                : field.min;
      }
      _note.clear();
    });
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(t('saved', widget.state.lang))));
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.state.lang;
    final entries = widget.state.entries;
    return Scaffold(
      appBar: AppBar(title: Text(t('log', lang), maxLines: 2, overflow: TextOverflow.ellipsis)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t('add_entry', lang),
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 12),
                  for (final field in spec.logFields) ...[
                    _FieldInput(
                      field: field,
                      lang: lang,
                      value: _values[field.key],
                      onChanged: (value) => setState(() => _values[field.key] = value),
                    ),
                    const SizedBox(height: 14),
                  ],
                  TextField(
                    controller: _note,
                    minLines: 2,
                    maxLines: 4,
                    decoration: InputDecoration(
                      labelText: '${t('notes', lang)} (${t('optional', lang)})',
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _save,
                    child: Text(t('save', lang)),
                  ),
                ],
              ),
            ),
          ),
          SectionLabel(t('history', lang)),
          if (entries.isEmpty) EmptyNote(t('no_entries', lang)),
          for (var i = 0; i < entries.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: ListTile(
                  title: Text(readableDate(entries[i].date, lang), maxLines: 2, overflow: TextOverflow.ellipsis),
                  subtitle: Text(_describe(entries[i], lang), maxLines: 2, overflow: TextOverflow.ellipsis),
                  trailing: TextButton(
                    onPressed: () => widget.state.removeEntry(i),
                    child: Text(t('delete', lang)),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _describe(LogEntry entry, String lang) {
    final parts = <String>[];
    for (final field in spec.logFields) {
      final value = entry.values[field.key];
      if (value == null || value.toString().isEmpty) continue;
      var text = value.toString();
      if (field.kind == FieldKind.choice) {
        for (final choice in field.choices) {
          if (choice.value == text) text = choice.label(lang);
        }
      }
      parts.add('${field.label(lang)}: ${lat(text)}');
    }
    if (entry.note.isNotEmpty) parts.add(entry.note);
    return parts.join('  ·  ');
  }
}

class _FieldInput extends StatelessWidget {
  const _FieldInput({
    required this.field,
    required this.lang,
    required this.value,
    required this.onChanged,
  });

  final LogField field;
  final String lang;
  final Object? value;
  final ValueChanged<Object?> onChanged;

  @override
  Widget build(BuildContext context) {
    switch (field.kind) {
      case FieldKind.scale:
        final current = (value as num?)?.toInt() ?? field.min;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(field.label(lang))),
                Pill(lat(current)),
              ],
            ),
            Slider(
              value: current.toDouble(),
              min: field.min.toDouble(),
              max: field.max.toDouble(),
              divisions: field.max - field.min,
              label: lat(current),
              onChanged: (v) => onChanged(v.round()),
            ),
          ],
        );
      case FieldKind.number:
        return TextFormField(
          initialValue: lat((value as num?)?.toInt() ?? field.min),
          keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: field.label(lang)),
          onChanged: (text) {
            final parsed = int.tryParse(text.replaceAll(RegExp(r'[^0-9]'), ''));
            onChanged(parsed ?? field.min);
          },
        );
      case FieldKind.text:
        return TextFormField(
          initialValue: value?.toString() ?? '',
          decoration: InputDecoration(labelText: field.label(lang)),
          onChanged: onChanged,
        );
      case FieldKind.choice:
        final current = field.choices.any((c) => c.value == value)
            ? value
            : (field.choices.isEmpty ? null : field.choices.first.value);
        return DropdownButtonFormField<String>(
          // Without this the dropdown's own row cannot shrink: at 320 dp with
          // the system text at 1.3 the label plus the arrow overflowed the
          // field and drew the overflow stripes over the form.
          isExpanded: true,
          initialValue: current as String?,
          decoration: InputDecoration(labelText: field.label(lang)),
          items: [
            for (final choice in field.choices)
              DropdownMenuItem(value: choice.value, child: Text(choice.label(lang))),
          ],
          onChanged: onChanged,
        );
    }
  }
}
