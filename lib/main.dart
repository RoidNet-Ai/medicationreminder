import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/monetize/ads_init.dart';
import 'core/monetize/billing.dart';
import 'core/state/app_state.dart';
import 'features/medicines/reminders.dart'; // MEDICINES

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final state = AppState();
  await state.load();
  // Neither is awaited: the first frame does not wait on a store or an ad
  // request, and both fail closed. No ids configured means no ads and no
  // purchase button, with every screen working.
  unawaited(Billing.start());
  unawaited(AdsInit.start());
// MEDICINES-BLOCK-START
  // Initialises the notification plugin and reads the saved switch. It asks for
  // no permission here: the prompt belongs to the moment reminders are turned
  // on, not to the first launch.
  unawaited(ReminderService.instance.start());
// MEDICINES-BLOCK-END
  runApp(AppRoot(state: state));
}
