import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'dart:convert';
import '../schedule/models/user_answers.dart';
import '../schedule/generator/schedule_generator.dart';
import '../schedule/generator/schedule_generator_407.dart'; // 🆕
import 'done_blocks_service.dart';
import 'package:timezone/timezone.dart' as tz;

/// سرویس اعلان‌ها
class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const int _studyReminderId = 1001;
  static const int _goodNightId = 1002;
  static const int _missedDayId = 1003;
  static const int _blockReminderBaseId = 2000;

  static const String _channelId = 'study_app_alarm_channel';
  static const String _channelName = 'اعلان‌های اپ درسی';
  static const String _channelDesc = 'یادآوری مطالعه و پیام‌های انگیزشی';

  // ==========================================================
  //              راه‌اندازی اولیه
  // ==========================================================
  static Future<void> init() async {
    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Tehran'));

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _plugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTap,
    );

    await _requestPermissions();
  }

  static Future<void> _requestPermissions() async {
    final androidImpl =
        _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    if (androidImpl != null) {
      await androidImpl.requestNotificationsPermission();
      await androidImpl.requestExactAlarmsPermission();
    }
  }

  static void _onNotificationTap(NotificationResponse response) {
    print('🔔 Notification tapped: ${response.payload}');
  }

  static NotificationDetails _details({
    String? title,
    String? body,
  }) {
    return const NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDesc,
        importance: Importance.max,
        priority: Priority.max,
        icon: '@mipmap/ic_launcher',
        playSound: true,
        enableVibration: true,
        enableLights: true,
        category: AndroidNotificationCategory.alarm,
        visibility: NotificationVisibility.public,
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        interruptionLevel: InterruptionLevel.timeSensitive,
      ),
    );
  }

  static Future<void> showTestNotification() async {
    await _plugin.show(
      9999,
      '🔔 تست اعلان',
      'اگه این رو می‌بینی، اعلان کار می‌کنه ✅',
      _details(),
    );
    print('🔔 تست اعلان فوری فرستاده شد');
  }

  static Future<void> showTestScheduledNotification() async {
    final testTime = tz.TZDateTime.now(tz.local).add(
      const Duration(seconds: 15),
    );

    await _plugin.zonedSchedule(
      9998,
      '⏰ تست زمان‌بندی',
      'زمان‌بندی ۱۵ ثانیه‌ای کار می‌کنه ✅',
      testTime,
      _details(),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      payload: 'test_scheduled',
    );

    print('⏰ تست زمان‌بندی برای ۱۵ ثانیه دیگه ثبت شد');
  }

  static const int pomodoroFocusEndId = 3001;
  static const int pomodoroBreakEndId = 3002;

  static Future<void> cancelPomodoro() async {
    await cancel(pomodoroFocusEndId);
    await cancel(pomodoroBreakEndId);
  }

  static Future<void> scheduleStudyReminder({
    required int hour,
    required int minute,
  }) async {
    await cancel(_studyReminderId);

    final scheduledTime = _nextInstanceOf(hour, minute);

    print('🔍 Scheduling reminder for: $scheduledTime');

    await _plugin.zonedSchedule(
      _studyReminderId,
      'وقت مطالعه‌ست! 📚',
      'برنامه‌ت منتظرته. بیا شروع کنیم 💪',
      scheduledTime,
      _details(),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      payload: 'study_reminder',
    );

    print('✅ Study reminder scheduled for $hour:$minute daily');
  }

  // ==========================================================
  //              یادآوری شبانه
  // ==========================================================
  static Future<void> checkAndScheduleMissedDayReminder() async {
    final prefs = await SharedPreferences.getInstance();
    final enabled = prefs.getBool('missedDayReminderEnabled') ?? true;

    if (!enabled) {
      await _plugin.cancel(_missedDayId);
      print('🔕 Missed day reminder: disabled');
      return;
    }

    final hasSchedule = await _hasScheduleToday();
    final hasAnyTickToday = await _hasAnyTickToday();

    await _plugin.cancel(_missedDayId);

    if (!hasSchedule) {
      print('🏖️ روز تعطیله → نمی‌خواد');
      return;
    }

    if (hasAnyTickToday) {
      print('✅ حتی یه تیک زده → نمی‌خواد');
      return;
    }

    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      22, 0,
    );

    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    await _plugin.zonedSchedule(
      _missedDayId,
      _getRandomMissedDayTitle(),
      _getRandomMissedDayMessage(),
      scheduled,
      _details(),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      payload: 'missed_day',
    );

    print('📅 هیچی تیک نزده → نوتیف برای امشب تنظیم شد');
  }

  static const int pomodoroBaseId = 3000;
  static const int pomodoroMaxId = 3100;

  static Future<void> schedulePomodoro({
    required int id,
    required String title,
    required String body,
    required Duration after,
  }) async {
    if (after.inSeconds <= 0) return;

    final scheduled = tz.TZDateTime.now(tz.local).add(after);

    await _plugin.zonedSchedule(
      id,
      title,
      body,
      scheduled,
      _details(),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      payload: 'pomodoro',
    );
  }

  static Future<void> cancelAllPomodoro() async {
    final pending = await _plugin.pendingNotificationRequests();
    for (final p in pending) {
      if (p.id >= pomodoroBaseId && p.id < pomodoroMaxId) {
        await _plugin.cancel(p.id);
      }
    }
  }

  static Future<bool> _hasAnyTickToday() async {
    final prefs = await SharedPreferences.getInstance();
    final todayKey = _todayDateKey();
    final doneBlocks = prefs.getStringList('doneBlocks') ?? [];
    return doneBlocks.any((id) => id.startsWith('$todayKey|'));
  }

  static Future<bool> _allTickedToday() async {
    final prefs = await SharedPreferences.getInstance();
    final answersStr = prefs.getString('userAnswers');
    if (answersStr == null) return true;

    try {
      final answers = UserAnswers.fromJson(
        jsonDecode(answersStr) as Map<String, dynamic>,
      );

      // 🆕 سوییچ بین 406 و 407 بر اساس grade
      final plan = answers.grade == 'یازدهم'
          ? ScheduleGenerator407(answers).generatePlan()
          : ScheduleGenerator(answers).generatePlan();

      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);

      for (final week in plan.weeks) {
        for (final day in week.days) {
          final d = DateTime(
            day.date.year,
            day.date.month,
            day.date.day,
          );
          if (d != today) continue;

          final studyBlocks = day.blocks.where((b) => !b.isBreak).toList();
          if (studyBlocks.isEmpty) return true;

          final doneBlocks = prefs.getStringList('doneBlocks') ?? [];
          for (final b in studyBlocks) {
            final id = makeBlockId(
              date: day.date,
              unitId: b.unitId,
              kind: b.kind,
              partNumber: b.partNumber,
            );
            if (!doneBlocks.contains(id)) return false;
          }
          return true;
        }
      }
    } catch (e) {
      print('❌ Error checking all ticked: $e');
    }
    return true;
  }

  static Future<bool> _hasScheduleToday() async {
    final prefs = await SharedPreferences.getInstance();
    final answersStr = prefs.getString('userAnswers');
    if (answersStr == null) return false;

    try {
      final answers = UserAnswers.fromJson(
        jsonDecode(answersStr) as Map<String, dynamic>,
      );

      // 🆕 سوییچ بین 406 و 407 بر اساس grade
      final plan = answers.grade == 'یازدهم'
          ? ScheduleGenerator407(answers).generatePlan()
          : ScheduleGenerator(answers).generatePlan();

      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);

      for (final week in plan.weeks) {
        for (final day in week.days) {
          final d = DateTime(
            day.date.year,
            day.date.month,
            day.date.day,
          );
          if (d == today) {
            return day.blocks.where((b) => !b.isBreak).isNotEmpty;
          }
        }
      }
    } catch (e) {
      print('❌ Error checking schedule: $e');
    }
    return false;
  }

  static String _todayDateKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  static Future<void> scheduleGoodNight({
    required String userName,
  }) async {
    await cancel(_goodNightId);

    final message = _getRandomGoodNightMessage();
    final shortName = userName.trim().split(' ').first;

    final title = 'شبت بخیر 🌙';
    final body = '$shortName جان، $message';

    final scheduledTime = _nextInstanceOf(22, 30);

    await _plugin.zonedSchedule(
      _goodNightId,
      title,
      body,
      scheduledTime,
      _details(),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      payload: 'good_night',
    );

    print('✅ Good night scheduled for 22:30 daily');
  }

  static Future<void> scheduleBlockReminder({
    required int id,
    required String lessonName,
    required String unitName,
    required DateTime startTime,
  }) async {
    final reminderTime = startTime.subtract(const Duration(minutes: 10));

    if (reminderTime.isBefore(DateTime.now())) return;

    await _plugin.zonedSchedule(
      _blockReminderBaseId + id,
      '۱۰ دقیقه دیگه کلاس داری ⏰',
      '$lessonName - $unitName',
      tz.TZDateTime.from(reminderTime, tz.local),
      _details(),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      payload: 'block_reminder',
    );
  }

  static Future<void> cancel(int id) async {
    await _plugin.cancel(id);
  }

  static Future<void> cancelAll() async {
    await _plugin.cancel(_studyReminderId);
    await _plugin.cancel(_goodNightId);
    await _plugin.cancel(_missedDayId);
    await cancelAllBlockReminders();
  }

  static Future<void> cancelAllBlockReminders() async {
    final pending = await _plugin.pendingNotificationRequests();
    for (final p in pending) {
      if (p.id >= _blockReminderBaseId) {
        await _plugin.cancel(p.id);
      }
    }
  }

  static Future<void> printPendingNotifications() async {
    final pending = await _plugin.pendingNotificationRequests();
    print('═══════════════════════════════');
    print('📋 Pending notifications: ${pending.length}');
    for (final p in pending) {
      print('   ID: ${p.id} | Title: ${p.title}');
    }
    print('═══════════════════════════════');
  }

  static Future<void> applyFromSettings({
    required String userName,
  }) async {
    final prefs = await SharedPreferences.getInstance();

    final notificationsEnabled =
        prefs.getBool('notificationsEnabled') ?? true;
    final reminderTime = prefs.getString('reminderTime') ?? '20:00';
    final goodNightEnabled =
        prefs.getBool('goodNightEnabled') ?? true;

    await cancelAllBlockReminders();

    if (notificationsEnabled) {
      final parts = reminderTime.split(':');
      final h = int.tryParse(parts[0]) ?? 20;
      final m = int.tryParse(parts[1]) ?? 0;
      await scheduleStudyReminder(hour: h, minute: m);
    } else {
      await cancel(_studyReminderId);
    }

    if (goodNightEnabled && userName.isNotEmpty) {
      await scheduleGoodNight(userName: userName);
    } else {
      await cancel(_goodNightId);
    }

    await checkAndScheduleMissedDayReminder();
  }

  static tz.TZDateTime _nextInstanceOf(int hour, int minute) {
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
  }

  static const List<String> _missedDayTitles = [
    '🌙 فردا منتظرتم',
    '💚 فردا با هم شروع کنیم',
    '✨ یه فرصت جدید',
    '🌱 فردا یه قدم بردار',
    '🌟 منتظرتم',
  ];

  static const List<String> _missedDayMessages = [
    'امروز یه استراحت بود 🌙\nفردا با انرژی برگرد 💚',
    'هر روز فرصت جدیدیه ✨\nفردا منتظرتم',
    'شروع کردن سخته، ولی تو می‌تونی\nفردا یه قدم بردار 🌱',
    'امروز فرصت نشد؟ اشکالی نداره\nفردا با هم می‌خونیم 📚',
    'یه روز استراحت هم لازمه\nفردا با قدرت برگرد 💪',
    'امیدت رو از دست نده\nفردا روز جدیده 🌟',
  ];

  static String _getRandomMissedDayTitle() {
    final random = Random();
    return _missedDayTitles[random.nextInt(_missedDayTitles.length)];
  }

  static String _getRandomMissedDayMessage() {
    final random = Random();
    return _missedDayMessages[random.nextInt(_missedDayMessages.length)];
  }

  static const List<String> _goodNightMessages = [
    'خواستم بگم با انگیزه ادامه بده 🌙',
    'به جای عجله برای رسیدن، از مسیر رشدت لذت ببر ✨',
    'هر روزی که تلاش می‌کنی، یه قدم به هدفت نزدیک‌تری 🌟',
    'امروزت هر چقدر هم سخت بود، فردا فرصت جدیده 🌙',
    'خودت رو باور داشته باش، تو داری عالی پیش می‌ری 💪',
    'استراحت هم بخشی از پیشرفته، خوب بخواب 🌙',
    'یه روز دیگه از تلاشت گذشت، به خودت افتخار کن ✨',
    'فردا با انرژی بیشتری ادامه بده 💫',
    'هدفت رو یادت باشه، تو می‌تونی 🌟',
    'خواب خوب = ذهن آماده برای فردا 🌙',
  ];

  static String _getRandomGoodNightMessage() {
    final random = Random();
    return _goodNightMessages[random.nextInt(_goodNightMessages.length)];
  }
}