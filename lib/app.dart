import 'package:material_ui/material_ui.dart';

import 'core/l10n/strings.dart';
import 'core/state/app_state.dart';
import 'data/app_spec.dart';
import 'core/theme/app_theme.dart';
import 'features/home/home_page.dart';
import 'features/medicines/medicines_page.dart';
import 'features/medicines/medicine_store.dart';

class AppRoot extends StatelessWidget {
  const AppRoot({super.key, required this.state});

  final AppState state;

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
          // The plural delegate list, not a hand-picked pair: the pair named the
          // material delegate and then the English-only widgets delegate, so the
          // framework refused 'ar' with "this application's locale, ar, is not
          // supported by all of its localization delegates". It throws on every
          // Arabic boot and swallows the error, so the app still drew and every
          // screenshot looked right. GlobalMaterialLocalizations.delegates
          // carries the material, widgets and cupertino delegates together.
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          builder: (context, child) {
            return Directionality(
              textDirection:
                  locale.languageCode == 'ar' ? TextDirection.rtl : TextDirection.ltr,
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: _FirstRunGate(state: state),
        );
      },
    );
  }
}

class _FirstRunGate extends StatefulWidget {
  const _FirstRunGate({required this.state});
  final AppState state;

  @override
  State<_FirstRunGate> createState() => _FirstRunGateState();
}

class _FirstRunGateState extends State<_FirstRunGate> {
  @override
  void initState() {
    super.initState();
    if (!widget.state.onboarded) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _show());
    }
  }

  Future<void> _show() async {
    final lang = widget.state.lang;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text(t('disclaimer', lang), maxLines: 2, overflow: TextOverflow.ellipsis),
        content: SingleChildScrollView(child: Text(spec.disclaimer(lang))),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(t('understood', lang)),
          ),
        ],
      ),
    );
    await widget.state.completeOnboarding();
  }

  @override
  Widget build(BuildContext context) => HomePage(
        state: widget.state,
        openMedicines: (context) async {
          final store = MedicineStore();
          await store.load();
          if (!context.mounted) return;
          await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => MedicinesPage(
                store: store,
                arabic: widget.state.lang == 'ar',
              ),
            ),
          );
        },
      );
}
