import 'package:material_ui/material_ui.dart';

import '../../core/monetize/billing.dart';
import '../../core/monetize/fullscreen_ads.dart';
import '../../core/monetize/native_ad_card.dart';
import '../../core/monetize/paywall.dart';
import '../../core/monetize/rewarded_ad.dart';
import '../../core/widgets/medicine_art.dart';
import 'medicine_store.dart';
import 'medicine_wizard.dart';
import 'reminder_check_page.dart';
import 'reminders.dart';

class MedicinesPage extends StatefulWidget {
  const MedicinesPage({super.key, required this.store, required this.arabic});
  final MedicineStore store;
  final bool arabic;

  @override
  State<MedicinesPage> createState() => _MedicinesPageState();
}

class _MedicinesPageState extends State<MedicinesPage> {
  final ReminderService _reminders = ReminderService.instance;
  String _query = '';
  String _filter = 'active';
  bool _busy = false;

  bool get _ar => widget.arabic;
  String _t(String en, String ar) => _ar ? ar : en;
  int get _freeLimit => 5 + widget.store.rewardedExtraSlots;

  @override
  void initState() {
    super.initState();
    _reminders.start().then((_) {
      if (mounted) setState(() {});
    });
    RewardedAds.preload();
  }

  Future<void> _sync() =>
      _reminders.sync(widget.store.items, arabic: _ar);

  Future<void> _addOrEdit([Medicine? existing]) async {
    if (existing == null &&
        !Billing.isPro.value &&
        widget.store.activeItems.length >= _freeLimit) {
      await _showLimit();
      return;
    }
    final saved = await Navigator.of(context).push<Medicine>(
      MaterialPageRoute(
        builder: (_) => MedicineWizard(
            store: widget.store, arabic: _ar, existing: existing),
      ),
    );
    if (saved == null) return;
    await _sync();
    if (!mounted) return;
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_t('Medicine saved.', 'تم حفظ الدواء.'))));
    FullscreenAds.maybeShowInterstitial();
  }

  Future<void> _showLimit() async {
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                  _t('You have $_freeLimit medicines in the free plan.',
                      'لديك $_freeLimit أدوية في الخطة المجانية.'),
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              Text(
                  _t('Watch a short ad to add 2 more for 7 days, or get Pro for no limit and no ads.',
                      'شاهد إعلانًا قصيرًا لإضافة دواءين لمدة 7 أيام، أو احصل على النسخة الكاملة بلا حد وبلا إعلانات.'),
                  style: const TextStyle(fontSize: 17, height: 1.45)),
              const SizedBox(height: 18),
              FilledButton.icon(
                icon: const Icon(Icons.play_circle_outline),
                label: Text(_t('Watch ad: +2 medicines',
                    'شاهد إعلانًا: دواءان إضافيان')),
                onPressed: () => Navigator.pop(context, 'rewarded'),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: () => Navigator.pop(context, 'pro'),
                child: Text(_t('See Pro', 'اعرض النسخة الكاملة')),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted) return;
    if (action == 'rewarded') {
      final earned = await RewardedAds.show();
      if (!mounted) return;
      if (earned) {
        await widget.store.grantRewardedSlots();
        if (mounted) setState(() {});
        await _addOrEdit();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(_t('The ad did not finish. Nothing changed.',
                'لم يكتمل الإعلان. لم يتغير شيء.'))));
      }
    } else if (action == 'pro') {
      await showPaywall(context, lang: _ar ? 'ar' : 'en');
      if (mounted) setState(() {});
    }
  }

  Future<void> _confirmDelete(Medicine medicine) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_t('Delete this medicine?', 'حذف هذا الدواء؟')),
        content: Text(_ar
            ? 'سيُحذف «${medicine.name}» من هذا الهاتف.'
            : '"${medicine.name}" will be deleted from this phone.'),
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
    await widget.store.removeById(medicine.stableId);
    await _sync();
    if (mounted) setState(() {});
  }

  Future<void> _addProfile() async {
    // Free covers two people (you and one family member), as the store
    // screenshots promise; Pro removes the limit.
    if (!Billing.isPro.value && widget.store.profiles.length >= 2) {
      await showPaywall(context, lang: _ar ? 'ar' : 'en');
      return;
    }
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_t('Add a person', 'أضف شخصًا')),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration:
              InputDecoration(labelText: _t('Name', 'الاسم')),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(_t('Cancel', 'إلغاء'))),
          FilledButton(
              onPressed: () => Navigator.pop(context, controller.text),
              child: Text(_t('Save', 'حفظ'))),
        ],
      ),
    );
    controller.dispose();
    if (name == null || name.trim().isEmpty) return;
    await widget.store.addProfile(name);
    if (mounted) setState(() {});
  }

  Future<void> _toggleReminders(bool value) async {
    if (_busy) return;
    setState(() => _busy = true);
    if (!value) {
      await _reminders.disable();
    } else if (!widget.store.hasTimes) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(_t('Add a medicine with a time first.',
              'أضف دواءً له وقت أولًا.'))));
    } else {
      final ok = await _reminders.enable(widget.store.items, arabic: _ar);
      if (!ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(_t(
                'Notifications are off. Allow them in phone settings.',
                'الإشعارات متوقفة. اسمح بها من إعدادات الهاتف.'))));
      }
    }
    if (mounted) setState(() => _busy = false);
  }

  String _scheduleText(Medicine m) {
    return switch (m.schedule) {
      ScheduleKind.asNeeded => _t('Only when needed', 'عند الحاجة فقط'),
      ScheduleKind.interval => _ar
          ? 'كل ${m.intervalHours} ساعة · تبدأ ${m.times.isEmpty ? '' : m.times.first}'
          : 'Every ${m.intervalHours} hours · starts ${m.times.isEmpty ? '' : m.times.first}',
      ScheduleKind.weekdays =>
        '${_t('Chosen days', 'أيام محددة')} · ${m.times.join(' · ')}',
      ScheduleKind.daily => '${_t('Every day', 'كل يوم')} · ${m.times.join(' · ')}',
    };
  }

  @override
  Widget build(BuildContext context) {
    final all = widget.store.items.where((m) {
      if (_filter == 'active' && m.archived) return false;
      if (_filter == 'archived' && !m.archived) return false;
      if (_filter == 'low' && !m.lowStock) return false;
      if (m.profileId != widget.store.selectedProfileId) return false;
      final q = _query.trim().toLowerCase();
      return q.isEmpty ||
          m.name.toLowerCase().contains(q) ||
          m.doseText.toLowerCase().contains(q) ||
          m.notes.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(_t('My medicines', 'أدويتي')),
        actions: [
          IconButton(
            tooltip: _t('Reminder check', 'فحص التذكير'),
            icon: const Icon(Icons.alarm_on_outlined),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) =>
                    ReminderCheckPage(store: widget.store, arabic: _ar))),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addOrEdit(),
        icon: const Icon(Icons.add),
        label: Text(_t('Add medicine', 'أضف دواءً')),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        children: [
          const MedicineArt(height: 128),
          const SizedBox(height: 14),
          Text(
              _t('Your medicines, in your words. Edit or delete any of them.',
                  'أدويتك بكلماتك. عدّل أي دواء أو احذفه.'),
              style: const TextStyle(fontSize: 17, height: 1.45)),
          const SizedBox(height: 14),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final p in widget.store.profiles)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      avatar: Icon(Icons.person,
                          color: medicineColor(p.colorIndex), size: 19),
                      label: Text(p.name.isEmpty ? _t('Me', 'أنا') : p.name),
                      selected: widget.store.selectedProfileId == p.id,
                      onSelected: (_) async {
                        await widget.store.selectProfile(p.id);
                        if (mounted) setState(() {});
                      },
                    ),
                  ),
                ActionChip(
                  avatar: const Icon(Icons.person_add_alt, size: 19),
                  label: Text(_t('Add person', 'أضف شخصًا')),
                  onPressed: _addProfile,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              labelText: _t('Search medicines', 'ابحث في الأدوية'),
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [
              for (final f in [
                ('active', _t('Active', 'الحالية')),
                ('low', _t('Low stock', 'مخزون قليل')),
                ('archived', _t('Archived', 'المؤرشفة')),
                ('all', _t('All', 'الكل')),
              ])
                ChoiceChip(
                  label: Text(f.$2),
                  selected: _filter == f.$1,
                  onSelected: (_) => setState(() => _filter = f.$1),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (!Billing.isPro.value)
            Card(
              color: Theme.of(context).colorScheme.secondaryContainer,
              child: ListTile(
                leading: const Icon(Icons.play_circle_outline, size: 30),
                title: Text(
                    _t('Watch an ad: +2 medicines for 7 days',
                        'شاهد إعلانًا: دواءان إضافيان لمدة 7 أيام'),
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(_ar
                    ? 'المجاني الآن: ${widget.store.activeItems.length} من $_freeLimit'
                    : 'Free now: ${widget.store.activeItems.length} of $_freeLimit'),
                trailing: TextButton(
                  onPressed: () async {
                    final earned = await RewardedAds.show();
                    if (!mounted) return;
                    if (earned) {
                      await widget.store.grantRewardedSlots();
                      if (mounted) setState(() {});
                    }
                  },
                  child: Text(_t('Watch', 'شاهد')),
                ),
              ),
            ),
          const SizedBox(height: 12),
          Card(
            child: SwitchListTile(
              value: _reminders.on,
              onChanged: _busy ? null : _toggleReminders,
              title: Text(_t('Dose reminders', 'تذكير الجرعات'),
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w700)),
              subtitle: Text(_t(
                  'A phone notification at each time. It may arrive a few minutes late.',
                  'إشعار من الهاتف في كل وقت. قد يصل بعد دقائق قليلة.')),
            ),
          ),
          const SizedBox(height: 14),
          if (all.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                    _t('No medicines here yet. Tap Add medicine and answer one question at a time.',
                        'لا توجد أدوية هنا بعد. اضغط «أضف دواءً» وأجب عن سؤال واحد في كل صفحة.'),
                    style: const TextStyle(fontSize: 17, height: 1.45)),
              ),
            ),
          for (var i = 0; i < all.length; i++) ...[
            if (i == 2) NativeAdCard(lang: _ar ? 'ar' : 'en'),
            Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CapsuleMark(
                            colorIndex: all[i].colorIndex, form: all[i].form),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                  all[i].doseText.isEmpty
                                      ? all[i].name
                                      : '${all[i].name} · ${all[i].doseText}',
                                  style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800)),
                              const SizedBox(height: 4),
                              Text(_scheduleText(all[i])),
                              if (all[i].stock != null)
                                Text(_ar
                                    ? 'بقي ${all[i].stock}${all[i].lowStock ? ' · المخزون قليل' : ''}'
                                    : '${all[i].stock} left${all[i].lowStock ? ' · low stock' : ''}'),
                              if (all[i].expiry != null)
                                Text(_ar
                                    ? 'الانتهاء: ${all[i].expiry}'
                                    : 'Expiry: ${all[i].expiry}'),
                              if (all[i].rule.isNotEmpty)
                                Text(_ar
                                    ? 'إذا تأخرت: ${all[i].rule}'
                                    : 'If late: ${all[i].rule}'),
                              if (all[i].notes.isNotEmpty) Text(all[i].notes),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 4,
                      children: [
                        TextButton(
                            onPressed: () => _addOrEdit(all[i]),
                            child: Text(_t('Edit', 'تعديل'))),
                        TextButton(
                            onPressed: () => _confirmDelete(all[i]),
                            child: Text(_t('Delete', 'حذف'))),
                        TextButton(
                          onPressed: () async {
                            await widget.store
                                .setArchived(all[i].stableId, !all[i].archived);
                            await _sync();
                            if (mounted) setState(() {});
                          },
                          child: Text(all[i].archived
                              ? _t('Restore', 'استعادة')
                              : _t('Archive', 'أرشفة')),
                        ),
                      ],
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
