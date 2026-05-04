import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'dart:developer' as dev;
import 'dart:io';

class NotificationService {
  static final plugin = FlutterLocalNotificationsPlugin();

  static Future<void> init() async {
    dev.log("NotificationService: Starting Initialization...");
    tz.initializeTimeZones();
    
    // Set Timezone to India (Asia/Kolkata)
    try {
      tz.setLocalLocation(tz.getLocation('Asia/Kolkata'));
      dev.log("NotificationService: Timezone set to Asia/Kolkata");
    } catch (e) {
      dev.log("NotificationService: Timezone error, using UTC: $e");
      tz.setLocalLocation(tz.UTC);
    }

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    
    final InitializationSettings settings = const InitializationSettings(
      android: androidInit,
    );

    await plugin.initialize(
      settings,
      onDidReceiveNotificationResponse: (NotificationResponse details) {
        dev.log("NotificationService: Notification Clicked!");
      },
    );

    // Define a High Importance Channel
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      'high_importance_channel', // id
      'Task Reminders', // title
      description: 'Used for important task notifications.', // description
      importance: Importance.max,
    );

    await plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);

    if (Platform.isAndroid) {
      final androidPlugin = plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      
      // Request Notification Permission (Android 13+)
      await androidPlugin?.requestNotificationsPermission();
      
      // Request Exact Alarm Permission (Android 12+)
      await androidPlugin?.requestExactAlarmsPermission();
    }
    
    dev.log("NotificationService: Fully Initialized.");
  }

  // Method to show notification instantly (for testing)
  static Future<void> showInstant(String title, String body) async {
    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'high_importance_channel',
      'Task Reminders',
      importance: Importance.max,
      priority: Priority.high,
    );

    const NotificationDetails details = NotificationDetails(android: androidDetails);

    await plugin.show(
      0,
      title,
      body,
      details,
    );
    dev.log("NotificationService: Instant Notification Sent.");
  }

  static Future<void> schedule(String title, DateTime time) async {
    dev.log("NotificationService: Scheduling for $time");
    
    final scheduledDate = tz.TZDateTime.from(time, tz.local);
    
    // If the time is in the past, don't schedule
    if (scheduledDate.isBefore(tz.TZDateTime.now(tz.local))) {
      dev.log("NotificationService: Cannot schedule in the past.");
      return;
    }

    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'high_importance_channel',
      'Task Reminders',
      importance: Importance.max,
      priority: Priority.high,
      fullScreenIntent: true,
    );

    const NotificationDetails details = NotificationDetails(android: androidDetails);

    await plugin.zonedSchedule(
      title.hashCode.abs(),
      '📝 Task Reminder',
      title,
      scheduledDate,
      details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
    );
    
    dev.log("NotificationService: Scheduled Successfully for $scheduledDate");
  }
}
