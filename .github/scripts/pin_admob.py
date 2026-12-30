# Fetch medicationreminder AdMob app/unit IDs by exact name + platform and pin them
# in code/config. Logs show only last 4 digits. Secrets from env, never printed.
import os, json, urllib.request, urllib.parse, collections, pathlib, re, sys

NAMES = {"medicationreminder"}
data = urllib.parse.urlencode({
    "client_id": os.environ["ADMOB_CLIENT_ID"],
    "client_secret": os.environ["ADMOB_CLIENT_SECRET"],
    "refresh_token": os.environ["ADMOB_REFRESH_TOKEN"],
    "grant_type": "refresh_token",
}).encode()
tok = json.load(urllib.request.urlopen("https://oauth2.googleapis.com/token", data=data))["access_token"]

def get(path):
    r = urllib.request.Request("https://admob.googleapis.com" + path,
                               headers={"Authorization": "Bearer " + tok})
    return json.load(urllib.request.urlopen(r))

acc = get("/v1/accounts")["account"][0]["name"]

def listall(kind, key):
    out, page = [], ""
    while True:
        q = "?pageSize=1000" + (("&pageToken=" + urllib.parse.quote(page)) if page else "")
        d = get(f"/v1/{acc}/{kind}{q}")
        out += d.get(key, [])
        page = d.get("nextPageToken", "")
        if not page:
            return out

apps = listall("apps", "apps")
units = listall("adUnits", "adUnits")
byapp = collections.defaultdict(list)
for u in units:
    byapp[u.get("appId")].append(u)

found = {}
for a in apps:
    man = a.get("manualAppInfo") or {}
    name = (a.get("displayName") or man.get("displayName") or "").strip()
    if name.lower() not in NAMES:
        continue
    platform = a.get("platform")
    if platform in found:
        print(f"AMBIGUOUS platform={platform} name={name!r}")
        sys.exit(1)
    found[platform] = a
    print(f"FOUND platform={platform} name={name!r} app_tail=...{a.get('appId','')[-4:]} approval={a.get('appApprovalState')}")

if set(found) != {"ANDROID", "IOS"}:
    print("MISSING", sorted(set(found)))
    sys.exit(1)

fmt_key = {"BANNER": "banner", "INTERSTITIAL": "interstitial", "REWARDED": "rewarded",
           "NATIVE": "native", "APP_OPEN": "appOpen"}
ids = {}
for platform, a in found.items():
    own = byapp.get(a["appId"], [])
    m = {}
    for u in own:
        k = fmt_key.get(u.get("adFormat"))
        if k:
            if k in m:
                print(f"AMBIGUOUS unit platform={platform} format={k}")
                sys.exit(1)
            m[k] = u["adUnitId"]
            print(f"UNIT platform={platform} format={k} tail=...{u['adUnitId'][-4:]}")
    if set(m) != set(fmt_key.values()):
        print(f"UNITS_INCOMPLETE platform={platform} have={sorted(m)}")
        sys.exit(1)
    ids[platform] = {"app": a["appId"], **m}

def dart(platform, key):
    return ids[platform][key]

content = f'''import 'package:flutter/foundation.dart';

/// AdMob ids pinned from the live AdMob records for medicationreminder
/// (Android and iOS, five units each), fetched by CI by exact name and
/// platform. Dart-defines may override; release never uses a test id.
/// Proof builds (ADMOB_PROOF and not release) use Google test units.
class AdConfig {{
  AdConfig._();
  static const bool nonPersonalized = true;
  static const bool captureMode =
      bool.fromEnvironment('CAPTURE_MODE') && !kReleaseMode;
  static const bool proofTestAds =
      bool.fromEnvironment('ADMOB_PROOF') && !kReleaseMode;
  static const String testPublisher = 'ca-app-pub-3940256099942544';

  static const String _pinnedBannerAndroid = '{dart("ANDROID", "banner")}';
  static const String _pinnedBannerIos = '{dart("IOS", "banner")}';
  static const String _pinnedInterAndroid = '{dart("ANDROID", "interstitial")}';
  static const String _pinnedInterIos = '{dart("IOS", "interstitial")}';
  static const String _pinnedRewardedAndroid = '{dart("ANDROID", "rewarded")}';
  static const String _pinnedRewardedIos = '{dart("IOS", "rewarded")}';
  static const String _pinnedNativeAndroid = '{dart("ANDROID", "native")}';
  static const String _pinnedNativeIos = '{dart("IOS", "native")}';
  static const String _pinnedOpenAndroid = '{dart("ANDROID", "appOpen")}';
  static const String _pinnedOpenIos = '{dart("IOS", "appOpen")}';

  static const String _envBannerAndroid = String.fromEnvironment('ADMOB_BANNER_ANDROID');
  static const String _envBannerIos = String.fromEnvironment('ADMOB_BANNER_IOS');
  static const String _envInterAndroid = String.fromEnvironment('ADMOB_INTERSTITIAL_ANDROID');
  static const String _envInterIos = String.fromEnvironment('ADMOB_INTERSTITIAL_IOS');
  static const String _envRewardedAndroid = String.fromEnvironment('ADMOB_REWARDED_ANDROID');
  static const String _envRewardedIos = String.fromEnvironment('ADMOB_REWARDED_IOS');
  static const String _envNativeAndroid = String.fromEnvironment('ADMOB_NATIVE_ANDROID');
  static const String _envNativeIos = String.fromEnvironment('ADMOB_NATIVE_IOS');
  static const String _envOpenAndroid = String.fromEnvironment('ADMOB_APP_OPEN_ANDROID');
  static const String _envOpenIos = String.fromEnvironment('ADMOB_APP_OPEN_IOS');

  static bool get isIos => defaultTargetPlatform == TargetPlatform.iOS;
  static String _real(String env, String pinned) => env.isNotEmpty ? env : pinned;
  static String _pick(String real, String test) => proofTestAds ? test : real;

  static String get bannerUnitId => _pick(
      isIos ? _real(_envBannerIos, _pinnedBannerIos) : _real(_envBannerAndroid, _pinnedBannerAndroid),
      isIos ? 'ca-app-pub-3940256099942544/2934735716' : 'ca-app-pub-3940256099942544/6300978111');
  static String get interstitialUnitId => _pick(
      isIos ? _real(_envInterIos, _pinnedInterIos) : _real(_envInterAndroid, _pinnedInterAndroid),
      isIos ? 'ca-app-pub-3940256099942544/4411468910' : 'ca-app-pub-3940256099942544/1033173712');
  static String get rewardedUnitId => _pick(
      isIos ? _real(_envRewardedIos, _pinnedRewardedIos) : _real(_envRewardedAndroid, _pinnedRewardedAndroid),
      isIos ? 'ca-app-pub-3940256099942544/1712485313' : 'ca-app-pub-3940256099942544/5224914917');
  static String get nativeUnitId => _pick(
      isIos ? _real(_envNativeIos, _pinnedNativeIos) : _real(_envNativeAndroid, _pinnedNativeAndroid),
      isIos ? 'ca-app-pub-3940256099942544/3986624511' : 'ca-app-pub-3940256099942544/2247696110');
  static String get appOpenUnitId => _pick(
      isIos ? _real(_envOpenIos, _pinnedOpenIos) : _real(_envOpenAndroid, _pinnedOpenAndroid),
      isIos ? 'ca-app-pub-3940256099942544/5575463023' : 'ca-app-pub-3940256099942544/9257395921');

  static final RegExp _shape = RegExp(r'^ca-app-pub-\\d{{16}}[~/]\\d+$');
  static bool isUsable(String id) =>
      _shape.hasMatch(id) && (proofTestAds || !id.startsWith(testPublisher));
  static bool get isConfigured =>
      !captureMode &&
      isUsable(bannerUnitId) &&
      isUsable(interstitialUnitId) &&
      isUsable(rewardedUnitId) &&
      isUsable(nativeUnitId) &&
      isUsable(appOpenUnitId);
  static List<String> get missingFormats => [
        if (!isUsable(bannerUnitId)) 'banner',
        if (!isUsable(interstitialUnitId)) 'interstitial',
        if (!isUsable(rewardedUnitId)) 'rewarded',
        if (!isUsable(nativeUnitId)) 'native',
        if (!isUsable(appOpenUnitId)) 'appOpen',
      ];
}}
'''
pathlib.Path("lib/core/monetize/ad_config.dart").write_text(content)

# Android manifest placeholder fallback: real app id when CI env is absent.
gradle = pathlib.Path("android/app/build.gradle.kts")
t = gradle.read_text()
if "pinnedAdmobAppId" in t:
    t = re.sub(r'val pinnedAdmobAppId = "[^"]*"', f'val pinnedAdmobAppId = "{ids["ANDROID"]["app"]}"', t)
else:
    t = t.replace("val admobAppId: String =",
                  f'val pinnedAdmobAppId = "{ids["ANDROID"]["app"]}"\nval admobAppId: String = pinnedAdmobAppId.takeIf {{ System.getenv("ALLOW_TEST_ADMOB") != "true" }} ?:')
gradle.write_text(t)

# iOS Release xcconfig: real app id. Debug keeps the Google test app id.
rel = pathlib.Path("ios/Flutter/Release.xcconfig")
t = rel.read_text()
if "ADMOB_APP_ID_IOS=" in t:
    t = re.sub(r"ADMOB_APP_ID_IOS=.*", f'ADMOB_APP_ID_IOS={ids["IOS"]["app"]}', t)
else:
    t = t.rstrip() + "\nADMOB_APP_ID_IOS=" + ids["IOS"]["app"] + "\n"
rel.write_text(t)
print("PINNED android_app_tail=...%s ios_app_tail=...%s units=5+5" % (ids["ANDROID"]["app"][-4:], ids["IOS"]["app"][-4:]))
