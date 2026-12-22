import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/status_provider.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/rcard.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/utils/price_format.dart';
import 'privacy_page.dart';
import 'settings_providers.dart';

const String kAppVersion = '1.0.1';

Future<void> openBazaar(BuildContext context) async {
  var ok = false;
  try {
    ok = await launchUrl(Uri.parse('bazaar://details?id=com.roojino.app'),
        mode: LaunchMode.externalApplication);
  } catch (_) {}
  if (!ok) {
    try {
      ok = await launchUrl(
          Uri.parse('https://cafebazaar.ir/app/com.roojino.app'),
          mode: LaunchMode.externalApplication);
    } catch (_) {}
  }
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('باز کردن بازار ممکن نشد.')));
  }
}

/// فقط نسخه‌هایی مثل 1.2.0 یا v1.2 معتبرند؛ مقدارهایی مثل «v2» نادیده گرفته می‌شوند.
List<int>? parseAppVersion(String v) {
  final m = RegExp(r'^v?(\d+)\.(\d+)(?:\.(\d+))?$').firstMatch(v.trim());
  if (m == null) return null;
  return [
    int.parse(m.group(1)!),
    int.parse(m.group(2)!),
    int.parse(m.group(3) ?? '0'),
  ];
}

bool isNewerVersion(String remote, String local) {
  final r = parseAppVersion(remote);
  final l = parseAppVersion(local);
  if (r == null || l == null) return false;
  for (var i = 0; i < 3; i++) {
    if (r[i] != l[i]) return r[i] > l[i];
  }
  return false;
}

Future<void> checkForUpdate(BuildContext context, WidgetRef ref) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    final json = await ref.read(apiClientProvider).getJson('/status');
    final remote = StatusData.fromJson(json).version;
    if (!context.mounted) return;
    if (isNewerVersion(remote, kAppVersion)) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('نسخه‌ی جدید'),
          content: Text(
              'نسخه‌ی ${PriceFormat.toFa(remote)} روژینو منتشر شده است.'),
          actions: [
            TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('بعداً')),
            FilledButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                openBazaar(context);
              },
              child: const Text('بروزرسانی از بازار'),
            ),
          ],
        ),
      );
    } else {
      messenger.showSnackBar(
          const SnackBar(content: Text('شما از آخرین نسخه استفاده می‌کنید.')));
    }
  } catch (e) {
    messenger.showSnackBar(SnackBar(
      content: const Text('آفلاین هستید؛ بررسی بروزرسانی ممکن نشد.'),
      action: SnackBarAction(
          label: 'تلاش مجدد',
          onPressed: () {
            if (context.mounted) checkForUpdate(context, ref);
          }),
    ));
  }
}

const Map<String, String> kAssetChoices = {
  'usdollar': 'دلار',
  'geram18': 'طلای ۱۸ عیار',
  'sekeh-emami': 'سکه امامی',
  'tether': 'تتر',
  'bitcoin': 'بیت‌کوین',
};

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.pal;
    final mode = ref.watch(themeModeProvider);
    final scale = ref.watch(fontScaleProvider);
    final asset = ref.watch(defaultAssetProvider);
    final assetValue = kAssetChoices.containsKey(asset) ? asset : 'usdollar';
    return Scaffold(
      appBar: AppBar(title: const Text('تنظیمات')),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        const SectionHeader(
            title: 'ظاهر برنامه', padding: EdgeInsets.fromLTRB(4, 6, 4, 8)),
        RCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('تم برنامه', style: AppText.bold(AppText.body, color: p.text)),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<ThemeMode>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                      value: ThemeMode.dark,
                      label: Text('تیره'),
                      icon: Icon(Icons.dark_mode_outlined)),
                  ButtonSegment(
                      value: ThemeMode.light,
                      label: Text('روشن'),
                      icon: Icon(Icons.light_mode_outlined)),
                ],
                selected: {mode},
                onSelectionChanged: (s) => saveThemeMode(ref, s.first),
              ),
            ),
            const SizedBox(height: 20),
            Row(children: [
              Text('اندازه‌ی فونت',
                  style: AppText.bold(AppText.body, color: p.text)),
              const Spacer(),
              Text(PriceFormat.toFa('${(scale * 100).round()}٪'),
                  style: AppText.style(AppText.body, color: AppColors.gold)),
            ]),
            Slider(
              value: scale.clamp(0.85, 1.3).toDouble(),
              min: 0.85,
              max: 1.3,
              divisions: 9,
              activeColor: AppColors.gold,
              onChanged: (v) => ref.read(fontScaleProvider.notifier).state = v,
              onChangeEnd: (v) => saveFontScale(ref, v),
            ),
          ]),
        ),
        const SectionHeader(
            title: 'ویجت', padding: EdgeInsets.fromLTRB(4, 18, 4, 8)),
        RCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('دارایی پیش‌فرض ویجت',
                style: AppText.bold(AppText.body, color: p.text)),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: assetValue,
              isExpanded: true,
              decoration: const InputDecoration(border: OutlineInputBorder()),
              items: [
                for (final e in kAssetChoices.entries)
                  DropdownMenuItem(value: e.key, child: Text(e.value)),
              ],
              onChanged: (v) {
                if (v != null) saveDefaultAsset(ref, v);
              },
            ),
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text('در نسخه‌های بعد برای ویجت صفحه‌ی اصلی استفاده می‌شود.',
                  style: AppText.style(AppText.caption, color: p.subtext)),
            ),
          ]),
        ),
        const SectionHeader(
            title: 'درباره', padding: EdgeInsets.fromLTRB(4, 18, 4, 8)),
        RCard(
          padding: EdgeInsets.zero,
          child: Column(children: [
            ListTile(
              leading: const Icon(Icons.system_update_alt, color: AppColors.gold),
              title: const Text('بررسی بروزرسانی'),
              subtitle: Text('مقایسه با آخرین نسخه‌ی منتشرشده',
                  style: AppText.style(AppText.caption, color: p.subtext)),
              onTap: () => checkForUpdate(context, ref),
            ),
            Divider(height: 1, color: p.border),
            ListTile(
              leading: const Icon(Icons.privacy_tip_outlined, color: AppColors.gold),
              title: const Text('حریم خصوصی'),
              subtitle: Text(kPrivacyUrl,
                  textDirection: TextDirection.ltr,
                  style: AppText.style(AppText.caption, color: p.subtext)),
              onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const PrivacyPage())),
              trailing: IconButton(
                tooltip: 'باز کردن در مرورگر',
                icon: const Icon(Icons.open_in_new),
                onPressed: () => openPrivacyUrl(context),
              ),
            ),
            Divider(height: 1, color: p.border),
            ListTile(
              leading: const Icon(Icons.info_outline, color: AppColors.gold),
              title: const Text('درباره‌ی روژینو'),
              onTap: () => showDialog<void>(
                context: context,
                builder: (_) => AlertDialog(
                  title: const Text('روژینو'),
                  content: Text(
                      'قیمت لحظه‌ای طلا، سکه، ارز و کریپتو.\nنسخه ${PriceFormat.toFa(kAppVersion)}\n\nاطلاعات این برنامه صرفاً جنبه‌ی آگاهی‌رسانی دارد و توصیه‌ی خرید یا سرمایه‌گذاری نیست.'),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('بستن')),
                  ],
                ),
              ),
            ),
          ]),
        ),
        Center(
          child: Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Text('نسخه ${PriceFormat.toFa(kAppVersion)}',
                style: AppText.style(AppText.small, color: p.subtext)),
          ),
        ),
      ]),
    );
  }
}
