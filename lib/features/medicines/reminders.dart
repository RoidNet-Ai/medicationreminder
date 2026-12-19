import 'dart:async';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'medicine_store.dart';

/// Schedules the phone's own notifications, one per dose time, repeating
/// daily. The notification is handed to the operating system, so it fires with
/// the app closed and comes back after a reboot; nothing here needs a server,
/// and nothing is sent anywhere.
class ReminderService {
  ReminderService._();

  static final ReminderService instance = ReminderService._();

  static const _prefsKey = 'dose_reminders_on';
  static const _channelId = 'dose_reminders';
  static const _channelName = 'Dose reminders';
  static const _channelDescription =
      'A notification at each dose time you set on a medicine.';

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();

  bool _started = false;
  bool _on = false;
  bool _exact = false;
  bool _zoneKnown = false;
  String? _error;

  /// True once the plugin answered. False means this build or this device
  /// cannot notify, and the screen says so instead of pretending.
  bool get available => _started;
  bool get on => _on;
  String? get error => _error;

  /// Initialises the plugin and reads the saved switch. It asks for no
  /// permission: the prompt belongs to the moment the person turns reminders
  /// on, not to the first launch of the app.
  Future<void> start() async {
    if (_started) return;
    try {
      tzdata.initializeTimeZones();
      await _setLocalZone();
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestSoundPermission: false,
            requestBadgePermission: false,
          ),
        ),
      );
      _started = true;
    } catch (error) {
      _error = '$error';
      return;
    }
    await _createChannel();
    final prefs = await SharedPreferences.getInstance();
    _on = prefs.getBool(_prefsKey) ?? false;
    _exact = await _canScheduleExact();
  }

  /// Turns reminders on: asks the permission now, and only schedules when the
  /// person allowed it.
  Future<bool> enable(List<Medicine> medicines, {required bool arabic}) async {
    await start();
    if (!_started) return false;
    final granted = await _askPermission();
    if (!granted) {
      _on = false;
      await _persist(false);
      return false;
    }
    _exact = await _canScheduleExact();
    if (!_exact) {
      // Android 12+ can hold exact alarms back. Ask once, then keep going:
      // an inexact alarm still reminds, it is just allowed to drift.
      await _askExactPermission();
      _exact = await _canScheduleExact();
    }
    _on = true;
    await _persist(true);
    await sync(medicines, arabic: arabic);
    return true;
  }

  Future<void> disable() async {
    _on = false;
    await _persist(false);
    if (!_started) return;
    try {
      await _plugin.cancelAll();
    } catch (_) {
      // Cancelling nothing is not an error worth showing.
    }
  }

  /// Rewrites every alarm from the current medicines. Called after a medicine
  /// or a time changes, and on launch when reminders are on, so a medicine
  /// edited while the phone was off is not left on an old time.
  Future<void> sync(List<Medicine> medicines, {required bool arabic}) async {
    if (!_started || !_on) return;
    try {
      await _plugin.cancelAll();
      for (final medicine in medicines) {
        for (final raw in medicine.times) {
          final parsed = parseClock(raw);
          if (parsed == null) continue;
          await _scheduleOne(medicine, parsed.$1, parsed.$2, arabic: arabic);
        }
      }
    } catch (error) {
      _error = '$error';
    }
  }

  Future<void> _scheduleOne(Medicine medicine, int hour, int minute,
      {required bool arabic}) async {
    final now = DateTime.now();
    var local = DateTime(now.year, now.month, now.day, hour, minute);
    if (!local.isAfter(now)) {
      local = local.add(const Duration(days: 1));
    }
    // With the device's own zone name the alarm follows the wall clock. Without
    // it, the same instant is built from the device's current offset, so the
    // reminder still fires at the hour he set.
    final when = _zoneKnown
        ? tz.TZDateTime(
            tz.local, local.year, local.month, local.day, local.hour, local.minute)
        : tz.TZDateTime.from(local.subtract(now.timeZoneOffset), tz.UTC);
    final title = arabic
        ? 'موعد ${medicine.name}'
        : 'Time for ${medicine.name}';
    final body = arabic
        ? (medicine.rule.isEmpty
            ? 'افتح التطبيق لتسجيل الجرعة.'
            : 'افتح التطبيق لتسجيل الجرعة. قاعدة هذا الدواء: ${medicine.rule}')
        : (medicine.rule.isEmpty
            ? 'Open the app to log the dose.'
            : 'Open the app to log the dose. This medicine\'s rule: ${medicine.rule}');
    await _plugin.zonedSchedule(
      id: _idFor('${medicine.name.toLowerCase()}@$hour:$minute'),
      title: title,
      body: body,
      payload: medicine.name,
      scheduledDate: when,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDescription,
          importance: Importance.max,
          priority: Priority.high,
          category: AndroidNotificationCategory.reminder,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      // Exact when the phone allows it, otherwise the alarm the system will
      // still accept: a reminder a few minutes late beats no reminder.
      androidScheduleMode: _exact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
      // Every day at this clock time, which is what a medicine schedule is.
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  Future<void> _createChannel() async {
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await android?.createNotificationChannel(const AndroidNotificationChannel(
        _channelId,
        _channelName,
        description: _channelDescription,
        importance: Importance.max,
      ));
    } catch (_) {
      // iOS has no channels and web has no equivalent.
    }
  }

  Future<bool> _askPermission() async {
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (android != null) {
        return await android.requestNotificationsPermission() ?? true;
      }
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      if (ios != null) {
        return await ios.requestPermissions(alert: true, badge: true, sound: true) ??
            false;
      }
    } catch (error) {
      _error = '$error';
    }
    return false;
  }

  Future<bool> _canScheduleExact() async {
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (android == null) return true;
      return await android.canScheduleExactNotifications() ?? true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _askExactPermission() async {
    try {
      await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestExactAlarmsPermission();
    } catch (_) {
      // Declining leaves the inexact alarm in place.
    }
  }

  Future<void> _setLocalZone() async {
    try {
      final zone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zone.identifier));
      _zoneKnown = true;
    } catch (_) {
      _zoneKnown = false;
    }
  }

  int _idFor(String key) {
    var hash = 2166136261;
    for (final unit in key.codeUnits) {
      hash = (hash ^ unit) * 16777619;
      hash &= 0x7FFFFFFF;
    }
    return hash == 0 ? 1 : hash;
  }

  Future<void> _persist(bool value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefsKey, value);
    } catch (_) {
      // A store that cannot write the switch still leaves the alarms armed.
    }
  }
}
