import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class ReminderService {
  ReminderService._();
  static final ReminderService instance = ReminderService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const int _idEvening = 1001;
  static const int _idMidday = 1002;
  static const String _channelId = 'mybudget_reminders';
  static const String _channelName = 'Rappels quotidiens';

  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;

    tz.initializeTimeZones();

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: androidInit);

    await _plugin.initialize(settings);

    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.requestNotificationsPermission();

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
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    );
    return const NotificationDetails(android: androidDetails);
  }

  Future<void> syncReminders({
    required bool eveningEnabled,
    required TimeOfDay eveningTime,
    required bool middayEnabled,
    required TimeOfDay middayTime,
    required String userName,
  }) async {
    await init();

    final namePart = userName.trim().isEmpty ? '' : ' ${userName.trim()}';

    if (eveningEnabled) {
      await _plugin.zonedSchedule(
        _idEvening,
        'Bonsoir$namePart',
        'Pense à noter tes dépenses et bénéfices du jour.',
        _nextInstanceOf(eveningTime),
        _details(),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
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
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } else {
      await _plugin.cancel(_idMidday);
    }
  }
}