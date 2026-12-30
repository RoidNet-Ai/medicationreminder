import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:material_ui/material_ui.dart';

import 'ad_config.dart';
import 'ads_init.dart';
import 'billing.dart';
import '../state/capture.dart';

/// Banner above the compact bottom bar.
///
/// Renders nothing at all — no grey box, no reserved height — unless the SDK
/// initialised, a unit id is configured, the ad loaded and the person is not
/// on Pro. The request is non-personalised because [AdConfig] says so.
class AdBanner extends StatefulWidget {
  const AdBanner({super.key});

  @override
  State<AdBanner> createState() => _AdBannerState();
}

class _AdBannerState extends State<AdBanner> {
  BannerAd? _ad;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    // A capture draws no ad, and asks the SDK for none.
    if (captureMode) return;
    AdsInit.ready.addListener(_onChange);
    Billing.isPro.addListener(_onChange);
    _load();
  }

  @override
  void dispose() {
    AdsInit.ready.removeListener(_onChange);
    Billing.isPro.removeListener(_onChange);
    _ad?.dispose();
    super.dispose();
  }

  void _onChange() {
    if (!mounted) return;
    if (Billing.isPro.value) {
      _ad?.dispose();
      _ad = null;
      _loaded = false;
    } else {
      _load();
    }
    setState(() {});
  }

  void _load() {
    if (!AdsInit.ready.value || Billing.isPro.value || _ad != null) return;
    final ad = BannerAd(
      size: AdSize.banner,
      adUnitId: AdConfig.bannerUnitId,
      request: AdRequest(nonPersonalizedAds: AdConfig.nonPersonalized),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          debugPrint('${AdsInit.logTag}: banner loaded');
          if (!mounted) return;
          setState(() => _loaded = true);
        },
        onAdFailedToLoad: (ad, error) {
          // Load once per screen session; no retry loop.
          ad.dispose();
          if (!mounted) return;
          setState(() => _loaded = false);
        },
      ),
    );
    _ad = ad;
    ad.load();
  }

  @override
  Widget build(BuildContext context) {
    if (captureMode) return const SizedBox.shrink();
    final ad = _ad;
    if (ad == null || !_loaded || Billing.isPro.value) {
      return const SizedBox.shrink();
    }
    return SafeArea(
      top: false,
      child: SizedBox(
        width: ad.size.width.toDouble(),
        height: ad.size.height.toDouble(),
        child: AdWidget(ad: ad),
      ),
    );
  }
}
