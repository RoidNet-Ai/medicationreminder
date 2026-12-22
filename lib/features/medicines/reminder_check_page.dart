import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/l10n/digits.dart';
import '../medicines/medicine_store.dart';
import '../medicines/reminders.dart';
import 'package:clock/clock.dart';

/// Proof, on this phone, that a dose reminder is actually set and actually
/// arrives.
///
/// Every other screen in this app can only say what it asked the operating
/// system to do. This one reads back what the system is holding, and then sends
/// one real reminder a minute from now so the person can see it arrive. A
/// medication app whose alarms have never been seen to fire is a promise, not a
/// feature; this page is how the promise gets checked.
class ReminderCheckPage extends StatefulWidget {
  const ReminderCheckPage({super.key, required this.store, required this.arabic});

  final MedicineStore store;
  final bool arabic;

  @override
  State<ReminderCheckPage> createState() => _ReminderCheckPageState();
}

class _ReminderCheckPageState extends State<ReminderCheckPage> {
  static const _resultKey = 'reminder_test_result';

  final ReminderService _reminders = ReminderService.instance;

  bool _loading = true;
  bool? _allowed;
  List<ScheduledAlarm> _alarms = const [];
  String _result = '';
  bool _testSent = false;
  DateTime? _testAt;

  bool get _ar => widget.arabic;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final allowed = await _reminders.notificationsAllowed();
    final alarms = await _reminders.scheduled();
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _allowed = allowed;
      _alarms = alarms;
      _result = prefs.getString(_resultKey) ?? '';
      _loading = false;
    });
  }

  Future<void> _sendTest() async {
    final ok = await _reminders.sendTest(
      const Duration(minutes: 1),
      arabic: _ar,
    );
    if (!mounted) return;
    setState(() {
      _testSent = ok;
      _testAt = clock.now().add(const Duration(minutes: 1));
    });
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(_ar
            ? 'لم يتم إرسال الإشعار التجريبي. الإذن بالإشعارات مغلق لهذا التطبيق.'
            : 'The test reminder was not scheduled. Notifications are not allowed for this app.'),
      ));
    }
  }

  Future<void> _record({required bool arrived}) async {
    final now = clock.now();
    final value = '${arrived ? 'arrived' : 'missing'}|${now.toIso8601String()}';
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_resultKey, value);
    if (!mounted) return;
    setState(() {
      _result = value;
      _testSent = false;
    });
  }

  String get _resultText {
    if (_result.isEmpty) return _ar ? 'لم يُجرَّ فحص بعد' : 'Not tested yet';
    final parts = _result.split('|');
    final when = parts.length > 1 ? DateTime.tryParse(parts[1]) : null;
    final stamp = when == null
        ? ''
        : '${readableDate(when, _ar ? 'ar' : 'en')} ${formatClock(when.hour, when.minute)}';
    final arrived = parts.first == 'arrived';
    if (_ar) {
      return arrived ? 'وصل الإشعار التجريبي · $stamp' : 'لم يصل الإشعار التجريبي · $stamp';
    }
    return arrived
        ? 'The test reminder arrived · $stamp'
        : 'The test reminder did not arrive · $stamp';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(_ar ? 'فحص التذكيرات' : 'Reminder check', maxLines: 2, overflow: TextOverflow.ellipsis)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          Text(
            _ar
                ? 'هذه الشاشة لا تعِدك بشيء: تقرأ ما احتفظ به هاتفك فعلاً، ثم ترسل إشعاراً واحداً لتتأكد بعينك.'
                : 'This screen promises nothing: it reads back what your phone is actually holding, then sends one reminder so you can see it arrive yourself.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 14),
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          else ...[
            _CheckTile(
              icon: Icons.notifications_active_outlined,
              label: _ar ? 'الإذن بالإشعارات' : 'Notification permission',
              value: switch (_allowed) {
                true => _ar ? 'مسموح' : 'Allowed',
                false => _ar ? 'ممنوع في إعدادات الهاتف' : 'Blocked in phone settings',
                null => _ar ? 'لا يمكن قراءته' : 'Cannot be read',
              },
              tone: _allowed == true
                  ? scheme.primary
                  : _allowed == false
                      ? scheme.error
                      : scheme.outline,
            ),
            _CheckTile(
              icon: Icons.alarm_on_outlined,
              label: _ar ? 'منبهات محفوظة في الهاتف' : 'Alarms the phone holds',
              value: _reminders.on
                  ? (_ar
                      ? '${lat(_alarms.length)} منبهاً'
                      : '${lat(_alarms.length)} ${_alarms.length == 1 ? 'alarm' : 'alarms'}')
                  : (_ar
                      ? 'التذكير مطفأ، فلا منبهات'
                      : 'Reminders are off, so no alarms are set'),
              tone: !_reminders.on
                  ? scheme.outline
                  : _alarms.isEmpty
                      ? scheme.error
                      : scheme.primary,
            ),
            _CheckTile(
              icon: Icons.public_outlined,
              label: _ar ? 'المنطقة الزمنية' : 'Time zone',
              value: _reminders.zoneKnown
                  ? (_ar ? 'مقروءة من الهاتف' : 'Read from the phone')
                  : (_ar ? 'غير معروفة، يُستخدم فرق التوقيت' : 'Unknown, the offset is used'),
              tone: _reminders.zoneKnown ? scheme.primary : scheme.outline,
            ),
            _CheckTile(
              icon: Icons.history,
              label: _ar ? 'آخر فحص' : 'Last check',
              value: _resultText,
              tone: _result.startsWith('arrived')
                  ? scheme.primary
                  : _result.startsWith('missing')
                      ? scheme.error
                      : scheme.outline,
            ),
            if (_alarms.isNotEmpty) ...[
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _ar ? 'المواعيد المحفوظة' : 'Scheduled times',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: 6),
                      for (final alarm in _alarms.take(12))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 3),
                          child: Text(
                            alarm.title,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                      if (_alarms.length > 12)
                        Text(
                          _ar
                              ? 'و${lat(_alarms.length - 12)} أخرى'
                              : 'and ${lat(_alarms.length - 12)} more',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _sendTest,
              icon: const Icon(Icons.notifications_active_outlined),
              label: Text(_ar
                  ? 'أرسل إشعاراً تجريبياً بعد دقيقة'
                  : 'Send a test reminder in one minute'),
            ),
            if (_testSent && _testAt != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: scheme.tertiaryContainer.withValues(alpha: 0.5),
                ),
                child: Text(
                  _ar
                      ? 'سُلّم الإشعار للهاتف ليصل نحو الساعة ${lat(formatClock(_testAt!.hour, _testAt!.minute))}. أغلق التطبيق وانتظر، ثم ارجع وأجب بصدق.'
                      : 'Handed to the phone to arrive around ${lat(formatClock(_testAt!.hour, _testAt!.minute))}. Close the app and wait, then come back and answer honestly.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.tonal(
                      onPressed: () => _record(arrived: true),
                      child: Text(_ar ? 'وصل' : 'It arrived'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _record(arrived: false),
                      child: Text(_ar ? 'لم يصل' : 'It did not'),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 18),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _ar ? 'إن لم يصل الإشعار' : 'If the reminder does not arrive',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _ar
                          ? '1. تأكد أن الإذن مسموح من هذه الشاشة.\n'
                              '2. افتح إعدادات الهاتف، ثم البطارية، ثم هذا التطبيق، واختر «غير مقيّد» أو اسمح بالنشاط في الخلفية. كثير من الهواتف توقف التذكيرات بعد ساعات من إغلاق التطبيق.\n'
                              '3. أطفئ وضع «عدم الإزعاج» إن كان مفعّلاً.\n'
                              '4. أعد الفحص. إن بقي الإشعار لا يصل، فهذه مشكلة في الهاتف لا في الموعد الذي وضعته.'
                          : '1. Check that the permission above says Allowed.\n'
                              '2. Open the phone settings, then Battery, then this app, and set it to Unrestricted or allow background activity. Many phones stop reminders a few hours after an app is closed.\n'
                              '3. Turn off Do Not Disturb if it is on.\n'
                              '4. Run the check again. If it still does not arrive, the phone is holding it back, not the time you set.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.5),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _ar ? 'بعد إعادة تشغيل الهاتف' : 'After a phone restart',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _ar
                          ? 'التطبيق يطلب من أندرويد إعادة جدولة المنبهات بعد كل تشغيل. والدليل الوحيد هو التجربة: أعد تشغيل الهاتف، ثم افتح هذه الشاشة. إن ظلّ عدد المنبهات كما هو، فقد عادت.'
                          : 'The app asks Android to restore the alarms after every restart. The only proof is to try it: restart the phone, then open this screen. If the alarm count is still the same, they came back.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.5),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CheckTile extends StatelessWidget {
  const _CheckTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.tone,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(icon, color: tone),
        title: Text(label, maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: Text(value, maxLines: 2, overflow: TextOverflow.ellipsis),
      ),
    );
  }
}
