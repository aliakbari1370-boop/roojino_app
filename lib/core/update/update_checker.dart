import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:url_launcher/url_launcher.dart';

import '../network/api_client.dart';
import '../network/api_constants.dart';
import '../theme/app_colors.dart';

/// شماره بیلد این نسخه؛ با هر انتشار جدید همراه build number در pubspec بالا ببرید.
const int kAppBuild = 2;

/// اگر سرور نسخهٔ جدیدتری اعلام کرده باشد، پاپ‌آپ «به‌روزرسانی» نشان می‌دهد.
/// هرگز استثنا پرتاب نمی‌کند و در صورت خطا چیزی نشان نمی‌دهد.
class UpdateChecker {
  UpdateChecker._();
  static bool _done = false;

  static int _n(dynamic v) => v is num ? v.toInt() : int.tryParse('${v ?? ''}') ?? 0;

  static Future<void> check(BuildContext context) async {
    if (_done) return;
    _done = true;
    try {
      final j = await ApiClient().getJson('/status').timeout(const Duration(seconds: 8));
      final app = j['app'];
      if (app is! Map) return;
      final latest = _n(app['latest_build']);
      final min = _n(app['min_build']);
      if (latest <= kAppBuild) return;
      final force = min > kAppBuild;
      final box = Hive.box<dynamic>(ApiConstants.cacheBox);
      if (!force && _n(box.get('update_snooze_build')) >= latest) return;
      if (!context.mounted) return;
      final msg = '${app['message'] ?? ''}'.trim();
      final go = await showDialog<bool>(
        context: context,
        barrierDismissible: !force,
        builder: (ctx) => PopScope(
          canPop: !force,
          child: AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Row(children: [
              const Icon(Icons.system_update_rounded, color: AppColors.gold),
              const SizedBox(width: 8),
              Expanded(child: Text(force ? 'به‌روزرسانی ضروری' : 'نسخهٔ جدید روژینو')),
            ]),
            content: Text(msg.isNotEmpty
                ? msg
                : 'نسخهٔ جدیدتر روژینو با امکانات و رفع اشکال‌های تازه منتشر شده است. لطفاً برنامه را به‌روزرسانی کنید.'),
            actions: [
              if (!force)
                TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('بعداً')),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: AppColors.gold, foregroundColor: Colors.black),
                onPressed: () => Navigator.of(ctx).pop(true),
                child: const Text('به‌روزرسانی'),
              ),
            ],
          ),
        ),
      );
      if (go == true) {
        final ok = await launchUrl(Uri.parse('bazaar://details?id=com.roojino.app'),
            mode: LaunchMode.externalApplication).catchError((_) => false);
        if (!ok) {
          final url = '${app['url'] ?? ''}'.startsWith('http') ? '${app['url']}' : 'https://cafebazaar.ir/app/com.roojino.app';
          await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication).catchError((_) => false);
        }
        if (force) _done = false; // بعد از برگشت دوباره بپرس
      } else if (!force) {
        await box.put('update_snooze_build', latest);
      }
    } catch (_) {}
  }
}
