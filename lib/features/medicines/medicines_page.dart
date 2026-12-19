import 'package:material_ui/material_ui.dart';

import 'medicine_store.dart';

/// The medicine list and the rule that applies when a dose is late. The point
/// of the screen is the second field: at the moment a dose is late, the app can
/// say what this particular medicine's rule is instead of a general one.
class MedicinesPage extends StatefulWidget {
  const MedicinesPage({super.key, required this.store, required this.arabic});

  final MedicineStore store;
  final bool arabic;

  @override
  State<MedicinesPage> createState() => _MedicinesPageState();
}

class _MedicinesPageState extends State<MedicinesPage> {
  bool get _ar => widget.arabic;

  Future<void> _edit({Medicine? existing}) async {
    final nameController = TextEditingController(text: existing?.name ?? '');
    final ruleController = TextEditingController(text: existing?.rule ?? '');
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(existing == null
            ? (_ar ? 'أضف دواءً' : 'Add a medicine')
            : (_ar ? 'عدّل الدواء' : 'Edit the medicine')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: InputDecoration(
                labelText: _ar ? 'اسم الدواء كما على العلبة' : 'Name as it is on the box',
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
          ],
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
    );
    if (saved == true) {
      await widget.store.save(nameController.text, ruleController.text);
      if (mounted) setState(() {});
    }
    nameController.dispose();
    ruleController.dispose();
  }

  Future<void> _remove(Medicine medicine) async {
    await widget.store.remove(medicine.name);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final items = widget.store.items;

    return Scaffold(
      appBar: AppBar(title: Text(_ar ? 'أدويتي' : 'My medicines')),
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
          if (items.isEmpty)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
              ),
              child: Text(
                _ar
                    ? 'لا توجد أدوية بعد. أضف أول دواء وقاعدته، فيظهر دوره في السجل ومعه قاعدته.'
                    : 'No medicines yet. Add the first one with its rule, and its row in the log will carry the rule.',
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
                    Text(
                      medicine.rule.isEmpty
                          ? (_ar ? 'لا قاعدة مكتوبة لهذا الدواء بعد' : 'No rule written for this medicine yet')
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
