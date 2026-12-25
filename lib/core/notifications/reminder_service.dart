import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class ReminderService {
  ReminderService._();
  static final ReminderService instance = ReminderService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const int _idEvening = 1001;
  static const int _idMidday = 1002;
  static const String _channelId = 'mybudget_reminders_v3';
  static const String _channelName = 'Rappels quotidiens';

  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;

    tz.initializeTimeZones();
    // Sans cela, tz.local reste en UTC.
    final info = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(info.identifier));

    const androidInit =
        AndroidInitializationSettings('@drawable/ic_stat_notification');
    const settings = InitializationSettings(android: androidInit);

    await _plugin.initialize(settings);

    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.requestNotificationsPermission();
    // Android ne modifie pas un canal existant : on supprime les anciens.
    await androidPlugin?.deleteNotificationChannel('mybudget_reminders');
    await androidPlugin?.deleteNotificationChannel('mybudget_reminders_v2');

    _initialized = true;
  }

  tz.TZDateTime _nextInstanceOf(TimeOfDay time) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      time.hour,
      time.minute,
    );
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  NotificationDetails _details() {
    const androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: 'Rappels pour noter dépenses et revenus',
      importance: Importance.high, // bannière à l'écran
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      category: AndroidNotificationCategory.reminder,
    );
    return const NotificationDetails(android: androidDetails);
  }

  Future<void> syncReminders({
    required bool eveningEnabled,
    required TimeOfDay eveningTime,
    required bool middayEnabled,
    required TimeOfDay middayTime,
    required String userName,
    bool askExactAlarm = false,
  }) async {
    await init();

    // Alarmes exactes : sans l'autorisation, on reste en mode inexact.
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    var exact = await android?.canScheduleExactNotifications() ?? false;
    if (!exact && askExactAlarm && (eveningEnabled || middayEnabled)) {
      await android?.requestExactAlarmsPermission();
      exact = await android?.canScheduleExactNotifications() ?? false;
    }
    final scheduleMode = exact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;

    final namePart = userName.trim().isEmpty ? '' : ' ${userName.trim()}';

    if (eveningEnabled) {
      await _plugin.zonedSchedule(
        _idEvening,
        'Bonsoir$namePart',
        'Pense à noter tes dépenses et bénéfices du jour.',
        _nextInstanceOf(eveningTime),
        _details(),
        androidScheduleMode: scheduleMode,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } else {
      await _plugin.cancel(_idEvening);
    }

    if (middayEnabled) {
      await _plugin.zonedSchedule(
        _idMidday,
        'Point budget$namePart',
        'Un achat ou un encaissement à enregistrer cet après-midi ?',
        _nextInstanceOf(middayTime),
        _details(),
        androidScheduleMode: scheduleMode,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } else {
      await _plugin.cancel(_idMidday);
    }
  }
}