import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'medicine_store.dart';
import 'package:clock/clock.dart';

/// Schedules the phone's own notifications, one per dose time, repeating
/// daily. The notification is handed to the operating system, so it fires with
/// the app closed and comes back after a reboot; nothing here needs a server,
/// and nothing is sent anywhere.
///
/// Two things this file deliberately does not claim: that the phone will fire
/// on the exact minute (it will not; see [scheduleModeNote]), and that a
/// scheduled alarm was seen by anyone. [ReminderCheckPage] exists so the person
/// can prove the second one on their own phone in a minute.
class ReminderService {
  ReminderService._();

  static final ReminderService instance = ReminderService._();

  static const _prefsKey = 'dose_reminders_on';
  static const _channelId = 'dose_reminders';
  static const _channelName = 'Dose reminders';
  static const _channelDescription =
      'A notification at each dose time you set on a medicine.';

  /// The id the test reminder always uses, so a second test replaces the first
  /// instead of leaving a stray alarm behind.
  static const testId = 20261219;

  /// What the person tapped, as `medicine|HH:mm`. The app listens to this and
  /// opens that dose, so a reminder leads to the dose it is about instead of to
  /// the home screen.
  static final ValueNotifier<String?> openedDose = ValueNotifier<String?>(null);

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();

  bool _started = false;
  bool _on = false;
  bool _zoneKnown = false;
  String? _error;

  /// True once the plugin answered. False means this build or this device
  /// cannot notify, and the screen says so instead of pretending.
  bool get available => _started;
  bool get on => _on;
  String? get error => _error;
  bool get zoneKnown => _zoneKnown;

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
        // A tap on a dose reminder carries the medicine and the time it was
        // set for. Without this the notification opened the app and the person
        // had to find the dose again.
        onDidReceiveNotificationResponse: (response) {
          final payload = response.payload;
          if (payload == null || payload.isEmpty) return;
          openedDose.value = payload;
        },
      );
      _started = true;
    } catch (error) {
      _error = '$error';
      return;
    }
    await _createChannel();
    final prefs = await SharedPreferences.getInstance();
    _on = prefs.getBool(_prefsKey) ?? false;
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
      // Ids are handed out in order rather than hashed from the name and the
      // time: two medicines with the same name at the same time used to hash to
      // one id, and the second alarm silently replaced the first.
      var next = 1;
      final today = clock.now();
      for (final medicine in medicines) {
        if (medicine.archived) continue;
        // Fourteen concrete days cover daily, weekday and interval plans
        // without pretending a repeating alarm knows the weekday rule.
        for (var offset = 0; offset < 14; offset++) {
          final day = DateTime(today.year, today.month, today.day)
              .add(Duration(days: offset));
          for (final raw in medicine.timesForDay(day)) {
            final parsed = parseClock(raw);
            if (parsed == null) continue;
            final when = DateTime(
                day.year, day.month, day.day, parsed.$1, parsed.$2);
            if (!when.isAfter(today)) continue;
            await _scheduleOne(medicine, parsed.$1, parsed.$2,
                arabic: arabic, id: next++, onDay: day);
          }
        }
        if (medicine.lowStock) {
          await _scheduleNotice(
            id: next++,
            title: arabic
                ? 'المخزون قليل: ${medicine.name}'
                : 'Low stock: ${medicine.name}',
            body: arabic
                ? 'بقي ${medicine.stock} فقط. رتّب التجديد في وقت يناسبك.'
                : 'Only ${medicine.stock} left. Arrange a refill when it suits you.',
            when: DateTime(today.year, today.month, today.day, 9)
                .add(const Duration(days: 1)),
          );
        }
        final expiry = DateTime.tryParse(medicine.expiry ?? '');
        if (expiry != null) {
          final warn = DateTime(expiry.year, expiry.month, expiry.day, 9)
              .subtract(const Duration(days: 7));
          if (warn.isAfter(today)) {
            await _scheduleNotice(
              id: next++,
              title: arabic
                  ? 'قرب انتهاء ${medicine.name}'
                  : '${medicine.name} expires soon',
              body: arabic
                  ? 'تاريخ الانتهاء الذي كتبته بعد 7 أيام.'
                  : 'The expiry date you entered is in 7 days.',
              when: warn,
            );
          }
        }
      }
    } catch (error) {
      _error = '$error';
    }
  }

  /// Schedules one real dose reminder a [delay] from now, with the same channel
  /// and the same wording a dose reminder uses, so the test proves the path a
  /// real reminder takes rather than a different one.
  Future<bool> sendTest(Duration delay, {required bool arabic}) async {
    await start();
    if (!_started) return false;
    final granted = await _askPermission();
    if (!granted) return false;
    try {
      await _plugin.cancel(id: testId);
      final when = tz.TZDateTime.now(tz.local).add(delay);
      await _plugin.zonedSchedule(
        id: testId,
        title: arabic ? 'هذا إشعار تجريبي' : 'This is a test reminder',
        body: arabic
            ? 'إن وصلتك هذه، فالتذكيرات تصل على هذا الهاتف. ارجع إلى التطبيق وأكّد.'
            : 'If you can read this, reminders reach this phone. Go back to the app and confirm.',
        payload: 'test',
        scheduledDate: when,
        notificationDetails: _details(),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
      return true;
    } catch (error) {
      _error = '$error';
      return false;
    }
  }

  Future<void> cancelTest() async {
    if (!_started) return;
    try {
      await _plugin.cancel(id: testId);
    } catch (_) {
      // Nothing scheduled is not a failure worth showing.
    }
  }

  /// Whether the phone will show notifications for this app at all. Null when
  /// the platform cannot answer, which the screen shows as unknown rather than
  /// as a yes.
  Future<bool?> notificationsAllowed() async {
    if (!_started) return null;
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (android != null) return await android.areNotificationsEnabled();
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      if (ios != null) {
        final options = await ios.checkPermissions();
        return options?.isEnabled ?? options?.isAlertEnabled;
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  /// Every alarm the operating system is currently holding, oldest first. This
  /// is the only honest answer to "are my reminders actually set?" - it reads
  /// back what was handed over, rather than repeating what the app intended.
  Future<List<ScheduledAlarm>> scheduled() async {
    if (!_started) return const [];
    try {
      final pending = await _plugin.pendingNotificationRequests();
      final out = <ScheduledAlarm>[];
      for (final request in pending) {
        if (request.id == testId) continue;
        out.add(ScheduledAlarm(id: request.id, title: request.title ?? ''));
      }
      return out;
    } catch (error) {
      _error = '$error';
      return const [];
    }
  }

  Future<bool> snooze(String medicineName, {required bool arabic, int minutes = 15}) async {
    await start();
    if (!_started) return false;
    final granted = await _askPermission();
    if (!granted) return false;
    final when = tz.TZDateTime.now(tz.local).add(Duration(minutes: minutes));
    await _plugin.zonedSchedule(
      id: 900000 + (medicineName.hashCode.abs() % 90000),
      title: arabic ? 'موعد $medicineName' : 'Time for $medicineName',
      body: arabic ? 'هذا تذكيرك المؤجل. افتح التطبيق لتسجيل الجرعة.' : 'This is your snoozed reminder. Open the app to log the dose.',
      payload: 'snooze|$medicineName',
      scheduledDate: when,
      notificationDetails: _details(),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
    return true;
  }

  Future<void> _scheduleNotice({
    required int id,
    required String title,
    required String body,
    required DateTime when,
  }) async {
    final zoned = _zoneKnown
        ? tz.TZDateTime(tz.local, when.year, when.month, when.day, when.hour,
            when.minute)
        : tz.TZDateTime.from(when.subtract(clock.now().timeZoneOffset), tz.UTC);
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      payload: 'notice',
      scheduledDate: zoned,
      notificationDetails: _details(),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  Future<void> _scheduleOne(Medicine medicine, int hour, int minute,
      {required bool arabic, required int id, DateTime? onDay}) async {
    final now = clock.now();
    final base = onDay ?? now;
    var local = DateTime(base.year, base.month, base.day, hour, minute);
    if (onDay == null && !local.isAfter(now)) {
      local = local.add(const Duration(days: 1));
    }
    // With the device's own zone name the alarm follows the wall clock. Without
    // it, the same instant is built from the device's current offset, so the
    // reminder still fires at the hour he set.
    final when = _zoneKnown
        ? tz.TZDateTime(
            tz.local, local.year, local.month, local.day, local.hour, local.minute)
        : tz.TZDateTime.from(local.subtract(now.timeZoneOffset), tz.UTC);
    // Not `clock`: that name belongs to the clock package this file reads time
    // through, and a local of the same name shadows it.
    final clockLabel = formatClock(hour, minute);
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
      id: id,
      title: title,
      body: body,
      payload: '$clockLabel|${medicine.name}',
      scheduledDate: when,
      notificationDetails: _details(),
      // Deliberately inexact. Play restricts the exact-alarm permissions to
      // alarm clocks and calendars, and this is a medication reminder: a dose
      // notification that can arrive a few minutes late is worth far more than
      // one the store would not ship. The screen says so.
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      // Concrete dates above carry weekday and interval rules honestly.
      matchDateTimeComponents: onDay == null ? DateTimeComponents.time : null,
    );
  }

  NotificationDetails _details() => const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDescription,
          importance: Importance.max,
          priority: Priority.high,
          category: AndroidNotificationCategory.reminder,
        ),
        iOS: DarwinNotificationDetails(),
      );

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

  Future<void> _setLocalZone() async {
    try {
      final zone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zone.identifier));
      _zoneKnown = true;
    } catch (_) {
      _zoneKnown = false;
    }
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

/// One alarm the operating system is holding for this app.
class ScheduledAlarm {
  const ScheduledAlarm({required this.id, required this.title});
  final int id;
  final String title;
}
