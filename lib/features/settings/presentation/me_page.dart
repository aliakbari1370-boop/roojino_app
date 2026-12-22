import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/build_flags.dart';
import '../../../core/theme/app_text.dart';
import 'sources_page.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/price_format.dart';
import '../../account/presentation/account_providers.dart';
import '../../../core/widgets/rcard.dart';
import '../../../core/widgets/section_header.dart';
import '../../account/presentation/my_analyses_page.dart';
import '../../account/presentation/wallet_page.dart';
import '../../alerts/presentation/alerts_page.dart';
import '../../archive/presentation/archive_page.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../auth/presentation/login_page.dart';
import '../../bubble/presentation/bubble_page.dart';
import '../../calendar/presentation/calendar_page.dart';
import '../../compare/presentation/compare_page.dart';
import '../../converter/presentation/converter_page.dart';
import '../../news/presentation/analyses_page.dart';
import '../../news/presentation/news_page.dart';
import '../../portfolio/presentation/portfolio_list_page.dart';
import '../../premium/presentation/premium_page.dart';
import '../../search/presentation/search_page.dart';
import '../../shopboard/presentation/shopboard_page.dart';
import '../../status/status_page.dart';
import '../../tools/presentation/tools_page.dart';
import '../../watchlist/presentation/watchlist_page.dart';
import 'privacy_page.dart';
import 'settings_page.dart';
import 'settings_providers.dart';

/// تب «من»: حساب، کیف‌پول، تحلیل‌های من، پرمیوم، تنظیمات و بقیه‌ی خدمات.
class MePage extends ConsumerWidget {
  const MePage({super.key});

  void _push(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  Future<void> _pushAuth(BuildContext context, WidgetRef ref, Widget page) async {
    final nav = Navigator.of(context);
    if (ref.read(tokenProvider) == null) {
      await nav.push<bool>(MaterialPageRoute<bool>(builder: (_) => const LoginPage()));
      if (ref.read(tokenProvider) == null) return;
    }
    await nav.push(MaterialPageRoute<void>(builder: (_) => page));
  }

  Widget _tile(BuildContext context,
      {required IconData icon,
      required String title,
      required VoidCallback onTap,
      String? subtitle}) {
    final p = context.pal;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.gold.withOpacity(0.13),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 20, color: AppColors.gold),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: AppText.style(AppText.bodyL, color: p.text)),
              if (subtitle != null)
                Text(subtitle,
                    style: AppText.style(AppText.caption, color: p.subtext)),
            ]),
          ),
          Icon(Icons.chevron_left, color: p.subtext),
        ]),
      ),
    );
  }

  Widget _group(BuildContext context, List<Widget> tiles) {
    final p = context.pal;
    final children = <Widget>[];
    for (var i = 0; i < tiles.length; i++) {
      if (i > 0) children.add(Divider(height: 1, color: p.border));
      children.add(tiles[i]);
    }
    return RCard(
      margin: const EdgeInsets.symmetric(horizontal: 12),
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppTheme.radius),
        child: Column(children: children),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.pal;
    final logged = ref.watch(tokenProvider) != null;
    final isDark = ref.watch(themeModeProvider) != ThemeMode.light;
    final wallet = logged ? ref.watch(walletProvider).valueOrNull?.data : null;

    return Scaffold(
      appBar: AppBar(title: const Text('من')),
      body: ListView(
        padding: const EdgeInsets.only(top: 4, bottom: 24),
        children: [
          RCard(
            highlight: true,
            margin: const EdgeInsets.symmetric(horizontal: 12),
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              const CircleAvatar(
                radius: 26,
                backgroundColor: AppColors.gold,
                child: Icon(Icons.person, color: AppColors.scaffold, size: 30),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(logged ? 'حساب کاربری روژینو' : 'کاربر مهمان',
                      style: AppText.bold(AppText.title, color: p.text)),
                  const SizedBox(height: 2),
                  Text(
                      logged
                          ? 'دیده‌بان، هشدار و تحلیل‌هایتان همگام است.'
                          : 'برای دیده‌بان، هشدار و تحلیل وارد شوید.',
                      style: AppText.style(AppText.small, color: p.subtext)),
                ]),
              ),
              const SizedBox(width: 8),
              logged
                  ? OutlinedButton(
                      onPressed: () => doLogout(ref),
                      style: OutlinedButton.styleFrom(minimumSize: const Size(0, 38)),
                      child: const Text('خروج'),
                    )
                  : FilledButton(
                      onPressed: () => _push(context, const LoginPage()),
                      style: FilledButton.styleFrom(minimumSize: const Size(0, 38)),
                      child: const Text('ورود'),
                    ),
            ]),
          ),
          const SectionHeader(title: 'حساب من'),
          _group(context, [
            _tile(context,
                icon: Icons.savings_outlined,
                title: 'سرمایه من',
                subtitle: 'دارایی‌ها، سود و زیان و اهداف',
                onTap: () => _pushAuth(context, ref, const PortfolioListPage())),
            _tile(context,
                icon: Icons.account_balance_wallet_outlined,
                title: 'کیف پول',
                subtitle: wallet == null
                    ? null
                    : kMarketBuild
                        ? 'موجودی ${PriceFormat.format(wallet.balance)} تومان'
                        : 'موجودی ${PriceFormat.format(wallet.balance)} • قابل برداشت ${PriceFormat.format(wallet.withdrawable)} تومان',
                onTap: () => _pushAuth(context, ref, const WalletPage())),
            _tile(context,
                icon: Icons.edit_note_outlined,
                title: 'تحلیل‌های من',
                onTap: () => _pushAuth(context, ref, const MyAnalysesPage())),
            _tile(context,
                icon: Icons.workspace_premium_outlined,
                title: 'اشتراک ویژه',
                onTap: () => _push(context, const PremiumPage())),
            _tile(context,
                icon: Icons.star_border,
                title: 'دیده‌بان من',
                onTap: () => _push(context, const WatchlistPage())),
            _tile(context,
                icon: Icons.notifications_none,
                title: 'هشدارها',
                onTap: () => _push(context, const AlertsPage())),
          ]),
          const SectionHeader(title: 'خدمات'),
          _group(context, [
            _tile(context,
                icon: Icons.search,
                title: 'جستجو',
                onTap: () => _push(context, const SearchPage())),
            _tile(context,
                icon: Icons.compare_arrows,
                title: 'مقایسه',
                onTap: () => _push(context, const ComparePage())),
            _tile(context,
                icon: Icons.history,
                title: 'آرشیو قیمت',
                onTap: () => _push(context, const ArchivePage())),
            _tile(context,
                icon: Icons.swap_horiz,
                title: 'مبدل',
                onTap: () => _push(context, const ConverterPage())),
            _tile(context,
                icon: Icons.calculate_outlined,
                title: 'ابزارها',
                onTap: () => _push(context, const ToolsPage())),
            _tile(context,
                icon: Icons.storefront_outlined,
                title: 'تابلو مغازه',
                onTap: () => _push(context, const ShopboardPage())),
            _tile(context,
                icon: Icons.bubble_chart_outlined,
                title: 'حباب سکه',
                onTap: () => _push(context, const BubblePage())),
            _tile(context,
                icon: Icons.event_note_outlined,
                title: 'تقویم اقتصادی',
                onTap: () => _push(context, const CalendarPage())),
            _tile(context,
                icon: Icons.newspaper_outlined,
                title: 'اخبار',
                onTap: () => _push(context, const NewsPage())),
            _tile(context,
                icon: Icons.insights_outlined,
                title: 'تحلیل‌ها',
                onTap: () => _push(context, const AnalysesPage())),
          ]),
          const SectionHeader(title: 'تنظیمات'),
          RCard(
            margin: const EdgeInsets.symmetric(horizontal: 12),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary: Icon(isDark ? Icons.dark_mode : Icons.light_mode,
                  color: AppColors.gold),
              title: Text('تم تیره', style: AppText.style(AppText.bodyL, color: p.text)),
              value: isDark,
              onChanged: (v) => saveThemeMode(ref, v ? ThemeMode.dark : ThemeMode.light),
            ),
          ),
          const SizedBox(height: 10),
          _group(context, [
            _tile(context,
                icon: Icons.settings_outlined,
                title: 'تنظیمات',
                onTap: () => _push(context, const SettingsPage())),
            _tile(context,
                icon: Icons.privacy_tip_outlined,
                title: 'حریم خصوصی',
                onTap: () => _push(context, const PrivacyPage())),
            _tile(context,
                icon: Icons.source_outlined,
                title: 'منابع',
                subtitle: 'منبع قیمت‌ها و اخبار',
                onTap: () => _push(context, const SourcesPage())),
            _tile(context,
                icon: Icons.open_in_new,
                title: 'سیاست حریم خصوصی در سایت',
                subtitle: 'roojino.com/privacy',
                onTap: () async {
                  try {
                    await launchUrl(Uri.parse('https://roojino.com/privacy'),
                        mode: LaunchMode.externalApplication);
                  } catch (_) {}
                }),
            _tile(context,
                icon: Icons.system_update_alt,
                title: 'به‌روزرسانی از بازار',
                subtitle: 'نسخه $kAppVersion',
                onTap: () => openBazaar(context)),
            _tile(context,
                icon: Icons.dns_outlined,
                title: 'وضعیت سرور',
                onTap: () => _push(context, const StatusPage())),
          ]),
          const SizedBox(height: 16),
          Center(
            child: Text('روژینو • نسخه $kAppVersion',
                style: AppText.style(AppText.caption, color: p.subtext)),
          ),
        ],
      ),
    );
  }
}
