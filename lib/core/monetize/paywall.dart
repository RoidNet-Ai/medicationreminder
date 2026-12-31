import 'package:material_ui/material_ui.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/app_spec.dart';
import '../config/app_config.dart';
import '../widgets/medicine_art.dart';
import 'billing.dart';

Future<void> showPaywall(BuildContext context, {required String lang}) async {
  final bought = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => PaywallSheet(lang: lang),
  );
  if (bought == true || !context.mounted || Billing.isPro.value) return;
  await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => PaywallSheet(lang: lang, discount: true),
  );
}

class PaywallSheet extends StatefulWidget {
  const PaywallSheet({super.key, required this.lang, this.discount = false});
  final String lang;
  final bool discount;
  @override
  State<PaywallSheet> createState() => _PaywallSheetState();
}

class _PaywallSheetState extends State<PaywallSheet> {
  List<Package> _packages = const [];
  bool _loading = true;
  bool _busy = false;
  bool get _ar => widget.lang == 'ar';
  String _t(String en, String ar) => _ar ? ar : en;

  @override
  void initState() {
    super.initState();
    Billing.packages(discount: widget.discount).then((value) {
      if (!mounted) return;
      setState(() {
        _packages = value;
        _loading = false;
      });
    });
  }

  Future<void> _buy(Package package) async {
    setState(() => _busy = true);
    final ok = await Billing.purchase(package);
    if (!mounted) return;
    setState(() => _busy = false);
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(_t('Purchase did not finish.',
              'لم يكتمل الشراء.'))));
      return;
    }
    Navigator.of(context).pop(true);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
            _t('Pro is on. Thank you.', 'تم تشغيل النسخة الكاملة. شكرًا لك.'))));
  }

  String _label(Package package) {
    final id = package.storeProduct.identifier;
    final name = id.contains('weekly')
        ? _t('Weekly', 'أسبوعي')
        : id.contains('monthly')
            ? _t('Monthly', 'شهري')
            : id.contains('lifetime')
                ? _t('Lifetime', 'مدى الحياة')
                : _t('Yearly', 'سنوي');
    return '$name · ${package.storeProduct.priceString}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const MedicineArt(height: 118),
              const SizedBox(height: 18),
              Text(
                  widget.discount
                      ? _t('A lower price for you', 'سعر أقل لك')
                      : _t('Pro', 'النسخة الكاملة'),
                  style: const TextStyle(
                      fontSize: 30, fontWeight: FontWeight.w900)),
              const SizedBox(height: 8),
              Text(spec.proHeadline(widget.lang),
                  style: const TextStyle(fontSize: 18, height: 1.45)),
              const SizedBox(height: 16),
              for (final benefit in spec.proBenefits(widget.lang))
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.check_circle,
                          size: 24, color: theme.colorScheme.primary),
                      const SizedBox(width: 10),
                      Expanded(
                          child: Text(benefit,
                              style: const TextStyle(
                                  fontSize: 17, height: 1.4))),
                    ],
                  ),
                ),
              const SizedBox(height: 8),
              if (_loading)
                const Center(child: CircularProgressIndicator())
              else if (_packages.isEmpty)
                Text(
                  _t('Buying is not available right now. The free app still works.',
                      'الشراء غير متاح الآن. التطبيق المجاني يعمل كالمعتاد.'),
                  textAlign: TextAlign.center,
                )
              else
                for (final package in _packages)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: FilledButton(
                      onPressed: _busy ? null : () => _buy(package),
                      child: Text(_label(package),
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w800)),
                    ),
                  ),
              TextButton(
                onPressed: _busy
                    ? null
                    : () async {
                        final navigator = Navigator.of(context);
                        final ok = await Billing.restore();
                        if (ok && mounted) navigator.pop(true);
                      },
                child: Text(_t('Restore purchase', 'استعادة الشراء')),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(_t('Not now', 'ليس الآن')),
              ),
              Wrap(
                alignment: WrapAlignment.center,
                children: [
                  TextButton(
                    onPressed: () => launchUrl(Uri.parse(AppConfig.termsUrl),
                        mode: LaunchMode.externalApplication),
                    child: Text(_t('Terms of Use (EULA)', 'شروط الاستخدام')),
                  ),
                  TextButton(
                    onPressed: () => launchUrl(
                        Uri.parse(AppConfig.privacyUrl),
                        mode: LaunchMode.externalApplication),
                    child: Text(_t('Privacy Policy', 'سياسة الخصوصية')),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
