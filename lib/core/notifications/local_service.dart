import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// نوتیفیکیشن محلی. همه‌چیز امن است و هرگز استثنا پرتاب نمی‌کند.
class LocalService {
  LocalService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  static const String channelId = 'roojino_alerts';
  static const String channelName = 'هشدارهای روژینو';

  /// کانال هشدار قیمت (با صدای زنگ هشدار و لرزش)
  static const String alarmChannelId = 'roojino_alarm_v1';
  static const String alarmChannelName = 'زنگ هشدار قیمت';

  static final Int64List _vibe = Int64List.fromList(<int>[0, 600, 300, 600, 300, 900]);
  static const UriAndroidNotificationSound _alarmSound =
      UriAndroidNotificationSound('content://settings/system/alarm_alert');

  static Future<void> init() async {
    if (kIsWeb || _ready) return;
    try {
      const settings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      );
      await _plugin.initialize(settings);
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await android?.createNotificationChannel(const AndroidNotificationChannel(
        channelId,
        channelName,
        description: 'پیام‌های مهم',
        importance: Importance.high,
      ));
      await android?.createNotificationChannel(AndroidNotificationChannel(
        alarmChannelId,
        alarmChannelName,
        description: 'وقتی قیمت به هدف هشدار شما برسد، زنگ می‌خورد',
        importance: Importance.max,
        playSound: true,
        sound: _alarmSound,
        audioAttributesUsage: AudioAttributesUsage.alarm,
        enableVibration: true,
        vibrationPattern: _vibe,
      ));
      await android?.requestNotificationsPermission();
      _ready = true;
    } catch (e) {
      debugPrint('LocalService.init failed: $e');
    }
  }

  static Future<void> show(String title, String body) async {
    if (kIsWeb) return;
    try {
      if (!_ready) await init();
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          channelName,
          importance: Importance.high,
          priority: Priority.high,
        ),
      );
      final id = DateTime.now().millisecondsSinceEpoch ~/ 1000 % 2147483647;
      await _plugin.show(id, title, body, details);
    } catch (e) {
      debugPrint('LocalService.show failed: $e');
    }
  }

  /// نوتیف هشدار قیمت با زنگ، لرزش و نمایش روی صفحه‌ی قفل.
  static Future<void> showAlarm(String title, String body, {int? id}) async {
    if (kIsWeb) return;
    try {
      if (!_ready) await init();
      final details = NotificationDetails(
        android: AndroidNotificationDetails(
          alarmChannelId,
          alarmChannelName,
          importance: Importance.max,
          priority: Priority.max,
          category: AndroidNotificationCategory.alarm,
          playSound: true,
          sound: _alarmSound,
          audioAttributesUsage: AudioAttributesUsage.alarm,
          enableVibration: true,
          vibrationPattern: _vibe,
          fullScreenIntent: true,
          visibility: NotificationVisibility.public,
          styleInformation: BigTextStyleInformation(body),
        ),
      );
      final nid = id ?? (DateTime.now().millisecondsSinceEpoch ~/ 1000 % 2147483647);
      await _plugin.show(nid, title, body, details);
    } catch (e) {
      debugPrint('LocalService.showAlarm failed: $e');
    }
  }

  static Future<void> showTest() =>
      showAlarm('روژینو', 'این یک هشدار آزمایشی است. اگر صدا شنیدید، زنگ هشدار فعال است.');
}
