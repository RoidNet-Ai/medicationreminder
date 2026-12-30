import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/monetize/native_ad_card.dart';
import '../../core/state/app_state.dart';
import '../../core/widgets/medicine_art.dart';
import '../medicines/medicine_store.dart';
import '../report/adherence.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage(
      {super.key, required this.state, required this.store});
  final AppState state;
  final MedicineStore store;

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  String _query = '';
  bool get _ar => widget.state.lang == 'ar';
  String _t(String en, String ar) => _ar ? ar : en;

  int _streak() {
    final days = <String>{};
    for (final e in widget.state.entries) {
      if (((e.values['taken'] as num?)?.toInt() ?? 0) > 0) {
        days.add('${e.date.year}-${e.date.month}-${e.date.day}');
      }
    }
    var streak = 0;
    var day = clock.now();
    // Today may not be logged yet; start from yesterday in that case.
    if (!days.contains('${day.year}-${day.month}-${day.day}')) {
      day = day.subtract(const Duration(days: 1));
    }
    while (days.contains('${day.year}-${day.month}-${day.day}')) {
      streak++;
      day = day.subtract(const Duration(days: 1));
    }
    return streak;
  }

  Future<void> _editEntry(int index) async {
    final entry = widget.state.entries[index];
    final name = TextEditingController(
        text: entry.values['medicine'] as String? ?? '');
    final note = TextEditingController(text: entry.note);
    var taken = ((entry.values['taken'] as num?)?.toInt() ?? 0) > 0;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialog) => AlertDialog(
          title: Text(_t('Edit record', 'عدّل التسجيل')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                  controller: name,
                  decoration:
                      InputDecoration(labelText: _t('Medicine', 'الدواء'))),
              const SizedBox(height: 12),
              SegmentedButton<bool>(
                segments: [
                  ButtonSegment(
                      value: true, label: Text(_t('Taken', 'أخذتها'))),
                  ButtonSegment(
                      value: false, label: Text(_t('Skipped', 'تخطيتها'))),
                ],
                selected: {taken},
                onSelectionChanged: (v) => setDialog(() => taken = v.first),
              ),
              const SizedBox(height: 12),
              TextField(
                  controller: note,
                  decoration:
                      InputDecoration(labelText: _t('Note', 'ملاحظة'))),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(_t('Cancel', 'إلغاء'))),
            FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(_t('Save', 'حفظ'))),
          ],
        ),
      ),
    );
    if (ok == true) {
      final entries = [...widget.state.entries];
      entries[index] = LogEntry(
        date: entry.date,
        note: note.text.trim(),
        values: {
          ...entry.values,
          'medicine': name.text.trim(),
          'taken': taken ? 1 : 0,
          'missed': taken ? 0 : 1,
        },
      );
      await widget.state.replaceEntries(entries);
      if (mounted) setState(() {});
    }
    name.dispose();
    note.dispose();
  }

  Future<void> _deleteEntry(int index) async {
    final entry = widget.state.entries[index];
    final name = entry.values['medicine'] as String? ?? '';
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_t('Delete this record?', 'حذف هذا التسجيل؟')),
        content: Text(name),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(_t('Cancel', 'إلغاء'))),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(_t('Delete', 'حذف'))),
        ],
      ),
    );
    if (ok != true) return;
    await widget.state.removeEntry(index);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final now = clock.now();
    final summary = buildAdherence(
        medicines: widget.store.activeItems,
        entries: widget.state.entries,
        now: now,
        days: 30);
    final share = summary.takenShare;
    final first = DateTime(now.year, now.month, 1);
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final leading = first.weekday - 1;
    final takenDays = <int>{};
    final skippedDays = <int>{};
    for (final e in widget.state.entries) {
      if (e.date.year != now.year || e.date.month != now.month) continue;
      if (((e.values['taken'] as num?)?.toInt() ?? 0) > 0) {
        takenDays.add(e.date.day);
      }
      if (((e.values['missed'] as num?)?.toInt() ?? 0) > 0) {
        skippedDays.add(e.date.day);
      }
    }
    final entries = widget.state.entries.asMap().entries.where((item) {
      final q = _query.trim().toLowerCase();
      final name =
          (item.value.values['medicine'] as String? ?? '').toLowerCase();
      return q.isEmpty || name.contains(q);
    }).toList();

    return Scaffold(
      appBar: AppBar(title: Text(_t('History', 'السجل'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          MedicineArt(colorIndex: 1, height: 116),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Text('${_streak()}',
                            style: const TextStyle(
                                fontSize: 34, fontWeight: FontWeight.w900)),
                        Text(_t('day streak', 'أيام متتالية')),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Text(
                            share == null
                                ? '—'
                                : '${(share * 100).round()}%',
                            style: const TextStyle(
                                fontSize: 34, fontWeight: FontWeight.w900)),
                        Text(_t('taken in 30 days', 'أُخذت خلال 30 يومًا')),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_t('This month', 'هذا الشهر'),
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  Text(_t('Green means taken. Red means skipped.',
                      'الأخضر يعني أُخذت. الأحمر يعني تُركت.')),
                  const SizedBox(height: 14),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: leading + daysInMonth,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 7,
                            mainAxisSpacing: 6,
                            crossAxisSpacing: 6),
                    itemBuilder: (context, i) {
                      if (i < leading) return const SizedBox.shrink();
                      final day = i - leading + 1;
                      final color = takenDays.contains(day)
                          ? const Color(0xFF147A66)
                          : skippedDays.contains(day)
                              ? const Color(0xFFDC2626)
                              : Theme.of(context)
                                  .colorScheme
                                  .surfaceContainerHighest;
                      final has = takenDays.contains(day) ||
                          skippedDays.contains(day);
                      return Container(
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                            color: color, shape: BoxShape.circle),
                        child: Text('$day',
                            style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: has ? Colors.white : null)),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          NativeAdCard(lang: _ar ? 'ar' : 'en'),
          TextField(
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              labelText: _t('Search history', 'ابحث في السجل'),
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
          const SizedBox(height: 12),
          if (entries.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                    _t('Nothing recorded yet. When you take or skip a dose, it appears here.',
                        'لا يوجد تسجيل بعد. عندما تأخذ جرعة أو تتخطاها، تظهر هنا.'),
                    style: const TextStyle(fontSize: 17, height: 1.45)),
              ),
            ),
          for (final item in entries)
            Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: Icon(
                  ((item.value.values['taken'] as num?)?.toInt() ?? 0) > 0
                      ? Icons.check_circle
                      : Icons.cancel_outlined,
                  color:
                      ((item.value.values['taken'] as num?)?.toInt() ?? 0) > 0
                          ? const Color(0xFF147A66)
                          : const Color(0xFFDC2626),
                  size: 30,
                ),
                title: Text(
                    item.value.values['medicine'] as String? ??
                        _t('Medicine', 'دواء'),
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(
                    '${item.value.date.year}-${item.value.date.month.toString().padLeft(2, '0')}-${item.value.date.day.toString().padLeft(2, '0')} ${item.value.date.hour.toString().padLeft(2, '0')}:${item.value.date.minute.toString().padLeft(2, '0')}${item.value.note.isEmpty ? '' : '\n${item.value.note}'}'),
                trailing: Wrap(
                  children: [
                    TextButton(
                        onPressed: () => _editEntry(item.key),
                        child: Text(_t('Edit', 'تعديل'))),
                    TextButton(
                        onPressed: () => _deleteEntry(item.key),
                        child: Text(_t('Delete', 'حذف'))),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
