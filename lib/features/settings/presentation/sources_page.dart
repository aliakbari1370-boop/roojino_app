import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_text.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/rcard.dart';

class _Src {
  const _Src(this.name, this.url, [this.note = '']);
  final String name;
  final String url;
  final String note;
}

class _Group {
  const _Group(this.title, this.desc, this.items);
  final String title;
  final String desc;
  final List<_Src> items;
}

const List<_Group> _groups = [
  _Group('طلا، سکه و ارز (منبع خبری)', 'نرخ دلار، ارزها، طلا، سکه، نقره و انس از صفحهٔ قیمت‌های خبرگزاری تسنیم دریافت می‌شود. سایر منابع فقط در صورت در دسترس نبودن آن جایگزین می‌شوند.', [
    _Src('خبرگزاری تسنیم — قیمت طلا، سکه و ارز', 'https://www.tasnimnews.ir/fa/currency', 'tasnimnews.ir'),
  ]),
  _Group('طلا و سکهٔ داخلی', 'قیمت طلای ۱۸ عیار، سکه و مظنهٔ تهران از سایت اتحادیهٔ طلا و جواهر دریافت می‌شود.', [
    _Src('اتحادیهٔ طلا، جواهر، نقره و سکهٔ تهران', 'https://www.estjt.ir/price/', 'estjt.ir'),
  ]),
  _Group('ارز و نرخ بازار آزاد', 'نرخ دلار و سایر ارزها در بازار آزاد از سرویس‌های تجمیع نرخ گرفته می‌شود و ممکن است با نرخ رسمی تفاوت داشته باشد.', [
    _Src('نوسان (Navasan)', 'https://www.navasan.tech/'),
    _Src('نرخی (Nerkhy)', 'https://nerkhy.ir/'),
    _Src('ارزهام (Arzhaam)', 'https://arzhaam.ir/'),
    _Src('نرخ‌را (Nerkhara)', 'https://nerkhara.com/'),
    _Src('قیمت بازار', 'https://gheymatbazar.com/'),
    _Src('سایت طلا و ارز (TGJU)', 'https://www.tgju.org/'),
  ]),
  _Group('طلا و ارز جهانی', 'قیمت جهانی اونس طلا، نقره و نرخ تبدیل ارزها به دلار آمریکا.', [
    _Src('Gold-API', 'https://gold-api.com/'),
    _Src('Yahoo Finance', 'https://finance.yahoo.com/'),
    _Src('ExchangeRate-API (Open Access)', 'https://www.exchangerate-api.com/'),
  ]),
  _Group('ارز دیجیتال', 'قیمت رمزارزها از صرافی‌ها و سرویس‌های عمومی قیمت.', [
    _Src('نوبیتکس', 'https://nobitex.ir/'),
    _Src('والکس', 'https://wallex.ir/'),
    _Src('Binance', 'https://www.binance.com/'),
    _Src('CoinGecko', 'https://www.coingecko.com/'),
    _Src('CoinPaprika', 'https://coinpaprika.com/'),
    _Src('Coinbase', 'https://www.coinbase.com/'),
    _Src('Kraken', 'https://www.kraken.com/'),
    _Src('KuCoin', 'https://www.kucoin.com/'),
    _Src('Bybit', 'https://www.bybit.com/'),
    _Src('OKX', 'https://www.okx.com/'),
    _Src('Gate.io', 'https://www.gate.io/'),
  ]),
  _Group('بورس', 'قیمت نمادهای بورسی از سامانهٔ مدیریت فناوری بورس تهران.', [
    _Src('TSETMC', 'https://www.tsetmc.com/'),
  ]),
  _Group('اخبار و تحلیل', 'تیترها و تحلیل‌های بازار از این خبرگزاری‌ها و سایت‌ها گردآوری می‌شود؛ مالکیت محتوا با منبع آن است.', [
    _Src('ارز دیجیتال (ArzDigital)', 'https://arzdigital.com/'),
    _Src('رمزارز نیوز', 'https://ramzarz.news/'),
    _Src('UTO Times', 'https://utotimes.com/category/technical-analysis/'),
    _Src('اخبار TGJU', 'https://www.tgju.org/news'),
  ]),
  _Group('تقویم اقتصادی و تعطیلات', 'رویدادهای اقتصادی جهان و تعطیلات رسمی.', [
    _Src('Forex Factory', 'https://www.forexfactory.com/calendar'),
    _Src('تقویم فارسی', 'https://www.persian-calendar.com/'),
  ]),
];

/// صفحهٔ منابع: نام منبع و لینک به صفحهٔ آن.
class SourcesPage extends StatelessWidget {
  const SourcesPage({super.key});

  Future<void> _open(String url) async {
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Scaffold(
      appBar: AppBar(title: const Text('منابع')),
      body: ListView(padding: const EdgeInsets.all(14), children: [
        RCard(
          padding: const EdgeInsets.all(14),
          child: Text(
            'قیمت‌ها و محتوای روژینو از منابع زیر گردآوری می‌شود. روژینو سازندهٔ این داده‌ها نیست و خود منبع اصلی نرخ‌ها نیست. ممکن است قیمت‌ها با تأخیر یا اختلاف نمایش داده شوند. اطلاعات این برنامه توصیهٔ خرید، فروش یا سرمایه‌گذاری نیست. برای معامله، نرخ را از مرجع رسمی یا بازار پیگیری کنید. با لمس هر منبع، صفحهٔ آن باز می‌شود.',
            style: AppText.style(AppText.small, color: p.subtext, height: 1.8),
          ),
        ),
        for (final g in _groups) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(2, 18, 2, 6),
            child: Text(g.title, style: AppText.bold(AppText.title, color: AppColors.gold)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(2, 0, 2, 8),
            child: Text(g.desc, style: AppText.style(AppText.small, color: p.subtext, height: 1.8)),
          ),
          for (final s in g.items)
            RCard(
              margin: const EdgeInsets.only(bottom: 8),
              padding: EdgeInsets.zero,
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => _open(s.url),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(children: [
                    Expanded(
                      child: Text(s.name, style: AppText.style(AppText.body, color: p.text)),
                    ),
                    Icon(Icons.open_in_new, size: 18, color: p.subtext),
                  ]),
                ),
              ),
            ),
        ],
        const SizedBox(height: 16),
      ]),
    );
  }
}
