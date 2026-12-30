import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/monetize/ads_init.dart';
import 'core/monetize/billing.dart';
import 'core/state/app_state.dart';
import 'features/medicines/dose_plan.dart';
import 'features/medicines/medicine_store.dart';
import 'features/medicines/reminders.dart'; // MEDICINES

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final state = AppState();
  await state.load();
  // Entries stored before a dose carried a key - and every entry typed into the
  // log form, which writes no key - get the dose they already answer, written
  // down once here. The week tab and the report count such an entry anyway; the
  // backfill only stops the app having to work the same answer out again on
  // every screen. Awaited before the first frame so no screen is built on the
  // ambiguous log.
  final medicines = MedicineStore();
  await medicines.load();
  await backfillDoseKeys(state: state, medicines: medicines.items);
  // Neither is awaited: the first frame does not wait on a store or an ad
  // request, and both fail closed. No ids configured means no ads and no
  // purchase button, with every screen working.
  Billing.isPro.addListener(() => AdsInit.pro = Billing.isPro.value);
  unawaited(Billing.start().then((_) => AdsInit.pro = Billing.isPro.value));
  unawaited(AdsInit.start());
// MEDICINES-BLOCK-START
  // Initialises the notification plugin and reads the saved switch. It asks for
  // no permission here: the prompt belongs to the moment reminders are turned
  // on, not to the first launch.
  unawaited(ReminderService.instance.start().then((_) {
    if (ReminderService.instance.on) {
      return ReminderService.instance
          .sync(medicines.items, arabic: state.lang == 'ar');
    }
  }));
// MEDICINES-BLOCK-END
  runApp(AppRoot(state: state, store: medicines));
}
