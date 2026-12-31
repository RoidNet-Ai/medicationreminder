import 'package:material_ui/material_ui.dart';

import 'core/monetize/billing.dart';
import 'core/monetize/paywall.dart';
import 'core/state/app_state.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/medicine_art.dart';
import 'data/app_spec.dart';
import 'features/home/home_page.dart';
import 'features/medicines/medicine_store.dart';

class AppRoot extends StatelessWidget {
  const AppRoot({super.key, required this.state, this.store});
  final AppState state;
  final MedicineStore? store;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        final locale = state.locale;
        return MaterialApp(
          title: spec.name(locale.languageCode),
          debugShowCheckedModeBanner: false,
          theme: buildTheme(spec),
          locale: locale,
          supportedLocales: const [Locale('en'), Locale('ar')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          builder: (context, child) => Directionality(
            textDirection: locale.languageCode == 'ar'
                ? TextDirection.rtl
                : TextDirection.ltr,
            child: child ?? const SizedBox.shrink(),
          ),
          home: _FirstRunGate(state: state, store: store),
        );
      },
    );
  }
}

class _FirstRunGate extends StatefulWidget {
  const _FirstRunGate({required this.state, this.store});
  final AppState state;
  final MedicineStore? store;

  @override
  State<_FirstRunGate> createState() => _FirstRunGateState();
}

class _FirstRunGateState extends State<_FirstRunGate> {
  late final MedicineStore _store = widget.store ?? MedicineStore();
  bool _started = false;

  @override
  void initState() {
    super.initState();
    if (!_store.loaded) _store.load();
    if (!widget.state.onboarded) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _show());
    }
  }

  Future<void> _show() async {
    if (_started || !mounted) return;
    _started = true;
    await Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) =>
            _OnboardingPage(state: widget.state, store: _store),
      ),
    );
    await widget.state.completeOnboarding();
    if (!mounted || Billing.isPro.value) return;
    // Paywall once after onboarding. Closing it shows the discount offer;
    // closing that returns home.
    await showPaywall(context, lang: widget.state.lang);
  }

  @override
  Widget build(BuildContext context) =>
      HomePage(state: widget.state, store: _store);
}

class _OnboardingPage extends StatefulWidget {
  const _OnboardingPage({required this.state, required this.store});
  final AppState state;
  final MedicineStore store;

  @override
  State<_OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<_OnboardingPage> {
  int _step = 0;
  final _name = TextEditingController();
  bool get _ar => widget.state.lang == 'ar';
  String _t(String en, String ar) => _ar ? ar : en;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Widget _languageCard(String code, String label) {
    final selected = widget.state.lang == code;
    return Card(
      color: selected
          ? Theme.of(context).colorScheme.primaryContainer
          : null,
      child: InkWell(
        onTap: () async {
          await widget.state.setLocale(code);
          if (mounted) setState(() {});
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.visible,
                  style: const TextStyle(
                      fontSize: 24, fontWeight: FontWeight.w800),
                ),
              ),
              if (selected) const Icon(Icons.check_circle, size: 30),
            ],
          ),
        ),
      ),
    );
  }

  Widget _body() {
    switch (_step) {
      case 0:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(_t('Choose your language', 'اختر لغتك'),
                style:
                    const TextStyle(fontSize: 30, fontWeight: FontWeight.w900)),
            const SizedBox(height: 24),
            _languageCard('ar', 'العربية'),
            const SizedBox(height: 12),
            _languageCard('en', 'English'),
          ],
        );
      case 1:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(_t('What should we call you?', 'ما اسمك؟'),
                style:
                    const TextStyle(fontSize: 30, fontWeight: FontWeight.w900)),
            const SizedBox(height: 10),
            Text(
                _t('Optional. It helps when more than one person uses the app.',
                    'اختياري. يفيد عندما يستخدم التطبيق أكثر من شخص.'),
                style: const TextStyle(fontSize: 17, height: 1.45)),
            const SizedBox(height: 24),
            TextField(
              controller: _name,
              style: const TextStyle(fontSize: 22),
              decoration:
                  InputDecoration(labelText: _t('Name', 'الاسم')),
            ),
          ],
        );
      case 2:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(_t('Important', 'تنبيه مهم'),
                style:
                    const TextStyle(fontSize: 30, fontWeight: FontWeight.w900)),
            const SizedBox(height: 16),
            Text(spec.disclaimer(widget.state.lang),
                style: const TextStyle(fontSize: 19, height: 1.55)),
          ],
        );
      default:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(_t('How it works', 'طريقة العمل'),
                style:
                    const TextStyle(fontSize: 30, fontWeight: FontWeight.w900)),
            const SizedBox(height: 18),
            for (final row in [
              (
                Icons.add_circle_outline,
                _t('Add a medicine, one question at a time.',
                    'أضف دواءً، سؤالًا واحدًا في كل صفحة.')
              ),
              (
                Icons.notifications_outlined,
                _t('The phone reminds you at each time.',
                    'يذكّرك الهاتف في كل وقت.')
              ),
              (
                Icons.check_circle_outline,
                _t('Tap Taken or Skipped. Your record stays on this phone.',
                    'اضغط «أخذتها» أو «تخطيتها». يبقى سجلك على هذا الهاتف.')
              ),
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(row.$1, size: 32),
                    const SizedBox(width: 14),
                    Expanded(
                        child: Text(row.$2,
                            style: const TextStyle(
                                fontSize: 19, height: 1.45))),
                  ],
                ),
              ),
          ],
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    const total = 4;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LinearProgressIndicator(
                  value: (_step + 1) / total, minHeight: 8),
              const SizedBox(height: 18),
              const MedicineArt(height: 150),
              const SizedBox(height: 24),
              Expanded(child: SingleChildScrollView(child: _body())),
              Row(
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
                      onPressed: () async {
                        if (_step == 1 && _name.text.trim().isNotEmpty) {
                          await widget.store
                              .renameProfile('me', _name.text.trim());
                        }
                        if (!mounted) return;
                        if (_step == total - 1) {
                          Navigator.of(this.context).pop();
                        } else {
                          setState(() => _step++);
                        }
                      },
                      child: Text(_step == total - 1
                          ? _t('Start', 'ابدأ')
                          : _t('Next', 'التالي')),
                    ),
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
