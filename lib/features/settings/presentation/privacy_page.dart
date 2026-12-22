import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_text.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/rcard.dart';

const String kPrivacyUrl = 'https://roojino.com/privacy';

Future<void> openPrivacyUrl(BuildContext context) async {
  var ok = false;
  try {
    ok = await launchUrl(Uri.parse(kPrivacyUrl),
        mode: LaunchMode.externalApplication);
  } catch (_) {}
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('باز کردن مرورگر ممکن نشد.')));
  }
}

class PrivacyPage extends StatelessWidget {
  const PrivacyPage({super.key});

  static const _sections = <List<String>>[
    [
      'اطلاعاتی که جمع‌آوری می‌کنیم',
      'برای ورود فقط شماره موبایل شما و کد تأییدی که پیامک می‌شود استفاده می‌شود. فهرست دیده‌بان و هشدارهای شما برای همگام‌سازی روی سرور ذخیره می‌شود.'
    ],
    [
      'دسترسی‌های برنامه',
      'روژینو فقط به اینترنت دسترسی دارد. به پیامک، مخاطبین، موقعیت مکانی و حافظه‌ی دستگاه دسترسی نمی‌گیرد.'
    ],
    [
      'داده‌های روی دستگاه',
      'تنظیمات ظاهری، فهرست دیده‌بان محلی و آخرین قیمت‌ها برای نمایش آفلاین روی گوشی شما ذخیره می‌شود و با خروج از حساب پاک می‌شود.'
    ],
    [
      'سبد دارایی',
      'داده سبد فقط در حساب شخصی شماست و عمومی نمی‌شود.'
    ],
    [
      'اشتراک با دیگران',
      'اطلاعات شما فروخته یا برای تبلیغات به شخص ثالث داده نمی‌شود.'
    ],
    [
      'سلب مسئولیت',
      'اطلاعات این برنامه صرفاً جنبه‌ی آگاهی‌رسانی دارد و توصیه‌ی خرید یا سرمایه‌گذاری نیست.'
    ],
  ];

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Scaffold(
      appBar: AppBar(title: const Text('حریم خصوصی')),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        for (final s in _sections)
          RCard(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s[0], style: AppText.bold(AppText.bodyL, color: AppColors.gold)),
              const SizedBox(height: 6),
              Text(s[1],
                  style: AppText.style(AppText.body, color: p.text, height: 1.9)),
            ]),
          ),
        const SizedBox(height: 6),
        FilledButton.icon(
          onPressed: () => openPrivacyUrl(context),
          icon: const Icon(Icons.open_in_new),
          label: const Text('مشاهده‌ی متن کامل در وب‌سایت'),
        ),
        const SizedBox(height: 6),
        Text(kPrivacyUrl,
            textAlign: TextAlign.center,
            textDirection: TextDirection.ltr,
            style: AppText.style(AppText.caption, color: p.subtext)),
      ]),
    );
  }
}
