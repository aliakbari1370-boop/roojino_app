import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'app.dart';
import 'core/notifications/alert_watcher.dart';
import 'core/notifications/push_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  await Hive.openBox('app_cache');
  try {
    await PushService.init().timeout(const Duration(seconds: 8));
  } catch (e) {
    debugPrint('push init skipped: $e');
  }
  runApp(const ProviderScope(child: RoojinoApp()));
  AlertWatcher.instance.start();
}
