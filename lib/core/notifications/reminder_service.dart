import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:mybudget/core/format.dart';
import 'package:mybudget/core/i18n.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class ReminderService {
  ReminderService._();
  static final ReminderService instance = ReminderService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

 static const MethodChannel _alarmChannel =
      MethodChannel('com.nexprime.mybudget/alarms');
      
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

  Future<bool> canScheduleExactAlarms() async {
    try {
      final res =
          await _alarmChannel.invokeMethod<bool>('canScheduleExactAlarms');
      return res ?? false;
    } catch (_) {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      return await android?.canScheduleExactNotifications() ?? false;
    }
  }

  Future<void> openExactAlarmSettings() async {
    try {
      await _alarmChannel.invokeMethod<void>('openExactAlarmSettings');
    } catch (_) {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await android?.requestExactAlarmsPermission();
    }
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
    AppLocale lang = AppLocale.fr,
  }) async {
    await init();

    final scheduleMode =
        await _resolveScheduleMode(askExactAlarm: askExactAlarm);
    final namePart = userName.trim().isEmpty ? '' : ' ${userName.trim()}';

    if (eveningEnabled) {
      await _plugin.zonedSchedule(
        _idEvening,
        trFor(lang, 'notif_evening_title', params: {'name': namePart}),
        trFor(lang, 'notif_evening_body'),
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
        trFor(lang, 'notif_midday_title', params: {'name': namePart}),
        trFor(lang, 'notif_midday_body'),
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

  /// Alerte immédiate quand une dépense fait franchir 50 %, 80 % ou le plafond.
  /// Seul le palier le plus haut franchi est notifié, une fois.
  Future<void> notifyBudgetThreshold({
    required String categoryId,
    required String categoryName,
    required int beforeCents,
    required int afterCents,
    required int limitCents,
    required String currency,
    required AppLocale lang,
  }) async {
    if (limitCents <= 0) return;

    final String level;
    if (beforeCents <= limitCents && afterCents > limitCents) {
      level = 'over';
    } else if (beforeCents * 100 < limitCents * 80 &&
        afterCents * 100 >= limitCents * 80 &&
        afterCents <= limitCents) {
      level = '80';
    } else if (beforeCents * 100 < limitCents * 50 &&
        afterCents * 100 >= limitCents * 50 &&
        afterCents * 100 < limitCents * 80) {
      level = '50';
    } else {
      return;
    }

    final params = {
      'name': categoryName,
      'pct': '${(afterCents * 100 / limitCents).round()}',
      'amount': money((afterCents - limitCents).abs() / 100.0, currency),
    };

    await init();
    await _plugin.show(
      // Un identifiant par catégorie : la nouvelle alerte remplace l'ancienne.
      2000 + categoryId.hashCode.abs() % 100000,
      trFor(lang, 'notif_${level}_title', params: params),
      trFor(lang, 'notif_${level}_body', params: params),
      _details(),
    );
  }
}