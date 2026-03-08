import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:adhan/adhan.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'dart:io' show File, Platform;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

enum NotificationSoundType { defaultSound, ezan, custom }

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();

  factory NotificationService() {
    return _instance;
  }

  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static const String _notificationPrefKey = 'notifications_enabled';
  static const String _soundTypePrefKey = 'notification_sound_type';
  static const String _customSoundPathPrefKey = 'custom_sound_path';
  static const String _channelIdSuffixPrefKey = 'notification_channel_id_suffix';
  
  Future<void> init() async {
    if (kIsWeb) return; // Notifications not supported on web in this way
    
    // ...
    tz.initializeTimeZones();
    try {
      final String currentTimeZone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(currentTimeZone));
    } catch (e) {
      // Fallback to Turkey if detection fails
      tz.setLocalLocation(tz.getLocation('Europe/Istanbul'));
    }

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

  Future<NotificationSoundType> getSoundType() async {
    final prefs = await SharedPreferences.getInstance();
    final index = prefs.getInt(_soundTypePrefKey) ?? 1; // Default to Ezan (index 1)
    return NotificationSoundType.values[index];
  }

  Future<void> setSoundType(NotificationSoundType type) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_soundTypePrefKey, type.index);
    await _incrementChannelIdSuffix();
  }

  Future<String?> getCustomSoundPath() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_customSoundPathPrefKey);
  }

  Future<void> _incrementChannelIdSuffix() async {
    final prefs = await SharedPreferences.getInstance();
    int current = prefs.getInt(_channelIdSuffixPrefKey) ?? 0;
    await prefs.setInt(_channelIdSuffixPrefKey, current + 1);
  }

  Future<String> _getChannelId(bool isEzan) async {
    final prefs = await SharedPreferences.getInstance();
    int suffix = prefs.getInt(_channelIdSuffixPrefKey) ?? 0;
    String base = isEzan ? 'ezan_vakti_loud_v' : 'ezan_vakti_normal_v';
    return '${base}3_$suffix';
  }

  Future<void> pickCustomSound() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['mp3', 'wav', 'm4a'],
    );

    if (result != null && result.files.single.path != null) {
      final File file = File(result.files.single.path!);
      final directory = await getApplicationDocumentsDirectory();
      final String fileName = p.basename(file.path);
      final String newPath = p.join(directory.path, fileName);
      
      // Copy file to app directory for permanence
      await file.copy(newPath);
      
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_customSoundPathPrefKey, newPath);
      await setSoundType(NotificationSoundType.custom);
    }
  }

  Future<void> toggleNotifications(bool enable, Map<Prayer, DateTime> times) async {
    if (kIsWeb) return;
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_notificationPrefKey, enable);

    if (enable) {
      await requestPermissions();
      // On toggle, we need to handle today/tomorrow explicitly in HomeScreen or pass here.
      // But HomeScreen calls it with single day by default.
      await schedulePrayerNotifications(times);
    } else {
      await cancelAllNotifications();
    }
  }

  Future<void> schedulePrayerNotifications(Map<Prayer, DateTime> todayTimes, [Map<Prayer, DateTime>? tomorrowTimes]) async {
    if (kIsWeb) return;
    
    await cancelAllNotifications();
    if (!(await areNotificationsEnabled())) return;
    
    final int warningMins = await getWarningMinutes();

    // Schedule Today
    _scheduleMapOfTimes(todayTimes, warningMins, 0);
    
    // Schedule Tomorrow (if provided)
    if (tomorrowTimes != null) {
      _scheduleMapOfTimes(tomorrowTimes, warningMins, 100); // Offset IDs by 100 for tomorrow
    }
  }

  void _scheduleMapOfTimes(Map<Prayer, DateTime> times, int warningMins, int idOffset) {
    times.forEach((prayer, dateTime) {
      if (prayer != Prayer.none) {
        if (dateTime.isAfter(DateTime.now())) {
          // 1. Exact Time Notification (Loud Ezan)
          _scheduleSingleNotification(
            id: idOffset + prayer.index * 10,
            title: '${_getPrayerNameTurkish(prayer)} Vakti!',
            body: 'Hadi, namaz vakti geldi. Allah kabul etsin.',
            scheduledTime: dateTime,
            isEzan: true,
          );
        }
          
        // 2. Variable-Minute Warning (Silent/Default)
        final warningTime = dateTime.subtract(Duration(minutes: warningMins));
        if (warningTime.isAfter(DateTime.now())) {
          _scheduleSingleNotification(
            id: idOffset + prayer.index * 10 + 1,
            title: '${_getPrayerNameTurkish(prayer)} Vaktine Son $warningMins Dakika',
            body: 'Tedarikini gör, namaz vakti yaklaşıyor.',
            scheduledTime: warningTime,
            isEzan: false,
          );
        }
      }
    });
  }

  Future<void> _scheduleSingleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledTime,
    bool isEzan = false,
  }) async {
    if (kIsWeb) return;
    
    final soundType = await getSoundType();
    final customPath = await getCustomSoundPath();
    final channelId = await _getChannelId(isEzan);

    AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
      channelId,
      isEzan ? 'Ezan Vakti Sesli Bildirimleri' : 'Ezan Vakti Hatırlatıcıları',
      channelDescription: isEzan ? 'Namaz vakti girdiğinde ezan okur.' : 'Namaz öncesi hatırlatmalar yapar.',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      sound: isEzan 
          ? (soundType == NotificationSoundType.ezan 
              ? const RawResourceAndroidNotificationSound('ezan')
              : (soundType == NotificationSoundType.custom && customPath != null 
                  ? UriAndroidNotificationSound(customPath) 
                  : null))
          : null,
      enableVibration: true,
      audioAttributesUsage: isEzan ? AudioAttributesUsage.alarm : AudioAttributesUsage.notification,
      category: isEzan ? AndroidNotificationCategory.alarm : AndroidNotificationCategory.reminder,
      fullScreenIntent: isEzan,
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

  Future<void> showTestNotification() async {
    if (kIsWeb) return;
    
    final soundType = await getSoundType();
    final customPath = await getCustomSoundPath();
    final channelId = await _getChannelId(true);

    AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
      channelId,
      'Ezan Vakti Sesli Bildirimleri',
      channelDescription: 'Namaz vakti girdiğinde ezan okur.',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      sound: soundType == NotificationSoundType.ezan 
          ? const RawResourceAndroidNotificationSound('ezan')
          : (soundType == NotificationSoundType.custom && customPath != null 
              ? UriAndroidNotificationSound(customPath) 
              : null),
      enableVibration: true,
      audioAttributesUsage: AudioAttributesUsage.alarm,
      category: AndroidNotificationCategory.alarm,
      fullScreenIntent: true,
    );
    
    DarwinNotificationDetails iosPlatformChannelSpecifics =
        DarwinNotificationDetails(
          presentSound: true,
          presentAlert: true,
          sound: soundType == NotificationSoundType.ezan 
              ? 'ezan.mp3' 
              : (soundType == NotificationSoundType.custom && customPath != null 
                  ? p.basename(customPath) 
                  : null),
        );

    NotificationDetails platformChannelSpecifics = NotificationDetails(
        android: androidPlatformChannelSpecifics, iOS: iosPlatformChannelSpecifics);

    await _flutterLocalNotificationsPlugin.show(
      id: 999,
      title: 'Test Bildirimi',
      body: 'Bu bir test bildirimidir. Ezan sesi duyulmalıdır.',
      notificationDetails: platformChannelSpecifics,
    );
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
