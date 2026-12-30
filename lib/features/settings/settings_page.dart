import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/app_config.dart';
import '../../core/monetize/ads_init.dart';
import '../../core/monetize/billing.dart';
import '../../core/monetize/paywall.dart';
import '../../core/review_prompt.dart';
import '../../core/state/app_state.dart';
import '../../core/widgets/medicine_art.dart';
import '../about/about_page.dart';
import '../clinic/clinic_sheet_page.dart';
import '../medicines/medicine_store.dart';
import '../medicines/reminder_check_page.dart';
import '../medicines/reminders.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key, required this.state, this.store});
  final AppState state;
  final MedicineStore? store;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late final MedicineStore _store = widget.store ?? MedicineStore();
  bool _privacyOptions = false;
  bool get _ar => widget.state.lang == 'ar';
  String _t(String en, String ar) => _ar ? ar : en;

  @override
  void initState() {
    super.initState();
    if (!_store.loaded) {
      _store.load().then((_) {
        if (mounted) setState(() {});
      });
    }
    AdsInit.privacyOptionsRequired().then((value) {
      if (mounted) setState(() => _privacyOptions = value);
    });
  }

  Widget _languageCard(String code, String label) {
    final selected = widget.state.lang == code;
    return Expanded(
      child: Card(
        color: selected
            ? Theme.of(context).colorScheme.primaryContainer
            : null,
        child: InkWell(
          onTap: () async {
            await widget.state.setLocale(code);
            await ReminderService.instance
                .sync(_store.items, arabic: code == 'ar');
            if (mounted) setState(() {});
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
            child: Row(
              children: [
                Expanded(
                  child: Text(label,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.visible,
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.w800)),
                ),
                if (selected) const Icon(Icons.check_circle),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _export() async {
    final data = {
      'app': 'medicationreminder',
      'version': 1,
      'medicines': _store.exportData(),
      'entries': widget.state.entries.map((e) => e.toJson()).toList(),
    };
    await Clipboard.setData(ClipboardData(text: jsonEncode(data)));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(_t('Backup copied. Paste it in a safe place.',
            'تم نسخ النسخة الاحتياطية. الصقها في مكان آمن.'))));
  }

  Future<void> _import() async {
    final controller = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_t('Import backup', 'استيراد نسخة احتياطية')),
        content: TextField(
          controller: controller,
          minLines: 4,
          maxLines: 8,
          decoration: InputDecoration(
              labelText: _t('Paste backup text', 'الصق نص النسخة')),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(_t('Cancel', 'إلغاء'))),
          FilledButton(
              onPressed: () => Navigator.pop(context, controller.text),
              child: Text(_t('Import', 'استيراد'))),
        ],
      ),
    );
    controller.dispose();
    if (text == null || text.trim().isEmpty) return;
    try {
      final decoded = jsonDecode(text);
      if (decoded is! Map) throw const FormatException('bad');
      final map = Map<String, Object?>.from(decoded);
      final medicines = map['medicines'];
      if (medicines is Map) {
        await _store.importData(Map<String, Object?>.from(medicines));
      }
      final entries = map['entries'];
      if (entries is List) {
        await widget.state.replaceEntries(entries
            .whereType<Map>()
            .map((e) => LogEntry.fromJson(Map<String, Object?>.from(e)))
            .toList());
      }
      await ReminderService.instance.sync(_store.items, arabic: _ar);
      if (!mounted) return;
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(_t('Backup imported.', 'تم استيراد النسخة.'))));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(_t('This backup text is not valid.',
              'نص النسخة هذا غير صحيح.'))));
    }
  }

  Future<void> _reset() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_t('Delete all data?', 'حذف كل البيانات؟')),
        content: Text(_t(
            'Medicines, records and reminders on this phone will be deleted.',
            'ستُحذف الأدوية والسجلات والتذكيرات من هذا الهاتف.')),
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
    await ReminderService.instance.disable();
    await _store.clearAll();
    await widget.state.resetAll();
    if (!mounted) return;
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(_t('All data deleted.', 'تم حذف كل البيانات.'))));
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.state.lang;
    return Scaffold(
      appBar: AppBar(title: Text(_t('Settings', 'الإعدادات'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          MedicineArt(colorIndex: 3, height: 112),
          const SizedBox(height: 18),
          Text(_t('Language', 'اللغة'),
              style:
                  const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          Row(
            children: [
              _languageCard('ar', 'العربية'),
              const SizedBox(width: 12),
              _languageCard('en', 'English'),
            ],
          ),
          const SizedBox(height: 18),
          Card(
            child: Column(
              children: [
                ValueListenableBuilder<bool>(
                  valueListenable: Billing.isPro,
                  builder: (context, pro, _) => ListTile(
                    leading: const Icon(Icons.workspace_premium_outlined),
                    title: Text(pro
                        ? _t('Pro is on', 'النسخة الكاملة مفعّلة')
                        : _t('Pro: no ads, no limit',
                            'النسخة الكاملة: بلا إعلانات وبلا حد')),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: pro
                        ? null
                        : () => showPaywall(context, lang: lang),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.restore),
                  title: Text(_t('Restore purchase', 'استعادة الشراء')),
                  onTap: () async {
                    final ok = await Billing.restore();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(ok
                            ? _t('Purchase restored.', 'تمت استعادة الشراء.')
                            : _t('No purchase found.',
                                'لم نجد عملية شراء.'))));
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.summarize_outlined),
                  title: Text(_t('Appointment sheet', 'ورقة الموعد')),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => ClinicSheetPage(state: widget.state))),
                ),
                ListTile(
                  leading: const Icon(Icons.alarm_on_outlined),
                  title: Text(_t('Reminder check', 'فحص التذكير')),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) =>
                          ReminderCheckPage(store: _store, arabic: _ar))),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.copy_all_outlined),
                  title: Text(_t('Copy backup', 'نسخ نسخة احتياطية')),
                  subtitle: Text(_t('Medicines and records as text.',
                      'الأدوية والسجلات في نص واحد.')),
                  onTap: _export,
                ),
                ListTile(
                  leading: const Icon(Icons.paste_outlined),
                  title: Text(_t('Import backup', 'استيراد نسخة احتياطية')),
                  onTap: _import,
                ),
                ListTile(
                  leading: const Icon(Icons.star_outline),
                  title: Text(_t('Rate the app', 'قيّم التطبيق')),
                  onTap: ReviewPrompt.openStoreListing,
                ),
                if (_privacyOptions)
                  ListTile(
                    leading: const Icon(Icons.privacy_tip_outlined),
                    title: Text(_t('Ad privacy choices', 'خيارات خصوصية الإعلانات')),
                    onTap: AdsInit.showPrivacyOptions,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Column(
              children: [
                if (_ar)
                  ListTile(
                    leading: const Icon(Icons.chat_outlined),
                    title: const Text('تواصل معنا'),
                    subtitle: const Text('واتساب'),
                    trailing: const Icon(Icons.open_in_new),
                    onTap: () async {
                      final uri = Uri.tryParse(AppConfig.getWhatsappUrl('ar'));
                      if (uri != null) {
                        await launchUrl(uri,
                            mode: LaunchMode.externalApplication);
                      }
                    },
                  )
                else ...[
                  ListTile(
                    leading: const Icon(Icons.mail_outline),
                    title: const Text('Email support'),
                    subtitle: const Text(AppConfig.supportEmail),
                    trailing: const Icon(Icons.open_in_new),
                    onTap: () async {
                      final uri = Uri.parse(
                          'mailto:${AppConfig.supportEmail}?subject=Medication%20Reminder%20support');
                      await launchUrl(uri,
                          mode: LaunchMode.externalApplication);
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.chat_outlined),
                    title: const Text('WhatsApp support'),
                    trailing: const Icon(Icons.open_in_new),
                    onTap: () async {
                      final uri = Uri.tryParse(
                          AppConfig.getWhatsappSupportUrl());
                      if (uri != null) {
                        await launchUrl(uri,
                            mode: LaunchMode.externalApplication);
                      }
                    },
                  ),
                ],
                ListTile(
                  leading: const Icon(Icons.privacy_tip_outlined),
                  title: Text(_t('Privacy policy', 'سياسة الخصوصية')),
                  trailing: const Icon(Icons.open_in_new),
                  onTap: () => launchUrl(Uri.parse(AppConfig.privacyUrl),
                      mode: LaunchMode.externalApplication),
                ),
                ListTile(
                  leading: const Icon(Icons.description_outlined),
                  title: Text(_t('Terms of use', 'شروط الاستخدام')),
                  trailing: const Icon(Icons.open_in_new),
                  onTap: () => launchUrl(Uri.parse(AppConfig.termsUrl),
                      mode: LaunchMode.externalApplication),
                ),
                ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: Text(_t('About the app', 'عن التطبيق')),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => AboutPage(state: widget.state))),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: _reset,
            icon: const Icon(Icons.delete_outline),
            label: Text(_t('Delete all data', 'حذف كل البيانات')),
          ),
        ],
      ),
    );
  }
}
