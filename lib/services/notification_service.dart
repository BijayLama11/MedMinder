import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz_data;
import '../models/medication.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static bool _initialized = false;

  static Future<void> initialize() async {
    if (_initialized) return;

    tz_data.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Australia/Sydney'));
    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );

    const initSettings = InitializationSettings(android: androidSettings);

    await _plugin.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {},
    );

    // Request permissions for Android 13+
    final AndroidFlutterLocalNotificationsPlugin? androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (androidPlugin != null) {
      await androidPlugin.requestExactAlarmsPermission();
      await androidPlugin.requestNotificationsPermission();
    }

    _initialized = true;
  }

  // Schedule notifications for all dose slots
  static Future<void> scheduleMedicationReminders(Medication medication) async {
    await initialize();

    for (int i = 0; i < medication.doseSlots.length; i++) {
      final slot = medication.doseSlots[i];
      final scheduledTime = _nextOccurrence(slot.time);
      if (scheduledTime == null) continue;

      final notificationId = '${medication.id}_$i'.hashCode.abs() % 100000;

      const androidDetails = AndroidNotificationDetails(
        'medminder_channel',
        'MedMinder Reminders',
        channelDescription: 'Medication dose reminders',
        importance: Importance.high,
        priority: Priority.high,
        color: Color(0xFF5C4EE5),
      );

      // v21 uses named parameters
      await _plugin.zonedSchedule(
        id: notificationId,
        title: '💊 Medication Reminder',
        body:
            'Time to take ${medication.name} — ${medication.dosage} (Dose ${i + 1})',
        scheduledDate: scheduledTime,
        notificationDetails: const NotificationDetails(android: androidDetails),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    }
  }

  // Cancel notifications for a specific medication
  static Future<void> cancelMedicationReminders(Medication medication) async {
    await initialize();
    for (int i = 0; i < medication.doseSlots.length; i++) {
      final notificationId = '${medication.id}_$i'.hashCode.abs() % 100000;
      await _plugin.cancel(id: notificationId);
    }
  }

  // Cancel all notifications
  static Future<void> cancelAll() async {
    await initialize();
    await _plugin.cancelAll();
  }

  // Immediate test notification
  static Future<void> showTestNotification() async {
    await initialize();
    await _plugin.show(
      id: 0,
      title: '💊 MedMinder',
      body: ' Time to take Aspirin — 100mg (Dose 1)',
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'medminder_channel',
          'MedMinder Reminders',
          channelDescription: 'Medication dose reminders',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
    );
  }

  // Parse "8:00 AM" and return next TZDateTime occurrence
  static tz.TZDateTime? _nextOccurrence(String timeString) {
    try {
      final parts = timeString.trim().split(' ');
      if (parts.length < 2) return null;

      final timeParts = parts[0].split(':');
      if (timeParts.length < 2) return null;

      final period = parts[1].toUpperCase();
      int hour = int.parse(timeParts[0]);
      final minute = int.parse(timeParts[1]);

      if (period == 'PM' && hour != 12) hour += 12;
      if (period == 'AM' && hour == 12) hour = 0;

      final now = tz.TZDateTime.now(tz.local);
      var scheduled = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day,
        hour,
        minute,
      );

      if (scheduled.isBefore(now)) {
        scheduled = scheduled.add(const Duration(days: 1));
      }

      return scheduled;
    } catch (e) {
      return null;
    }
  }
}
