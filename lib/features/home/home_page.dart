import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/strings.dart';
import '../../core/monetize/ad_banner.dart';
import '../../core/monetize/ads_init.dart';
import '../../core/monetize/fullscreen_ads.dart';
import '../../core/monetize/rewarded_ad.dart';
import '../../core/state/app_state.dart';
import '../../data/app_spec.dart';
import '../history/history_page.dart';
import '../medicines/medicine_store.dart';
import '../medicines/medicines_page.dart';
import 'today_page.dart';
import '../settings/settings_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.state,
    this.store,
    this.openMedicines,
    this.openSound,
  });
  final AppState state;
  final MedicineStore? store;
  final Future<void> Function(BuildContext)? openMedicines;
  final void Function(BuildContext)? openSound;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  int _tab = 0;
  DateTime? _lastBack;
  DateTime? _backgroundAt;
  late final MedicineStore _store = widget.store ?? MedicineStore();

  bool get _ar => widget.state.lang == 'ar';
  String _t(String en, String ar) => _ar ? ar : en;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (!_store.loaded) {
      _store.load().then((_) {
        if (mounted) setState(() {});
      });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      void preloadOnce() {
        if (!AdsInit.adsReady.value) return;
        AdsInit.adsReady.removeListener(preloadOnce);
        FullscreenAds.preload();
        RewardedAds.preload();
      }

      AdsInit.adsReady.addListener(preloadOnce);
      preloadOnce();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _backgroundAt ??= clock.now();
    } else if (state == AppLifecycleState.resumed) {
      final at = _backgroundAt;
      _backgroundAt = null;
      if (at != null) {
        FullscreenAds.maybeShowAppOpen(clock.now().difference(at));
      }
    }
  }

  Future<void> _onBack() async {
    if (_tab != 0) {
      setState(() => _tab = 0);
      return;
    }
    final now = clock.now();
    if (_lastBack != null &&
        now.difference(_lastBack!) <= const Duration(seconds: 2)) {
      await SystemNavigator.pop();
      return;
    }
    _lastBack = now;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Semantics(liveRegion: true, label: 'اضغط مرة ثانية للخروج Press back again to exit', child: Text('اضغط مرة ثانية للخروج\nPress back again to exit')),
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.state.lang;
    final pages = [
      TodayPage(state: widget.state, store: _store, onTab: (i) => setState(() => _tab = i)),
      MedicinesPage(store: _store, arabic: _ar),
      HistoryPage(state: widget.state, store: _store),
      SettingsPage(state: widget.state, store: _store),
    ];
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack();
      },
      child: Scaffold(
        appBar: _tab == 0
            ? AppBar(
                title: Text(spec.name(lang),
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                actions: [
                  IconButton(
                    icon: const Icon(Icons.settings_outlined),
                    tooltip: t('settings', lang),
                    onPressed: () => setState(() => _tab = 3),
                  ),
                ],
              )
            : null,
        body: IndexedStack(index: _tab, children: pages),
        bottomNavigationBar: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AdBanner(),
            NavigationBar(
              height: 62,
              selectedIndex: _tab,
              onDestinationSelected: (i) => setState(() => _tab = i),
              destinations: [
                NavigationDestination(
                    icon: const Icon(Icons.today_outlined),
                    selectedIcon: const Icon(Icons.today),
                    label: _t('Today', 'اليوم')),
                NavigationDestination(
                    icon: const Icon(Icons.medication_outlined),
                    selectedIcon: const Icon(Icons.medication),
                    label: _t('Medicines', 'أدوية')),
                NavigationDestination(
                    icon: const Icon(Icons.calendar_month_outlined),
                    selectedIcon: const Icon(Icons.calendar_month),
                    label: _t('History', 'سجل')),
                NavigationDestination(
                    icon: const Icon(Icons.settings_outlined),
                    selectedIcon: const Icon(Icons.settings),
                    label: _t('Settings', 'ضبط')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
