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
  static const int _idTest = 9999;

  static const String _channelId = 'mybudget_reminders_v4';
  static const String _channelName = 'Rappels quotidiens';

  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;

    tz.initializeTimeZones();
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

    const channel = AndroidNotificationChannel(
      _channelId,
      _channelName,
      description: 'Rappels pour noter dépenses et revenus',
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
    );
    await androidPlugin?.createNotificationChannel(channel);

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
    if (!scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  NotificationDetails _details() {
    const androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: 'Rappels pour noter dépenses et revenus',
      importance: Importance.max,
      priority: Priority.max,
      playSound: true,
      enableVibration: true,
      category: AndroidNotificationCategory.reminder,
      icon: 'ic_stat_notification',
    );
    return const NotificationDetails(android: androidDetails);
  }

  Future<void> showTestNow() async {
    await init();
    await _plugin.show(
      _idTest,
      'Test mybudget',
      'Si tu vois ce message, le canal et l’icône fonctionnent.',
      _details(),
    );
  }

  Future<void> scheduleTestIn(Duration delay) async {
    await init();
    final target = tz.TZDateTime.now(tz.local).add(delay);
    final mode = await _resolveScheduleMode(askExactAlarm: false);

    await _plugin.zonedSchedule(
      _idTest,
      'Rappel test mybudget',
      'Déclenchement programmé vérifié.',
      target,
      _details(),
      androidScheduleMode: mode,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  Future<AndroidScheduleMode> _resolveScheduleMode({
    required bool askExactAlarm,
  }) async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    var exact = await android?.canScheduleExactNotifications() ?? false;
    if (!exact && askExactAlarm) {
      await android?.requestExactAlarmsPermission();
      exact = await android?.canScheduleExactNotifications() ?? false;
    }
    return exact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
  }

  Future<List<int>> pendingIds() async {
    await init();
    final pending = await _plugin.pendingNotificationRequests();
    return pending.map((e) => e.id).toList();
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

    final scheduleMode =
        await _resolveScheduleMode(askExactAlarm: askExactAlarm);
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