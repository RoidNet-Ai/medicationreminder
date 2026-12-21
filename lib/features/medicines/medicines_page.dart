import 'package:material_ui/material_ui.dart';

import 'medicine_store.dart';
import 'reminder_check_page.dart';
import 'reminders.dart';

/// The medicine list: the rule that applies when a dose is late, and the clock
/// times the phone should remind him at. The point of the first field is the
/// moment a dose is late; the point of the second is that the dose arrives
/// without him having to remember to look.
class MedicinesPage extends StatefulWidget {
  const MedicinesPage({super.key, required this.store, required this.arabic});

  final MedicineStore store;
  final bool arabic;

  @override
  State<MedicinesPage> createState() => _MedicinesPageState();
}

class _MedicinesPageState extends State<MedicinesPage> {
  final ReminderService _reminders = ReminderService.instance;
  bool _busy = false;

  bool get _ar => widget.arabic;

  @override
  void initState() {
    super.initState();
    _reminders.start().then((_) {
      if (mounted) setState(() {});
    });
  }

  Future<void> _edit({Medicine? existing}) async {
    final nameController = TextEditingController(text: existing?.name ?? '');
    final ruleController = TextEditingController(text: existing?.rule ?? '');
    final times = <String>[...existing?.times ?? const <String>[]];
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(existing == null
              ? (_ar ? 'أضف دواءً' : 'Add a medicine')
              : (_ar ? 'عدّل الدواء' : 'Edit the medicine')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameController,
                  decoration: InputDecoration(
                    labelText: _ar
                        ? 'اسم الدواء كما على العلبة'
                        : 'Name as it is on the box',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: ruleController,
                  minLines: 2,
                  maxLines: 4,
                  decoration: InputDecoration(
                    labelText: _ar ? 'قاعدة الجرعة الفائتة' : 'The missed-dose rule',
                    helperText: _ar
                        ? 'من الصيدلي أو الطبيب، لهذا الدواء تحديداً'
                        : 'From your pharmacist or prescriber, for this medicine',
                    helperMaxLines: 2,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  _ar ? 'مواعيد الجرعات' : 'Dose times',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  _ar
                      ? 'الوقت الذي يذكّرك فيه الهاتف بهذا الدواء.'
                      : 'The times the phone should remind you about this medicine.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final time in times)
                      InputChip(
                        label: Text(time),
                        onDeleted: () => setDialogState(() => times.remove(time)),
                      ),
                    ActionChip(
                      avatar: const Icon(Icons.add_alarm, size: 18),
                      label: Text(_ar ? 'أضف وقتاً' : 'Add a time'),
                      onPressed: () async {
                        final picked = await showTimePicker(
                          context: context,
                          initialTime: const TimeOfDay(hour: 8, minute: 0),
                        );
                        if (picked == null) return;
                        final text = formatClock(picked.hour, picked.minute);
                        setDialogState(() {
                          if (!times.contains(text)) times.add(text);
                          times.sort();
                        });
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(_ar ? 'إلغاء' : 'Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(_ar ? 'احفظ' : 'Save'),
            ),
          ],
        ),
      ),
    );
    if (saved == true) {
      await widget.store.save(
        nameController.text,
        ruleController.text,
        times: times,
      );
      await _reminders.sync(widget.store.items, arabic: _ar);
      if (mounted) setState(() {});
    }
    nameController.dispose();
    ruleController.dispose();
  }

  Future<void> _remove(Medicine medicine) async {
    await widget.store.remove(medicine.name);
    await _reminders.sync(widget.store.items, arabic: _ar);
    if (mounted) setState(() {});
  }

  Future<void> _toggle(bool value) async {
    if (_busy) return;
    setState(() => _busy = true);
    if (!value) {
      await _reminders.disable();
    } else if (!widget.store.hasTimes) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(_ar
              ? 'ضع وقتاً على دواء أولاً، ثم شغّل التذكير.'
              : 'Set a time on a medicine first, then turn reminders on.'),
        ));
      }
    } else {
      final ok = await _reminders.enable(widget.store.items, arabic: _ar);
      if (!ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(_ar
              ? 'الإذن بالإشعارات مغلق. افتح إعدادات الهاتف واسمح بإشعارات هذا التطبيق.'
              : 'Notifications are not allowed. Open the phone\'s settings and allow notifications for this app.'),
        ));
      }
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final items = widget.store.items;
    final remindersOn = _reminders.on;

    return Scaffold(
      appBar: AppBar(
        title: Text(_ar ? 'أدويتي' : 'My medicines', maxLines: 2, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: _ar ? 'فحص التذكيرات' : 'Reminder check',
            icon: const Icon(Icons.alarm_on_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ReminderCheckPage(
                  store: widget.store,
                  arabic: _ar,
                ),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          Text(
            _ar
                ? 'لكل دواء قاعدة مختلفة عند تأخر الجرعة. اكتب قاعدة هذا الدواء هنا ليقرأها التطبيق في اللحظة التي تتأخر فيها الجرعة.'
                : 'Each medicine has its own rule when a dose is late. Write this one here and the app reads it back at the moment the dose is late.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => _edit(),
            icon: const Icon(Icons.add),
            label: Text(_ar ? 'أضف دواءً' : 'Add a medicine'),
          ),
          const SizedBox(height: 12),
          Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Column(
              children: [
                SwitchListTile(
                  value: remindersOn,
                  onChanged: _busy ? null : _toggle,
                  title: Text(_ar ? 'تذكير الجرعات' : 'Dose reminders', maxLines: 2, overflow: TextOverflow.ellipsis),
                  subtitle: Text(_ar
                      ? 'إشعار من الهاتف في كل وقت تختاره، يعمل والتطبيق مغلق وبعد إعادة التشغيل.'
                      : 'A notification from the phone at every time you set, with the app closed and after a restart.'),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.schedule, size: 16, color: scheme.outline),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _ar
                              ? 'الوقت تقريبي: قد يصل الإشعار بعد الموعد بدقائق قليلة، لأن الهاتف يجمع التذكيرات لتوفير البطارية.'
                              : 'The time is approximate: a notification can arrive a few minutes after the time you set, because the phone groups reminders to save battery.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.lock_outline, size: 16, color: scheme.outline),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _ar
                              ? 'لا تنبيه لأحد من أهلك: هذا التطبيق لا يرسل شيئاً إلى أي جهاز آخر، ولا يوجد له خادم. الإشعارات تبقى على هاتفك.'
                              : 'No caregiver alert: this app sends nothing to anyone else and has no server. The reminders stay on your phone.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (items.isEmpty)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
              ),
              child: Text(
                _ar
                    ? 'لا توجد أدوية بعد. أضف أول دواء وقاعدته ومواعيده، فيظهر دوره في السجل ومعه قاعدته، ويذكّرك الهاتف به.'
                    : 'No medicines yet. Add the first one with its rule and its times: its row in the rail will carry the rule, and the phone will remind you.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          for (final medicine in items)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            medicine.name,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        TextButton(
                          onPressed: () => _edit(existing: medicine),
                          child: Text(_ar ? 'عدّل' : 'Edit'),
                        ),
                        TextButton(
                          onPressed: () => _remove(medicine),
                          child: Text(_ar ? 'احذف' : 'Remove'),
                        ),
                      ],
                    ),
                    Wrap(
                      spacing: 6,
                      runSpacing: 2,
                      children: [
                        if (medicine.times.isEmpty)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              _ar
                                  ? 'لا مواعيد بعد، فلا تذكير لهذا الدواء'
                                  : 'No times yet, so no reminder for this one',
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: scheme.outline,
                                  ),
                            ),
                          )
                        else
                          for (final time in medicine.times)
                            Chip(
                              label: Text(time),
                              visualDensity: VisualDensity.compact,
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                            ),
                      ],
                    ),
                    Text(
                      medicine.rule.isEmpty
                          ? (_ar
                              ? 'لا قاعدة مكتوبة لهذا الدواء بعد'
                              : 'No rule written for this medicine yet')
                          : medicine.rule,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
