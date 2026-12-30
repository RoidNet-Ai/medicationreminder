import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/medicine_art.dart';
import 'medicine_store.dart';

/// Add or edit one medicine, one question per page.
class MedicineWizard extends StatefulWidget {
  const MedicineWizard({
    super.key,
    required this.store,
    required this.arabic,
    this.existing,
  });
  final MedicineStore store;
  final bool arabic;
  final Medicine? existing;

  @override
  State<MedicineWizard> createState() => _MedicineWizardState();
}

class _MedicineWizardState extends State<MedicineWizard> {
  int _step = 0;
  late String _profileId;
  late final TextEditingController _name;
  late final TextEditingController _dose;
  late final TextEditingController _rule;
  late final TextEditingController _notes;
  late final TextEditingController _stock;
  late final TextEditingController _refill;
  late String _form;
  late int _color;
  late ScheduleKind _schedule;
  late List<String> _times;
  late Set<int> _weekdays;
  late int _interval;
  DateTime? _expiry;

  bool get _ar => widget.arabic;
  String _t(String en, String ar) => _ar ? ar : en;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _profileId = e?.profileId ?? widget.store.selectedProfileId;
    _name = TextEditingController(text: e?.name ?? '');
    _dose = TextEditingController(text: e?.doseText ?? '');
    _rule = TextEditingController(text: e?.rule ?? '');
    _notes = TextEditingController(text: e?.notes ?? '');
    _stock = TextEditingController(text: e?.stock?.toString() ?? '');
    _refill = TextEditingController(text: e?.refillAt?.toString() ?? '');
    _form = e?.form ?? 'tablet';
    _color = e?.colorIndex ?? 0;
    _schedule = e?.schedule ?? ScheduleKind.daily;
    _times = [...e?.times ?? const ['08:00']];
    _weekdays = {...e?.weekdays ?? const [1, 2, 3, 4, 5, 6, 7]};
    _interval = e?.intervalHours ?? 8;
    _expiry = DateTime.tryParse(e?.expiry ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _dose.dispose();
    _rule.dispose();
    _notes.dispose();
    _stock.dispose();
    _refill.dispose();
    super.dispose();
  }

  bool get _canNext {
    if (_step == 1) return _name.text.trim().isNotEmpty;
    if (_step == 4 && _schedule == ScheduleKind.weekdays) {
      return _weekdays.isNotEmpty;
    }
    if (_step == 5 && _schedule != ScheduleKind.asNeeded) {
      return _times.isNotEmpty;
    }
    return true;
  }

  Future<void> _save() async {
    final medicine = Medicine(
      id: widget.existing?.stableId ?? '',
      profileId: _profileId,
      name: _name.text.trim(),
      doseText: _dose.text.trim(),
      form: _form,
      colorIndex: _color,
      schedule: _schedule,
      times: _schedule == ScheduleKind.asNeeded ? const [] : _times,
      weekdays: _weekdays.toList()..sort(),
      intervalHours: _interval,
      stock: int.tryParse(_stock.text.trim()),
      refillAt: int.tryParse(_refill.text.trim()),
      expiry: _expiry == null
          ? null
          : '${_expiry!.year.toString().padLeft(4, '0')}-${_expiry!.month.toString().padLeft(2, '0')}-${_expiry!.day.toString().padLeft(2, '0')}',
      rule: _rule.text.trim(),
      notes: _notes.text.trim(),
      archived: widget.existing?.archived ?? false,
    );
    await widget.store.upsert(medicine);
    if (mounted) Navigator.of(context).pop(medicine);
  }

  Widget _choice({
    required String title,
    String? subtitle,
    required bool selected,
    required VoidCallback onTap,
    IconData? icon,
    Color? color,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        color: selected
            ? Theme.of(context).colorScheme.primaryContainer
            : null,
        child: ListTile(
          minTileHeight: 64,
          leading: icon == null
              ? null
              : Icon(icon, color: color, size: 30),
          title: Text(title,
              style:
                  const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
          subtitle: subtitle == null ? null : Text(subtitle),
          trailing: selected ? const Icon(Icons.check_circle) : null,
          onTap: onTap,
        ),
      ),
    );
  }

  Widget _page(String question, String help, List<Widget> children) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: [
        MedicineArt(colorIndex: _color, height: 132),
        const SizedBox(height: 22),
        Text(question,
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        Text(help, style: const TextStyle(fontSize: 17, height: 1.45)),
        const SizedBox(height: 22),
        ...children,
      ],
    );
  }

  Widget _body() {
    switch (_step) {
      case 0:
        return _page(
          _t('Who is this medicine for?', 'لمن هذا الدواء؟'),
          _t('Choose one person. You can add another person from the medicines page.',
              'اختر شخصًا واحدًا. يمكنك إضافة شخص آخر من صفحة الأدوية.'),
          [
            for (final p in widget.store.profiles)
              _choice(
                title: p.name.isEmpty ? _t('Me', 'أنا') : p.name,
                selected: _profileId == p.id,
                icon: Icons.person_outline,
                color: medicineColor(p.colorIndex),
                onTap: () => setState(() => _profileId = p.id),
              ),
          ],
        );
      case 1:
        return _page(
          _t('What is the medicine name?', 'ما اسم الدواء؟'),
          _t('Write it as it appears on the box.',
              'اكتبه كما هو مكتوب على العلبة.'),
          [
            TextField(
              controller: _name,
              autofocus: true,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
              decoration: InputDecoration(
                  labelText: _t('Medicine name', 'اسم الدواء')),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _dose,
              style: const TextStyle(fontSize: 20),
              decoration: InputDecoration(
                labelText: _t('Strength or amount (optional)',
                    'التركيز أو الكمية (اختياري)'),
                hintText: '500 mg',
              ),
            ),
          ],
        );
      case 2:
        final forms = <(String, String, String, IconData)>[
          ('tablet', 'Tablet', 'قرص', Icons.medication_outlined),
          ('capsule', 'Capsule', 'كبسولة', Icons.medication),
          ('syrup', 'Syrup', 'شراب', Icons.local_drink_outlined),
          ('drops', 'Drops', 'قطرات', Icons.water_drop_outlined),
          ('inhaler', 'Inhaler', 'بخاخ', Icons.air),
          ('injection', 'Injection', 'حقنة', Icons.vaccines_outlined),
          ('cream', 'Cream', 'كريم', Icons.spa_outlined),
          ('other', 'Other', 'غير ذلك', Icons.more_horiz),
        ];
        return _page(
          _t('What form is it?', 'ما شكل الدواء؟'),
          _t('Then choose a color. The color helps you find it quickly.',
              'ثم اختر لونًا. يساعدك اللون على إيجاده بسرعة.'),
          [
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final f in forms)
                  ChoiceChip(
                    avatar: Icon(f.$4, size: 20),
                    label: Text(_t(f.$2, f.$3),
                        style: const TextStyle(fontSize: 17)),
                    selected: _form == f.$1,
                    onSelected: (_) => setState(() => _form = f.$1),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (var i = 0; i < medicineColors.length; i++)
                  InkWell(
                    onTap: () => setState(() => _color = i),
                    borderRadius: BorderRadius.circular(30),
                    child: Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        color: medicineColors[i],
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: _color == i
                                ? Theme.of(context).colorScheme.onSurface
                                : Colors.transparent,
                            width: 4),
                      ),
                      child: _color == i
                          ? const Icon(Icons.check, color: Colors.white)
                          : null,
                    ),
                  ),
              ],
            ),
          ],
        );
      case 3:
        return _page(
          _t('How often?', 'كل كم؟'),
          _t('Choose the plan your doctor or pharmacist gave you.',
              'اختر الخطة التي أعطاك إياها الطبيب أو الصيدلي.'),
          [
            _choice(
                title: _t('Every day', 'كل يوم'),
                selected: _schedule == ScheduleKind.daily,
                icon: Icons.today_outlined,
                onTap: () => setState(() => _schedule = ScheduleKind.daily)),
            _choice(
                title: _t('On chosen days', 'في أيام محددة'),
                selected: _schedule == ScheduleKind.weekdays,
                icon: Icons.calendar_month_outlined,
                onTap: () =>
                    setState(() => _schedule = ScheduleKind.weekdays)),
            _choice(
                title: _t('Every few hours', 'كل بضع ساعات'),
                selected: _schedule == ScheduleKind.interval,
                icon: Icons.schedule,
                onTap: () =>
                    setState(() => _schedule = ScheduleKind.interval)),
            _choice(
                title: _t('Only when needed', 'عند الحاجة فقط'),
                subtitle: _t('No reminder. You log it when you take it.',
                    'بلا تذكير. تسجّله عندما تأخذه.'),
                selected: _schedule == ScheduleKind.asNeeded,
                icon: Icons.touch_app_outlined,
                onTap: () =>
                    setState(() => _schedule = ScheduleKind.asNeeded)),
          ],
        );
      case 4:
        if (_schedule == ScheduleKind.weekdays) {
          final days = _ar
              ? ['الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد']
              : ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
          return _page(
            _t('Which days?', 'في أي أيام؟'),
            _t('Tap each day you need.', 'اضغط كل يوم تحتاجه.'),
            [
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (var i = 1; i <= 7; i++)
                    FilterChip(
                      label: Text(days[i - 1],
                          style: const TextStyle(fontSize: 17)),
                      selected: _weekdays.contains(i),
                      onSelected: (v) => setState(
                          () => v ? _weekdays.add(i) : _weekdays.remove(i)),
                    ),
                ],
              ),
            ],
          );
        }
        if (_schedule == ScheduleKind.interval) {
          return _page(
            _t('Every how many hours?', 'كل كم ساعة؟'),
            _t('The first time is on the next page.',
                'الوقت الأول في الصفحة التالية.'),
            [
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final h in [4, 6, 8, 12, 24])
                    ChoiceChip(
                      label: Text(_ar ? 'كل $h ساعة' : 'Every $h hours',
                          style: const TextStyle(fontSize: 18)),
                      selected: _interval == h,
                      onSelected: (_) => setState(() => _interval = h),
                    ),
                ],
              ),
            ],
          );
        }
        return _page(
          _t('Good. Now the times.', 'حسنًا. الآن المواعيد.'),
          _schedule == ScheduleKind.asNeeded
              ? _t('This medicine has no fixed time.',
                  'ليس لهذا الدواء وقت ثابت.')
              : _t('You will choose the dose times next.',
                  'ستختار مواعيد الجرعات الآن.'),
          const [],
        );
      case 5:
        return _page(
          _schedule == ScheduleKind.interval
              ? _t('What is the first time?', 'ما الوقت الأول؟')
              : _t('At what times?', 'في أي أوقات؟'),
          _schedule == ScheduleKind.asNeeded
              ? _t('No time is needed.', 'لا حاجة إلى وقت.')
              : _t('The phone will remind you at each time.',
                  'سيذكّرك الهاتف في كل وقت.'),
          [
            if (_schedule != ScheduleKind.asNeeded) ...[
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final time in _times)
                    InputChip(
                      label: Text(time,
                          style: const TextStyle(
                              fontSize: 20, fontWeight: FontWeight.w700)),
                      onDeleted: () => setState(() => _times.remove(time)),
                    ),
                  ActionChip(
                    avatar: const Icon(Icons.add_alarm),
                    label: Text(_t('Add a time', 'أضف وقتًا'),
                        style: const TextStyle(fontSize: 17)),
                    onPressed: () async {
                      final picked = await showTimePicker(
                          context: context,
                          initialTime: const TimeOfDay(hour: 8, minute: 0));
                      if (picked == null) return;
                      final text = formatClock(picked.hour, picked.minute);
                      setState(() {
                        if (_schedule == ScheduleKind.interval) {
                          _times = [text];
                        } else if (!_times.contains(text)) {
                          _times.add(text);
                          _times.sort();
                        }
                      });
                    },
                  ),
                ],
              ),
            ],
          ],
        );
      case 6:
        return _page(
          _t('How much is left?', 'كم بقي لديك؟'),
          _t('Optional. The app can warn you before it runs out.',
              'اختياري. يمكن للتطبيق تنبيهك قبل أن ينتهي.'),
          [
            TextField(
              controller: _stock,
              keyboardType: TextInputType.number,
              style: const TextStyle(fontSize: 20),
              decoration: InputDecoration(
                  labelText: _t('Units left (optional)', 'الكمية المتبقية (اختياري)')),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _refill,
              keyboardType: TextInputType.number,
              style: const TextStyle(fontSize: 20),
              decoration: InputDecoration(
                  labelText: _t('Warn me at (optional)', 'نبّهني عند (اختياري)')),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              icon: const Icon(Icons.event_outlined),
              label: Text(_expiry == null
                  ? _t('Add expiry date (optional)', 'أضف تاريخ الانتهاء (اختياري)')
                  : '${_expiry!.year}-${_expiry!.month.toString().padLeft(2, '0')}-${_expiry!.day.toString().padLeft(2, '0')}'),
              onPressed: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _expiry ?? clock.now(),
                  firstDate: clock.now().subtract(const Duration(days: 365)),
                  lastDate: clock.now().add(const Duration(days: 3650)),
                );
                if (picked != null) setState(() => _expiry = picked);
              },
            ),
          ],
        );
      case 7:
        return _page(
          _t('What if a dose is late?', 'ماذا لو تأخرت جرعة؟'),
          _t('Write only what your doctor or pharmacist told you for this medicine. The app does not decide this.',
              'اكتب فقط ما قاله لك الطبيب أو الصيدلي عن هذا الدواء. التطبيق لا يقرر ذلك.'),
          [
            TextField(
              controller: _rule,
              minLines: 3,
              maxLines: 5,
              style: const TextStyle(fontSize: 19),
              decoration: InputDecoration(
                  labelText: _t('Your rule (optional)', 'قاعدتك (اختياري)')),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _notes,
              minLines: 2,
              maxLines: 4,
              style: const TextStyle(fontSize: 19),
              decoration: InputDecoration(
                  labelText: _t('Notes (optional)', 'ملاحظات (اختياري)')),
            ),
          ],
        );
      default:
        return _page(
          _t('Is this right?', 'هل هذا صحيح؟'),
          _t('You can edit or delete it later.', 'يمكنك تعديله أو حذفه لاحقًا.'),
          [
            Card(
              child: ListTile(
                leading: CapsuleMark(colorIndex: _color, form: _form),
                title: Text(
                    _dose.text.trim().isEmpty
                        ? _name.text.trim()
                        : '${_name.text.trim()} · ${_dose.text.trim()}',
                    style: const TextStyle(
                        fontSize: 21, fontWeight: FontWeight.w800)),
                subtitle: Text(_schedule == ScheduleKind.asNeeded
                    ? _t('Only when needed', 'عند الحاجة فقط')
                    : _times.join('  ·  ')),
              ),
            ),
          ],
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    const total = 9;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existing == null
            ? _t('Add a medicine', 'أضف دواءً')
            : _t('Edit medicine', 'عدّل الدواء')),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: LinearProgressIndicator(
                value: (_step + 1) / total, minHeight: 8),
          ),
          Expanded(child: _body()),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: Row(
                children: [
                  if (_step > 0)
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => setState(() => _step--),
                        child: Text(_t('Back', 'رجوع')),
                      ),
                    ),
                  if (_step > 0) const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: FilledButton(
                      onPressed: !_canNext
                          ? null
                          : () {
                              if (_step == total - 1) {
                                _save();
                              } else {
                                setState(() => _step++);
                              }
                            },
                      child: Text(_step == total - 1
                          ? _t('Save medicine', 'احفظ الدواء')
                          : _t('Next', 'التالي')),
                    ),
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
