import 'package:material_ui/material_ui.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../../data/app_spec.dart';
import '../l10n/strings.dart';
import 'billing.dart';

Future<void> showPaywall(BuildContext context, {required String lang}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => PaywallSheet(lang: lang),
  );
}

/// What Pro is, said plainly: the ads go, and the appointment sheet opens.
///
/// When the store is not configured the sheet says so and offers nothing to
/// buy, rather than showing a dead button or a price it does not know.
class PaywallSheet extends StatefulWidget {
  const PaywallSheet({super.key, required this.lang});
  final String lang;

  @override
  State<PaywallSheet> createState() => _PaywallSheetState();
}

class _PaywallSheetState extends State<PaywallSheet> {
  List<Package> _packages = const [];
  bool _loading = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    Billing.packages().then((value) {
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
    if (!ok) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(t('pro_thanks', widget.lang))));
  }

  Future<void> _restore() async {
    setState(() => _busy = true);
    final ok = await Billing.restore();
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.lang;
    final theme = Theme.of(context);
    final benefits = <String>[
      t('pro_no_ads', lang),
      t('pro_sheet', lang),
      ...spec.proBenefits(lang),
    ];
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(t('pro_title', lang), style: theme.textTheme.headlineSmall),
            const SizedBox(height: 6),
            Text(spec.proHeadline(lang), style: theme.textTheme.bodyLarge),
            const SizedBox(height: 14),
            for (final benefit in benefits)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.check_circle_outline,
                        size: 20, color: theme.colorScheme.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(benefit,
                          style: theme.textTheme.bodyMedium
                              ?.copyWith(height: 1.4)),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 16),
            if (_loading)
              const Center(child: CircularProgressIndicator())
            else if (_packages.isEmpty)
              Text(
                t('pro_unavailable', lang),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              )
            else
              for (final package in _packages)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: FilledButton(
                    onPressed: _busy ? null : () => _buy(package),
                    child: Text(
                      '${package.storeProduct.title} · ${package.storeProduct.priceString}',
                    ),
                  ),
                ),
            TextButton(
              onPressed: _busy ? null : _restore,
              child: Text(t('pro_restore', lang)),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(t('not_now', lang)),
            ),
          ],
        ),
      ),
    );
  }
}
