import 'package:material_ui/material_ui.dart';

import '../../core/l10n/strings.dart';
import '../../core/monetize/billing.dart';
import '../../core/monetize/native_ad_card.dart';
import '../../core/monetize/paywall.dart';
import '../../core/monetize/rewarded_ad.dart';
import '../../core/state/app_state.dart';
import '../../core/widgets/medicine_art.dart';
import '../../data/app_spec.dart';
import '../guide/guide_page.dart';
import '../medicines/medicine_store.dart';
import '../report/report_page.dart';
import '../signature/signature_section.dart';

class TodayPage extends StatefulWidget {
  const TodayPage({super.key, required this.state, required this.store, required this.onTab});
  final AppState state;
  final MedicineStore store;
  final ValueChanged<int> onTab;
  @override
  State<TodayPage> createState() => _TodayPageState();
}

class _TodayPageState extends State<TodayPage> {
  AppState get state => widget.state;
  MedicineStore get store => widget.store;
  ValueChanged<int> get onTab => widget.onTab;
  bool get _ar => state.lang == 'ar';
  String _t(String en, String ar) => _ar ? ar : en;

  @override
  Widget build(BuildContext context) {
  final lang = state.lang;
  final low = store.activeItems.where((m) => m.lowStock).toList();
  return ListView(
    padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
    children: [
      MedicineArt(height: 142),
      const SizedBox(height: 16),
      Text(spec.tagline(lang),
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
      const SizedBox(height: 6),
      Text(
          _t('See today, tap a dose, and keep a clear record.',
              'اعرف جرعات اليوم، واضغط الجرعة، واحفظ سجلًا واضحًا.'),
          style: const TextStyle(fontSize: 17, height: 1.45)),
      if (low.isNotEmpty) ...[
        const SizedBox(height: 14),
        Card(
          color: const Color(0xFFFFF4E5),
          child: ListTile(
            leading: const Icon(Icons.inventory_2_outlined,
                color: Color(0xFFB45309), size: 30),
            title: Text(
                _ar
                    ? 'المخزون قليل: ${low.map((e) => e.name).join('، ')}'
                    : 'Low stock: ${low.map((e) => e.name).join(', ')}',
                style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(_t('Arrange a refill when it suits you.',
                'رتّب التجديد في وقت يناسبك.')),
            onTap: () => onTab(1),
          ),
        ),
      ],
      const SizedBox(height: 16),
      Text(_t('Today\'s doses', 'جرعات اليوم'),
          style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
      const SizedBox(height: 10),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: SignatureSection(
            state: state,
            store: store,
            onLogged: () {
              if (mounted) setState(() {});
            },
          ),
        ),
      ),
      const SizedBox(height: 14),
      if (!Billing.isPro.value)
        Card(
          color: Theme.of(context).colorScheme.secondaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.play_circle_outline, size: 32),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                              _t('Watch an ad: +2 medicines for 7 days',
                                  'شاهد إعلانًا: دواءان إضافيان لمدة 7 أيام'),
                              style: const TextStyle(
                                  fontSize: 17, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 4),
                          Text(_t('You can do this before the free limit.',
                              'يمكنك فعل ذلك قبل بلوغ الحد المجاني.')),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () async {
                    final earned = await RewardedAds.show();
                    if (!mounted) return;
                    if (earned) {
                      await store.grantRewardedSlots();
                      if (mounted) setState(() {});
                    }
                  },
                  child: Text(_t('Watch', 'شاهد')),
                ),
              ],
            ),
          ),
        ),
      const SizedBox(height: 14),
      NativeAdCard(lang: lang),
      Card(
        child: Column(
          children: [
            ListTile(
              leading: const Icon(Icons.medication_outlined),
              title: Text(_t('My medicines', 'أدويتي')),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => onTab(1),
            ),
            ListTile(
              leading: const Icon(Icons.calendar_month_outlined),
              title: Text(_t('History and calendar', 'السجل والتقويم')),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => onTab(2),
            ),
            ListTile(
              leading: const Icon(Icons.summarize_outlined),
              title: Text(_t('Dose summary', 'ملخص الجرعات')),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => ReportPage(state: state))),
            ),
            ListTile(
              leading: const Icon(Icons.menu_book_outlined),
              title: Text(_t('How to use the app', 'طريقة استخدام التطبيق')),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => GuidePage(state: state))),
            ),
            if (!Billing.isPro.value)
              ListTile(
                leading: const Icon(Icons.workspace_premium_outlined),
                title: Text(_t('Pro: no ads, no limit',
                    'النسخة الكاملة: بلا إعلانات وبلا حد')),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => showPaywall(context, lang: lang),
              ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      Text(t('offline_note', lang),
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall),
    ],
  );
}
}
