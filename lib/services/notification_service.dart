import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:adhan/adhan.dart';
import 'dart:io' show Platform;
import 'package:shared_preferences/shared_preferences.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();

  factory NotificationService() {
    return _instance;
  }

  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static const String _notificationPrefKey = 'notifications_enabled';
  
  Future<void> init() async {
    if (kIsWeb) return; // Notifications not supported on web in this way
    
    // ...
    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Europe/Istanbul'));

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings initializationSettingsDarwin =
        DarwinInitializationSettings(
      requestSoundPermission: true,
      requestBadgePermission: true,
      requestAlertPermission: true,
    );

    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsDarwin,
      macOS: initializationSettingsDarwin,
    );

    await _flutterLocalNotificationsPlugin.initialize(
      settings: initializationSettings,
      onDidReceiveNotificationResponse: _onSelectNotification,
    );
  }

  void _onSelectNotification(NotificationResponse details) {
    print('Notification pressed: ${details.payload}');
  }

  Future<void> requestPermissions() async {
    if (kIsWeb) return;
    
    if (Platform.isIOS || Platform.isMacOS) {
      await _flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          );
      await _flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
              MacOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          );
    } else if (Platform.isAndroid) {
      final AndroidFlutterLocalNotificationsPlugin? androidImplementation =
          _flutterLocalNotificationsPlugin
              .resolvePlatformSpecificImplementation<
                  AndroidFlutterLocalNotificationsPlugin>();

      await androidImplementation?.requestNotificationsPermission();
    }
  }

  Future<bool> areNotificationsEnabled() async {
    if (kIsWeb) return false;
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_notificationPrefKey) ?? false;
  }

  Future<int> getWarningMinutes() async {
    if (kIsWeb) return 15;
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt('warning_minutes') ?? 15;
  }

  Future<void> setWarningMinutes(int minutes) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('warning_minutes', minutes);
  }

  Future<void> toggleNotifications(bool enable, Map<Prayer, DateTime> times) async {
    if (kIsWeb) return;
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_notificationPrefKey, enable);

    if (enable) {
      await requestPermissions();
      await schedulePrayerNotifications(times);
    } else {
      await cancelAllNotifications();
    }
  }

  Future<void> schedulePrayerNotifications(Map<Prayer, DateTime> times) async {
    if (kIsWeb) return;
    
    await cancelAllNotifications();
    if (!(await areNotificationsEnabled())) return;
    
    final int warningMins = await getWarningMinutes();

    times.forEach((prayer, dateTime) {
      if (prayer != Prayer.none) {
        if (dateTime.isAfter(DateTime.now())) {
          // 1. Exact Time Notification (Loud Ezan)
          _scheduleSingleNotification(
            id: prayer.index * 10,
            title: '${_getPrayerNameTurkish(prayer)} Vakti!',
            body: 'Hadi, namaz vakti geldi. Allah kabul etsin.',
            scheduledTime: dateTime,
            isEzan: true,
          );
          
          // 2. Variable-Minute Warning (Silent/Default)
          final warningTime = dateTime.subtract(Duration(minutes: warningMins));
          if (warningTime.isAfter(DateTime.now())) {
            _scheduleSingleNotification(
              id: prayer.index * 10 + 1,
              title: '${_getPrayerNameTurkish(prayer)} Vaktine Son $warningMins Dakika',
              body: 'Tedarikini gör, namaz vakti yaklaşıyor.',
              scheduledTime: warningTime,
              isEzan: false,
            );
          }
        }
      }
    });

    print('Scheduled notifications for ${times.length} prayers.');
  }

  Future<void> _scheduleSingleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledTime,
    bool isEzan = false,
  }) async {
    if (kIsWeb) return;
    
    AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
      isEzan ? 'ezan_vakti_loud' : 'ezan_vakti_normal',
      isEzan ? 'Ezan Vakti Sesli Bildirimleri' : 'Ezan Vakti Hatırlatıcıları',
      channelDescription: isEzan ? 'Namaz vakti girdiğinde ezan okur.' : 'Namaz öncesi hatırlatmalar yapar.',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      sound: isEzan ? const RawResourceAndroidNotificationSound('ezan') : null,
      enableVibration: true,
    );
    
    DarwinNotificationDetails iosPlatformChannelSpecifics =
        DarwinNotificationDetails(
          presentSound: true,
          presentAlert: true,
          sound: isEzan ? 'ezan.mp3' : null,
        );

    NotificationDetails platformChannelSpecifics = NotificationDetails(
        android: androidPlatformChannelSpecifics, iOS: iosPlatformChannelSpecifics);

    final tz.TZDateTime tzTime = tz.TZDateTime.from(scheduledTime, tz.local);

    await _flutterLocalNotificationsPlugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tzTime,
      notificationDetails: platformChannelSpecifics,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time, // repeat daily
    );
  }

  Future<void> cancelAllNotifications() async {
    if (kIsWeb) return;
    await _flutterLocalNotificationsPlugin.cancelAll();
  }
  
  String _getPrayerNameTurkish(Prayer prayer) {
    switch (prayer) {
      case Prayer.fajr: return 'İmsak';
      case Prayer.sunrise: return 'Güneş';
      case Prayer.dhuhr: return 'Öğle';
      case Prayer.asr: return 'İkindi';
      case Prayer.maghrib: return 'Akşam';
      case Prayer.isha: return 'Yatsı';
      default: return 'Zaman';
    }
  }
}
