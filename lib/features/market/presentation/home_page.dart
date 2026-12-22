// ignore_for_file: unused_import
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/nav/shell_nav.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/price_format.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_retry.dart';
import '../../../core/widgets/news_cards.dart';
import '../../../core/widgets/offline_banner.dart';
import '../../../core/widgets/price_row.dart';
import '../../../core/widgets/rcard.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/skeleton.dart';
import '../../detail/presentation/detail_page.dart';
import '../../news/presentation/news_page.dart';
import '../../news/presentation/news_providers.dart';
import '../../alerts/presentation/alerts_page.dart';
import '../../bubble/presentation/bubble_page.dart';
import '../../calendar/presentation/calendar_page.dart';
import '../../compare/presentation/compare_page.dart';
import '../../converter/presentation/converter_page.dart';
import '../../news/presentation/analyses_page.dart';
import '../../search/presentation/search_page.dart';
import '../../shopboard/presentation/shopboard_page.dart';
import '../../tools/presentation/tools_page.dart';
import '../../watchlist/presentation/watchlist_page.dart';
import '../../watchlist/presentation/watchlist_providers.dart';
import '../data/market_model.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../portfolio/presentation/portfolio_list_page.dart';
import '../../portfolio/presentation/portfolio_providers.dart';
import '../../social/presentation/auth_gate.dart';
import 'home_providers.dart';
import 'market_providers.dart';

class _Group {
  const _Group(this.key, this.title, this.icon);
  final String key;
  final String title;
  final IconData icon;
}

const List<_Group> _groups = [
  _Group('gold', 'طلا و سکه', Icons.diamond_outlined),
  _Group('currency', 'ارز', Icons.attach_money),
  _Group('crypto', 'کریپتو', Icons.currency_bitcoin),
  _Group('union', 'اتحادیه', Icons.storefront_outlined),
  _Group('stock', 'بورس', Icons.show_chart),
  _Group('global', 'جهانی', Icons.public),
  _Group('fund', 'صندوق', Icons.account_balance_outlined),
];

void _openDetail(BuildContext context, Market m, String tag) {
  Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => DetailPage(slug: m.slug, title: m.faName, heroTag: tag)));
}

void _push(BuildContext context, Widget page) {
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
}

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(newsListProvider);
    unawaited0(ref.read(watchlistProvider.notifier).load());
    await ref.read(homeProvider.notifier).load(silent: true);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(homeProvider);
    final p = context.pal;
    return Scaffold(
      body: state.when(
        loading: () => const _HomeSkeleton(),
        error: (e, _) => SafeArea(
          child: ErrorRetry(
            message: ApiException.from(e).message,
            onRetry: () => ref.read(homeProvider.notifier).load(),
          ),
        ),
        data: (d) => RefreshIndicator(
          color: AppColors.brand,
          backgroundColor: p.card,
          onRefresh: () => _refresh(ref),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 28),
            children: [
              _Header(data: d),
              if (d.cached) OfflineBanner(hms: d.hms),
              _Mood(data: d),
              const _QuickActions(),
              _Movers(data: d),
              const _CapitalCard(),
              _WatchSection(data: d),
              const SectionHeader(title: 'گروه‌های بازار'),
              const _GroupsRow(),
              const SectionHeader(title: 'برترین‌ها (بیشترین رشد امروز)'),
              for (final m in d.top(5))
                PriceRow(
                  name: m.faName,
                  price: m.price,
                  decimals: m.decimals,
                  percent: m.percent,
                  unit: m.unit,
            toman: m.toman,
            source: m.source,
                  heroTag: 'home-top-${m.slug}',
                  onTap: () => _openDetail(context, m, 'home-top-${m.slug}'),
                ),
              if (d.list.isEmpty)
                const SizedBox(
                    height: 160, child: EmptyState('هنوز قیمتی دریافت نشده است.')),
              SectionHeader(
                title: 'آخرین اخبار',
                onAction: () => _push(context, const NewsPage()),
              ),
              const _NewsSection(),
            ],
          ),
        ),
      ),
    );
  }
}

/// برای نادیده گرفتن Future بدون وابستگی به dart:async در این فایل.
void unawaited0(Future<void> f) {
  f.catchError((Object _) {});
}

// ───────────────────────── هدر برند + هیرو ─────────────────────────

class _Header extends ConsumerWidget {
  const _Header({required this.data});
  final HomeData data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final top = MediaQuery.of(context).padding.top;
    final items = <_HeroSpec>[
      _HeroSpec('شاخص کل', 'نبض بورس', Icons.show_chart_rounded, data.totalIndex),
      _HeroSpec('طلا ۱۸ عیار جهانی', 'هر گرم، نرخ جهانی',
          Icons.workspace_premium_rounded, data.bySlug('geram18')),
      _HeroSpec('دلار', 'بازار آزاد', Icons.attach_money_rounded,
          data.bySlug('usdollar')),
      _HeroSpec('طلا ۱۸ اتحادیه', 'هر گرم، نرخ صنف', Icons.diamond_rounded,
          data.bySlug('union-geram18')),
      _HeroSpec('بیت‌کوین', 'پادشاه کریپتو', Icons.currency_bitcoin_rounded,
          data.bySlug('bitcoin')),
      _HeroSpec('تتر', 'ستون بازار دیجیتال', Icons.paid_rounded,
          data.bySlug('tether')),
    ];
    return Container(
      padding: EdgeInsets.fromLTRB(14, top + 10, 14, 18),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [AppColors.brandDeep, AppColors.brandMid, Color(0xFF0FA968)],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 44,
            height: 44,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.16),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Image.asset('assets/icon/logo_mark.png',
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) =>
                    const Icon(Icons.trending_up, color: Colors.white)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('روژینو',
                  style: AppText.bold(AppText.h2, color: Colors.white)),
              Text('بازار زنده، تصمیم هوشمند',
                  style: AppText.style(AppText.small, color: Colors.white70)),
            ]),
          ),
          IconButton(
            tooltip: 'بروزرسانی',
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: () => ref.read(homeProvider.notifier).load(),
          ),
        ]),
        const SizedBox(height: 14),
        InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _push(context, const SearchPage()),
          child: Container(
            height: 46,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.16),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withOpacity(0.25)),
            ),
            child: Row(children: [
              const Icon(Icons.search, color: Colors.white70, size: 22),
              const SizedBox(width: 8),
              Text('جستجوی طلا، ارز، سهام، کریپتو...',
                  style: AppText.style(AppText.small, color: Colors.white70)),
            ]),
          ),
        ),
        const SizedBox(height: 14),
        for (var r = 0; r < 2; r++) ...[
          if (r > 0) const SizedBox(height: 8),
          IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (var i = 0; i < 3; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(child: _HeroCard(spec: items[r * 3 + i])),
              ],
            ]),
          ),
        ],
        const SizedBox(height: 10),
        Row(children: [
          const Icon(Icons.circle, size: 8, color: Color(0xFF6FEDB0)),
          const SizedBox(width: 6),
          Text(
              data.cached
                  ? 'نمایش آخرین داده ذخیره‌شده'
                  : 'زنده • ${PriceFormat.toFa(data.hms)}',
              style: AppText.style(AppText.caption, color: Colors.white70)),
        ]),
      ]),
    );
  }
}

class _HeroSpec {
  const _HeroSpec(this.label, this.tag, this.icon, this.m);
  final String label;
  final String tag;
  final IconData icon;
  final Market? m;
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.spec});
  final _HeroSpec spec;

  @override
  Widget build(BuildContext context) {
    final mk = spec.m;
    final sub = (mk != null && mk.toman != null)
        ? '≈ ${PriceFormat.format(mk.toman)} تومان'
        : (mk != null && mk.unit.isNotEmpty ? mk.unit : spec.tag);
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: mk == null
            ? null
            : () => _openDetail(context, mk, 'home-hero-${mk.slug}'),
        child: Container(
          padding: const EdgeInsets.fromLTRB(9, 10, 9, 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [
                Colors.white.withOpacity(0.24),
                Colors.white.withOpacity(0.07),
              ],
            ),
            border: Border.all(color: AppColors.gold.withOpacity(0.55)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.14),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: [AppColors.gold, Color(0xFFB8860B)],
                  ),
                ),
                child: Icon(spec.icon, size: 14, color: Colors.white),
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(spec.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.bold(AppText.caption, color: Colors.white)),
              ),
            ]),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  transitionBuilder: (c, a) =>
                      FadeTransition(opacity: a, child: c),
                  child: Text(
                    mk == null
                        ? '—'
                        : PriceFormat.format(mk.price, decimals: mk.decimals),
                    key: ValueKey<String>(
                        mk == null ? 'x' : '${mk.slug}${mk.price}'),
                    style: AppText.bold(AppText.title, color: Colors.white),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 3),
            Text(sub,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.style(AppText.caption, color: Colors.white70)),
            const Spacer(),
            const SizedBox(height: 6),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
              ),
              child: PercentBadge(mk?.percent, size: AppText.caption),
            ),
          ]),
        ),
      ),
    );
  }
}

// ───────────────────────── حال بازار ─────────────────────────

class _Mood extends StatelessWidget {
  const _Mood({required this.data});
  final HomeData data;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    var up = 0, down = 0, flat = 0;
    for (final m in data.list) {
      if (m.percent > 0.004) {
        up++;
      } else if (m.percent < -0.004) {
        down++;
      } else {
        flat++;
      }
    }
    final total = up + down + flat;
    if (total == 0) return const SizedBox.shrink();
    final mood = up > down
        ? 'بازار امروز سبز است'
        : (down > up ? 'بازار امروز قرمز است' : 'بازار امروز خنثی است');
    return RCard(
      margin: const EdgeInsets.fromLTRB(12, 14, 12, 0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(up >= down ? Icons.trending_up : Icons.trending_down,
              color: up >= down ? AppColors.up : AppColors.down),
          const SizedBox(width: 8),
          Text(mood, style: AppText.bold(AppText.body, color: p.text)),
          const Spacer(),
          Text('${PriceFormat.toFa('$total')} نماد',
              style: AppText.style(AppText.small, color: p.subtext)),
        ]),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: SizedBox(
            height: 10,
            child: Row(children: [
              if (up > 0)
                Expanded(flex: up, child: const ColoredBox(color: AppColors.up)),
              if (flat > 0)
                Expanded(
                    flex: flat, child: ColoredBox(color: p.cardAlt)),
              if (down > 0)
                Expanded(
                    flex: down, child: const ColoredBox(color: AppColors.down)),
            ]),
          ),
        ),
        const SizedBox(height: 8),
        Row(children: [
          Text('▲ ${PriceFormat.toFa('$up')} صعودی',
              style: AppText.bold(AppText.small, color: AppColors.up)),
          const Spacer(),
          Text('${PriceFormat.toFa('$flat')} ثابت',
              style: AppText.style(AppText.small, color: p.subtext)),
          const Spacer(),
          Text('▼ ${PriceFormat.toFa('$down')} نزولی',
              style: AppText.bold(AppText.small, color: AppColors.down)),
        ]),
      ]),
    );
  }
}

// ───────────────────────── دسترسی سریع ─────────────────────────

class _Quick {
  const _Quick(this.title, this.icon, this.color);
  final String title;
  final IconData icon;
  final Color color;
}

const List<_Quick> _quick = [
  _Quick('ابزارها', Icons.calculate_outlined, Color(0xFF12B873)),
  _Quick('حباب', Icons.bubble_chart_outlined, Color(0xFFF59E0B)),
  _Quick('تقویم', Icons.event_outlined, Color(0xFF3B82F6)),
  _Quick('تحلیل‌ها', Icons.insights_outlined, Color(0xFF8B5CF6)),
  _Quick('مقایسه', Icons.compare_arrows, Color(0xFF06B6D4)),
  _Quick('مبدل', Icons.swap_horiz, Color(0xFFEC4899)),
  _Quick('هشدار', Icons.notifications_active_outlined, Color(0xFFEF4444)),
  _Quick('تابلو', Icons.tv_outlined, Color(0xFF14B8A6)),
];

Widget _quickPage(int i) {
  switch (i) {
    case 0:
      return const ToolsPage();
    case 1:
      return const BubblePage();
    case 2:
      return const CalendarPage();
    case 3:
      return const AnalysesPage();
    case 4:
      return const ComparePage();
    case 5:
      return const ConverterPage();
    case 6:
      return const AlertsPage();
    default:
      return const ShopboardPage();
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 0),
      child: GridView.count(
        crossAxisCount: 4,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10,
        crossAxisSpacing: 8,
        childAspectRatio: 0.92,
        children: [
          for (var i = 0; i < _quick.length; i++)
            InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => _push(context, _quickPage(i)),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      gradient: LinearGradient(
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                        colors: [
                          _quick[i].color.withOpacity(0.28),
                          _quick[i].color.withOpacity(0.10),
                        ],
                      ),
                      border:
                          Border.all(color: _quick[i].color.withOpacity(0.35)),
                    ),
                    child: Icon(_quick[i].icon, color: _quick[i].color, size: 26),
                  ),
                  const SizedBox(height: 6),
                  Text(_quick[i].title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.bold(AppText.small, color: p.text)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// ───────────────────────── پرچالش‌ترین‌ها ─────────────────────────

class _Movers extends StatefulWidget {
  const _Movers({required this.data});
  final HomeData data;

  @override
  State<_Movers> createState() => _MoversState();
}

class _MoversState extends State<_Movers> {
  bool _gain = true;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final all = [...widget.data.list];
    all.sort((a, b) => _gain
        ? b.percent.compareTo(a.percent)
        : a.percent.compareTo(b.percent));
    final items = all.take(10).toList();
    if (items.isEmpty) return const SizedBox.shrink();
    Widget tab(String t, bool gain) {
      final on = _gain == gain;
      final c = gain ? AppColors.up : AppColors.down;
      return GestureDetector(
        onTap: () => setState(() => _gain = gain),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: on ? c.withOpacity(0.16) : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: on ? c : p.border),
          ),
          child: Text(t,
              style: AppText.bold(AppText.small, color: on ? c : p.subtext)),
        ),
      );
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SectionHeader(title: 'نبض بازار'),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Row(children: [
          tab('▲ بیشترین رشد', true),
          const SizedBox(width: 8),
          tab('▼ بیشترین ریزش', false),
        ]),
      ),
      const SizedBox(height: 10),
      SizedBox(
        height: 104,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          itemCount: items.length,
          itemBuilder: (_, i) {
            final m = items[i];
            return Padding(
              padding: const EdgeInsets.only(left: 8),
              child: SizedBox(
                width: 140,
                child: RCard(
                  padding: const EdgeInsets.all(12),
                  onTap: () => _openDetail(context, m, 'home-mv-${m.slug}'),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(m.faName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.bold(AppText.small, color: p.text)),
                      Text(PriceFormat.format(m.price, decimals: m.decimals),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.style(AppText.small, color: p.subtext)),
                      PercentBadge(m.percent, size: AppText.caption),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    ]);
  }
}


// ───────────────────────── سرمایه من ─────────────────────────

class _CapitalCard extends ConsumerWidget {
  const _CapitalCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.pal;
    final token = ref.watch(tokenProvider);
    Future<void> open() async {
      if (!await ensureLoggedIn(context, ref)) return;
      if (!context.mounted) return;
      _push(context, const PortfolioListPage());
    }

    Widget body;
    if (token == null) {
      body = Row(children: [
        _icon(),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('سرمایه من',
                style: AppText.bold(AppText.body, color: Colors.white)),
            const SizedBox(height: 2),
            Text('دارایی‌هایت را ثبت کن و سود و زیانت را لحظه‌ای ببین',
                style: AppText.style(AppText.small, color: Colors.white70)),
          ]),
        ),
        const Icon(Icons.chevron_left, color: Colors.white),
      ]);
    } else {
      final r = ref.watch(pfListProvider);
      body = r.when(
        loading: () => Row(children: [
          _icon(),
          const SizedBox(width: 12),
          Text('سرمایه من',
              style: AppText.bold(AppText.body, color: Colors.white)),
        ]),
        error: (e, _) => Row(children: [
          _icon(),
          const SizedBox(width: 12),
          Expanded(
            child: Text('سرمایه من؛ برای مشاهده بزنید',
                style: AppText.bold(AppText.body, color: Colors.white)),
          ),
          const Icon(Icons.chevron_left, color: Colors.white),
        ]),
        data: (res) {
          if (res.items.isEmpty) {
            return Row(children: [
              _icon(),
              const SizedBox(width: 12),
              Expanded(
                child: Text('هنوز سرمایه‌ای ثبت نکرده‌ای؛ اولین دارایی را اضافه کن',
                    style: AppText.bold(AppText.body, color: Colors.white)),
              ),
              const Icon(Icons.chevron_left, color: Colors.white),
            ]);
          }
          final inv = res.totalInvested;
          final pct = inv > 0 ? res.totalUnrealized / inv * 100 : 0.0;
          final up = res.totalUnrealized >= 0;
          return Row(children: [
            _icon(),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('ارزش سرمایه من',
                    style: AppText.style(AppText.small, color: Colors.white70)),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text('${PriceFormat.format(res.totalValue)} تومان',
                      style: AppText.bold(AppText.title, color: Colors.white)),
                ),
              ]),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                  '${up ? '▲' : '▼'} ${PriceFormat.toFa(pct.abs().toStringAsFixed(1))}٪',
                  textDirection: TextDirection.ltr,
                  style: AppText.bold(AppText.small,
                      color: up ? AppColors.up : AppColors.down)),
            ),
          ]);
        },
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 0),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTheme.radius),
          onTap: open,
          child: Ink(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppTheme.radius),
              gradient: const LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [AppColors.brandDeep, AppColors.brandMid, AppColors.brand],
              ),
              border: Border.all(color: p.border),
            ),
            child: body,
          ),
        ),
      ),
    );
  }

  Widget _icon() => Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.18),
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Icon(Icons.account_balance_wallet_outlined,
            color: Colors.white, size: 24),
      );
}

// ───────────────────────── دیده‌بان ─────────────────────────

class _WatchSection extends ConsumerWidget {
  const _WatchSection({required this.data});
  final HomeData data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final w = ref.watch(watchlistProvider);
    // قیمت زنده از لیست خانه، اگر نبود از خود دیده‌بان.
    final items = <Market>[
      for (final m in w.items) data.bySlug(m.slug) ?? m,
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SectionHeader(
        title: 'دیده‌بان من',
        actionLabel: items.isEmpty ? 'دیدن نمادها' : 'مشاهده همه',
        onAction: items.isEmpty
            ? () => ref.read(shellIndexProvider.notifier).state = 1
            : () => _push(context, const WatchlistPage()),
      ),
      if (w.loading && items.isEmpty)
        const SkeletonPulse(child: Column(children: [SkeletonRow(), SkeletonRow()]))
      else if (items.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: RCard(
            onTap: () => ref.read(shellIndexProvider.notifier).state = 1,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.star_border, size: 34, color: AppColors.gold),
              const SizedBox(height: 8),
              Text(
                'دیده‌بان شما خالی است. از بازارها نمادهای دلخواه را ستاره‌دار کنید.',
                textAlign: TextAlign.center,
                style: AppText.style(AppText.body,
                    color: context.pal.subtext, height: 1.8),
              ),
              const SizedBox(height: 10),
              FilledButton(
                onPressed: () =>
                    ref.read(shellIndexProvider.notifier).state = 1,
                child: const Text('دیدن نمادها'),
              ),
            ]),
          ),
        )
      else
        for (final m in items.take(5))
          PriceRow(
            name: m.faName,
            price: m.price,
            decimals: m.decimals,
            percent: m.percent,
            unit: m.unit,
            toman: m.toman,
            source: m.source,
            heroTag: 'home-wl-${m.slug}',
            onTap: () => _openDetail(context, m, 'home-wl-${m.slug}'),
          ),
    ]);
  }
}

// ───────────────────────── گروه‌ها ─────────────────────────

const List<Color> _groupColors = [
  Color(0xFFE0A526),
  Color(0xFF3B82F6),
  Color(0xFFF97316),
  Color(0xFF8B5CF6),
  Color(0xFF12B873),
  Color(0xFF06B6D4),
  Color(0xFFEC4899),
];

class _GroupsRow extends ConsumerWidget {
  const _GroupsRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SizedBox(
      height: 104,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: _groups.length,
        itemBuilder: (_, i) {
          final g = _groups[i];
          final c = _groupColors[i % _groupColors.length];
          return Padding(
            padding: const EdgeInsets.only(left: 10),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () {
                ref.read(groupProvider.notifier).state = g.key;
                ref.read(shellIndexProvider.notifier).state = 1;
              },
              child: Container(
                width: 96,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: [c, c.withOpacity(0.62)],
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.25),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(g.icon, color: Colors.white, size: 21),
                    ),
                    Text(g.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.bold(AppText.small, color: Colors.white)),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ───────────────────────── اخبار ─────────────────────────

class _NewsSection extends ConsumerWidget {
  const _NewsSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final news = ref.watch(newsListProvider);
    final p = context.pal;
    return news.when(
      loading: () => const SkeletonPulse(
          child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 12),
        child: Skeleton(height: 190, radius: 20),
      )),
      error: (e, _) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(children: [
          Expanded(
              child: Text('اخبار بارگذاری نشد.',
                  style: AppText.style(AppText.body, color: p.subtext))),
          TextButton(
              onPressed: () => ref.invalidate(newsListProvider),
              child: const Text('تلاش مجدد')),
        ]),
      ),
      data: (res) {
        if (res.items.isEmpty) {
          return const SizedBox(
              height: 140, child: EmptyState('هنوز خبری منتشر نشده است.'));
        }
        final feat = res.items.take(4).toList();
        final rest = res.items.skip(4).take(1).toList();
        return Column(children: [
          SizedBox(
            height: 190,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: feat.length,
              itemBuilder: (_, i) => NewsFeatureCard(
                item: feat[i],
                width: 290,
                margin: const EdgeInsets.only(left: 10),
              ),
            ),
          ),
          const SizedBox(height: 8),
          for (final n in rest) NewsListCard(item: n),
          TextButton(
            onPressed: () => _push(context, const NewsPage()),
            child: const Text('اخبار بیشتر'),
          ),
        ]);
      },
    );
  }
}

// ───────────────────────── اسکلتون ─────────────────────────

class _HomeSkeleton extends StatelessWidget {
  const _HomeSkeleton();

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return SkeletonPulse(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: Column(children: [
          SizedBox(height: top + 10),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 12),
            child: Skeleton(height: 190, radius: 26),
          ),
          const SizedBox(height: 16),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 12),
            child: Skeleton(height: 90, radius: 16),
          ),
          const SizedBox(height: 16),
          const SkeletonRow(),
          const SkeletonRow(),
          const SkeletonRow(),
        ]),
      ),
    );
  }
}
