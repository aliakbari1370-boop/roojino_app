import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';

import '../network/api_call.dart';
import '../network/api_client.dart';
import '../network/api_constants.dart';
import 'local_service.dart';

/// هندلر پس‌زمینه؛ باید top-level باشد.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (_) {}
  try {
    if (message.notification != null) return; // سیستم خودش نشان می‌دهد
    final title = message.data['title']?.toString() ?? 'روژینو';
    final body = message.data['body']?.toString() ?? '';
    if (body.isEmpty) return;
    await LocalService.show(title, body);
  } catch (e) {
    debugPrint('bg handler failed: $e');
  }
}

class PushService {
  PushService._();

  static bool _started = false;

  static String _deviceId() {
    try {
      final box = Hive.box<dynamic>(ApiConstants.cacheBox);
      final v = box.get('device_id');
      if (v is String && v.isNotEmpty) return v;
      final id = 'dev_${DateTime.now().millisecondsSinceEpoch}';
      box.put('device_id', id);
      return id;
    } catch (_) {
      return 'dev_${DateTime.now().millisecondsSinceEpoch}';
    }
  }

  static Future<void> _register(String token) async {
    try {
      await apiCall(ApiClient(), 'POST', '/fcm-token', data: {
        'device_id': _deviceId(),
        'token': token,
        'platform': 'android',
      });
    } catch (e) {
      debugPrint('fcm register failed: $e');
    }
  }

  static Future<void> _showMessage(RemoteMessage m) async {
    try {
      final title = m.notification?.title ?? m.data['title']?.toString() ?? 'روژینو';
      final body = m.notification?.body ?? m.data['body']?.toString() ?? '';
      if (body.isEmpty) return;
      await LocalService.show(title, body);
    } catch (e) {
      debugPrint('show message failed: $e');
    }
  }

  /// بدون کرش: اگر Firebase یا گوگل‌پلی‌سرویس نبود فقط لاگ می‌نویسد.
  static Future<void> init() async {
    if (kIsWeb || _started) return;
    _started = true;
    try {
      await LocalService.init();
    } catch (_) {}
    try {
      await Firebase.initializeApp();
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
      final fm = FirebaseMessaging.instance;
      await fm.requestPermission();
      final token = await fm.getToken();
      if (token != null && token.isNotEmpty) {
        await _register(token);
      }
      fm.onTokenRefresh.listen(_register, onError: (_) {});
      FirebaseMessaging.onMessage.listen(_showMessage, onError: (_) {});
      FirebaseMessaging.onMessageOpenedApp.listen(_showMessage, onError: (_) {});
    } catch (e) {
      debugPrint('PushService disabled (no Firebase/GMS): $e');
    }
  }
}
