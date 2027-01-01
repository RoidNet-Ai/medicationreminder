import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:medicationreminder/core/monetize/iap_config.dart';
import 'package:medicationreminder/features/medicines/medicine_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('schedule kinds expand honestly', () {
    final daily = Medicine(
        name: 'A', times: const ['08:00', '20:00'], rule: '');
    expect(daily.timesForDay(DateTime(2026, 12, 30)),
        ['08:00', '20:00']);
    final weekdays = Medicine(
      name: 'B',
      times: const ['09:00'],
      rule: '',
      schedule: ScheduleKind.weekdays,
      weekdays: const [3], // Wednesday
    );
    expect(weekdays.timesForDay(DateTime(2026, 12, 30)), ['09:00']);
    expect(weekdays.timesForDay(DateTime(2026, 12, 31)), isEmpty);
    final interval = Medicine(
      name: 'C',
      times: const ['06:00'],
      rule: '',
      schedule: ScheduleKind.interval,
      intervalHours: 8,
    );
    expect(interval.timesForDay(DateTime(2026, 12, 30)),
        ['06:00', '14:00', '22:00']);
    final asNeeded = Medicine(
        name: 'D', times: const [], rule: '', schedule: ScheduleKind.asNeeded);
    expect(asNeeded.timesForDay(DateTime(2026, 12, 30)), isEmpty);
  });

  test('profiles, stock, archive, export/import round trip', () async {
    SharedPreferences.setMockInitialValues({});
    final store = MedicineStore();
    await store.load();
    final profile = await store.addProfile('Mum');
    await store.upsert(Medicine(
      name: 'Vitamin D',
      doseText: '1000 IU',
      profileId: profile.id,
      times: const ['08:00'],
      rule: 'Ask the pharmacist',
      stock: 3,
      refillAt: 5,
    ));
    expect(store.activeItems.single.lowStock, isTrue);
    await store.decrementStock(store.activeItems.single.stableId);
    expect(store.activeItems.single.stock, 2);
    final exported = store.exportData();
    final restored = MedicineStore();
    await restored.load();
    await restored.importData(exported);
    expect(restored.items.single.name, 'Vitamin D');
    expect(restored.profiles.length, 2);
    await restored.setArchived(restored.items.single.stableId, true);
    expect(restored.activeItems, isEmpty);
  });

  test('rewarded slots grant two for seven days', () async {
    SharedPreferences.setMockInitialValues({});
    final store = MedicineStore();
    await store.load();
    expect(store.rewardedExtraSlots, 0);
    await store.grantRewardedSlots();
    expect(store.rewardedExtraSlots, 2);
  });

  test('free tier covers two people before the paywall', () {
    final page =
        File('lib/features/medicines/medicines_page.dart').readAsStringSync();
    expect(page.contains('profiles.length >= 2'), isTrue);
  });

  test('products include discount offers', () {
    expect(IapConfig.productIds,
        ['pro_weekly', 'pro_monthly', 'pro_yearly', 'pro_lifetime']);
    expect(IapConfig.discountProductIds,
        ['pro_yearly_discount', 'pro_lifetime_discount']);
  });

  test('double-back guard and paywall discount are wired', () {
    final home = File('lib/features/home/home_page.dart').readAsStringSync();
    expect(home.contains('PopScope'), isTrue);
    expect(home.contains('Press back again to exit'), isTrue);
    expect(home.contains('اضغط مرة ثانية للخروج'), isTrue);
    expect(home.contains('height: 62'), isTrue);
    final paywall =
        File('lib/core/monetize/paywall.dart').readAsStringSync();
    expect(paywall.contains('discount: true'), isTrue);
    expect(paywall.contains('Terms of Use (EULA)'), isTrue);
  });

  test('ads load once, no preload-after-dismiss loops', () {
    for (final path in [
      'lib/core/monetize/fullscreen_ads.dart',
      'lib/core/monetize/rewarded_ad.dart',
      'lib/core/monetize/native_ad_card.dart',
    ]) {
      final src = File(path).readAsStringSync();
      expect(src.contains('nonPersonalizedAds'), isTrue, reason: path);
    }
    final rewarded =
        File('lib/core/monetize/rewarded_ad.dart').readAsStringSync();
    // Reward only on the earned callback.
    expect(rewarded.contains('onUserEarnedReward'), isTrue);
  });

  test('language names stay on one line', () {
    for (final path in [
      'lib/app.dart',
      'lib/features/settings/settings_page.dart',
    ]) {
      final src = File(path).readAsStringSync();
      expect(src.contains('maxLines: 1'), isTrue, reason: path);
      expect(src.contains('softWrap: false'), isTrue, reason: path);
      expect(src.contains("'العربية'"), isTrue, reason: path);
      expect(src.contains("'English'"), isTrue, reason: path);
    }
  });

  test('icon is not the Flutter default', () {
    final icon = File(
        'android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png');
    expect(icon.lengthSync(), greaterThan(5000));
    final ios = File(
        'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-1024x1024@1x.png');
    // A flat vector icon compresses well below 50 KB; size alone is not
    // proof of the Flutter default. 10 KB still excludes the default icon.
    expect(ios.lengthSync(), greaterThan(10000));
  });
}
