import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/fa_date.dart';
import '../../../core/utils/price_format.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_retry.dart';
import '../../../core/widgets/offline_banner.dart';
import '../../../core/widgets/price_row.dart';
import '../../../core/widgets/rcard.dart';
import '../../../core/widgets/skeleton.dart';
import '../../alerts/presentation/alerts_page.dart';
import '../../archive/presentation/archive_page.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../compare/presentation/compare_page.dart';
import '../../compare/presentation/compare_providers.dart';
import '../../market/data/market_model.dart';
import '../../news/data/news_repository.dart';
import '../../news/presentation/analyses_page.dart';
import '../../news/presentation/news_page.dart';
import '../../news/presentation/news_detail_page.dart';
import '../../news/presentation/news_providers.dart';
import '../../watchlist/data/watchlist_repository.dart';
import '../../watchlist/presentation/watchlist_providers.dart';
import '../data/detail_repository.dart';
import 'detail_providers.dart';
import 'detail_tabs_providers.dart';
import 'widgets/chart_widget.dart';
import 'widgets/line_chart_widget.dart';

const Map<String, String> _rangeLabels = {
  '1d': 'روز',
  '1w': 'هفته',
  '1m': 'ماه',
  '3m': '۳ ماه',
  '6m': '۶ ماه',
  '1y': 'سال',
  '2y': '۲ سال',
  '5y': '۵ سال',
  'all': 'همه',
};

const List<String> _tabTitles = ['نمودار', 'آرشیو', 'تحلیل مرتبط', 'خبر مرتبط'];

class DetailPage extends ConsumerStatefulWidget {
  const DetailPage({super.key, required this.slug, this.title = '', this.heroTag});
  final String slug;
  final String title;

  /// تگ Hero نام نماد؛ اگر null باشد انیمیشن Hero ندارد.
  final Object? heroTag;

  @override
  ConsumerState<DetailPage> createState() => _DetailPageState();
}

class _DetailPageState extends ConsumerState<DetailPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;
  bool _watched = false;
  bool _lineMode = true;
  bool _ma = true;
  int _anVisible = 6;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: _tabTitles.length, vsync: this)
      ..addListener(() {
        if (!_tab.indexIsChanging && mounted) setState(() {});
      });
    _loadWatch();
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  Future<Box<dynamic>> _box() => Hive.openBox<dynamic>('watch_local');

  Future<void> _loadWatch() async {
    try {
      final b = await _box();
      if (mounted) setState(() => _watched = b.containsKey(widget.slug));
    } catch (_) {}
  }

  Future<void> _toggleWatch() async {
    try {
      final repo = ref.read(watchlistRepositoryProvider);
      final added = await repo.toggleLocal(widget.slug);
      if (mounted) setState(() => _watched = added);
      if (ref.read(tokenProvider) != null) {
        try {
          if (added) {
            await repo.addServer(widget.slug);
          } else {
            await repo.removeServer(widget.slug);
          }
        } catch (_) {
          _snack('ذخیره محلی انجام شد؛ سینک سرور ناموفق بود.');
        }
      }
      ref.invalidate(watchlistProvider);
    } catch (_) {
      _snack('ذخیره انجام نشد.');
    }
  }

  void _snack(String t) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(t)));
  }

  Future<void> _refresh() async {
    final range = ref.read(chartRangeProvider);
    ref.invalidate(detailProvider(widget.slug));
    ref.invalidate(chartProvider(ChartArgs(widget.slug, range)));
    ref.invalidate(detailArchiveProvider(widget.slug));
    ref.invalidate(analysesProvider);
    ref.invalidate(newsListProvider);
    try {
      await ref.read(detailProvider(widget.slug).future);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final detail = ref.watch(detailProvider(widget.slug));
    final m = detail.valueOrNull?.market;
    final p = context.pal;
    final name = m?.faName ?? widget.title;

    return Scaffold(
      appBar: AppBar(title: Text(name.isEmpty ? 'جزئیات' : name)),
      body: RefreshIndicator(
        color: AppColors.gold,
        backgroundColor: p.card,
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
          children: [
            detail.when(
              loading: () => const SkeletonPulse(
                  child: Skeleton(height: 150, radius: AppTheme.radius)),
              error: (e, _) => SizedBox(
                height: 200,
                child: ErrorRetry(
                  message: ApiException.from(e).message,
                  onRetry: () => ref.invalidate(detailProvider(widget.slug)),
                ),
              ),
              data: (r) => _Header(
                  result: r, fallbackName: widget.title, heroTag: widget.heroTag),
            ),
            const SizedBox(height: 12),
            _actions(m),
            const SizedBox(height: 8),
            TabBar(
              controller: _tab,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              indicatorColor: AppColors.gold,
              labelColor: AppColors.gold,
              unselectedLabelColor: p.subtext,
              dividerColor: p.border,
              labelStyle: AppText.bold(AppText.body),
              unselectedLabelStyle: AppText.style(AppText.body),
              tabs: [for (final t in _tabTitles) Tab(text: t)],
            ),
            const SizedBox(height: 12),
            _tabBody(m),
            const SizedBox(height: 16),
            Text(
              'اطلاعات این برنامه صرفاً جنبه‌ی آگاهی‌رسانی دارد و توصیه‌ی خرید یا سرمایه‌گذاری نیست.',
              textAlign: TextAlign.center,
              style: AppText.style(AppText.caption, color: p.subtext),
            ),
          ],
        ),
      ),
    );
  }

  Widget _actions(Market? m) {
    return Column(children: [
      Row(children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _toggleWatch,
            icon: Icon(_watched ? Icons.star : Icons.star_border,
                color: AppColors.gold),
            label: Text(_watched ? 'در دیده‌بان' : 'دیده‌بان',
                style: const TextStyle(fontSize: AppText.small)),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () =>
                showCreateAlertSheet(context, ref, slug: widget.slug),
            icon: const Icon(Icons.notifications_none),
            label: const Text('هشدار',
                style: TextStyle(fontSize: AppText.small)),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: m == null
                ? null
                : () => Share.share(
                    'قیمت ${m.faName}: ${PriceFormat.format(m.price, decimals: m.decimals)} ${m.unit}'
                    '${m.toman != null ? ' (≈ ${PriceFormat.format(m.toman)} تومان)' : ''}'),
            icon: const Icon(Icons.share),
            label: const Text('اشتراک',
                style: TextStyle(fontSize: AppText.small)),
          ),
        ),
      ]),
      const SizedBox(height: 6),
      Row(children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => ArchivePage(
                    slug: widget.slug, title: m?.faName ?? widget.title))),
            icon: const Icon(Icons.history),
            label: const Text('آرشیو قیمت',
                style: TextStyle(fontSize: AppText.small)),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () {
              final other = widget.slug == 'usdollar' ? 'geram18' : 'usdollar';
              ref.read(selectedSlugsProvider.notifier).state = [
                widget.slug,
                other
              ];
              Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => const ComparePage()));
            },
            icon: const Icon(Icons.compare_arrows),
            label: const Text('مقایسه',
                style: TextStyle(fontSize: AppText.small)),
          ),
        ),
      ]),
    ]);
  }

  Widget _tabBody(Market? m) {
    switch (_tab.index) {
      case 0:
        return _chartTab(m);
      case 1:
        return _archiveTab();
      case 2:
        return _analysesTab(m);
      default:
        return _newsTab(m);
    }
  }

  // ───── نمودار ─────
  Widget _chartTab(Market? m) {
    final range = ref.watch(chartRangeProvider);
    final chart = ref.watch(chartProvider(ChartArgs(widget.slug, range)));
    final p = context.pal;
    return Column(children: [
      SizedBox(
        height: 40,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: kRanges.length,
          separatorBuilder: (_, __) => const SizedBox(width: 6),
          itemBuilder: (_, i) {
            final k = kRanges[i];
            return ChoiceChip(
              label: Text(_rangeLabels[k] ?? k,
                  style: const TextStyle(fontSize: AppText.caption)),
              showCheckmark: false,
              selected: range == k,
              selectedColor: AppColors.gold,
              labelStyle:
                  TextStyle(color: range == k ? AppColors.scaffold : p.text),
              onSelected: (_) =>
                  ref.read(chartRangeProvider.notifier).state = k,
            );
          },
        ),
      ),
      const SizedBox(height: 10),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: SegmentedButton<bool>(
          showSelectedIcon: false,
          style: SegmentedButton.styleFrom(
              visualDensity: VisualDensity.compact),
          segments: const [
            ButtonSegment<bool>(value: true, label: Text('خطی')),
            ButtonSegment<bool>(value: false, label: Text('کندل')),
          ],
          selected: {_lineMode},
          onSelectionChanged: (s) => setState(() => _lineMode = s.first),
        ),
      ),
      if (!_lineMode)
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: FilterChip(
            label: const Text('MA۷', style: TextStyle(fontSize: AppText.caption)),
            selected: _ma,
            showCheckmark: false,
            selectedColor: AppColors.gold,
            labelStyle: TextStyle(color: _ma ? AppColors.scaffold : p.text),
            onSelected: (v) => setState(() => _ma = v),
          ),
        ),
      const SizedBox(height: 10),
      RCard(
        padding: const EdgeInsets.fromLTRB(10, 12, 6, 8),
        child: SizedBox(
          height: 280,
          child: chart.when(
            loading: () => const SkeletonPulse(
                child: Skeleton(height: 280, radius: AppTheme.radius)),
            error: (e, _) => ErrorRetry(
              message: ApiException.from(e).message,
              onRetry: () => ref
                  .invalidate(chartProvider(ChartArgs(widget.slug, range))),
            ),
            data: (r) => Column(children: [
              if (r.isCached) OfflineBanner(savedAt: r.savedAt),
              Expanded(
                child: _lineMode
                    ? LineChartWidget(
                        candles: r.candles, decimals: m?.decimals ?? 0)
                    : ChartWidget(
                        candles: r.candles,
                        decimals: m?.decimals ?? 0,
                        gridColor: p.border,
                        labelColor: p.subtext,
                        showMa: _ma,
                      ),
              ),
            ]),
          ),
        ),
      ),
      _similar(m),
    ]);
  }

  // ───── نمادهای مشابه (مثل سایت) ─────
  Widget _similar(Market? m) {
    final grp = m?.grp ?? '';
    if (grp.isEmpty) return const SizedBox.shrink();
    final p = context.pal;
    final list = ref.watch(similarProvider(grp)).valueOrNull ?? const <Market>[];
    final others = list.where((x) => x.slug != widget.slug).take(6).toList();
    if (others.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: RCard(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('نمادهای مشابه', style: AppText.bold(AppText.body, color: p.text)),
          const SizedBox(height: 6),
          for (final o in others)
            InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => DetailPage(slug: o.slug, title: o.faName))),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 9),
                child: Row(children: [
                  Expanded(
                    child: Text(o.faName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.style(AppText.body, color: p.text)),
                  ),
                  Text(PriceFormat.format(o.price, decimals: o.decimals),
                      style: AppText.bold(AppText.small, color: p.text)),
                  const SizedBox(width: 8),
                  PercentBadge(o.percent),
                ]),
              ),
            ),
        ]),
      ),
    );
  }

  // ───── آرشیو ─────
  Widget _archiveTab() {
    final a = ref.watch(detailArchiveProvider(widget.slug));
    final p = context.pal;
    return a.when(
      loading: () => const SkeletonPulse(
          child: Skeleton(height: 240, radius: AppTheme.radius)),
      error: (e, _) => SizedBox(
        height: 220,
        child: ErrorRetry(
          message: ApiException.from(e).message,
          onRetry: () => ref.invalidate(detailArchiveProvider(widget.slug)),
        ),
      ),
      data: (r) {
        if (r.rows.isEmpty) {
          return const SizedBox(
              height: 220, child: EmptyState('هنوز آرشیوی برای این نماد ثبت نشده است.'));
        }
        TextStyle h() => AppText.bold(AppText.caption, color: p.subtext);
        TextStyle c() => AppText.style(AppText.small, color: p.text);
        Widget cell(String t, TextStyle s, {int flex = 1}) => Expanded(
            flex: flex,
            child: Text(t, textAlign: TextAlign.center, maxLines: 1, style: s));
        final dec = ref.watch(detailProvider(widget.slug)).valueOrNull?.market.decimals ?? 0;
        return Column(children: [
          if (r.isCached) OfflineBanner(savedAt: r.savedAt),
          RCard(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            child: Column(children: [
              Row(children: [
                cell('روز', h(), flex: 2),
                cell('باز', h()),
                cell('سقف', h()),
                cell('کف', h()),
                cell('بسته', h()),
              ]),
              Divider(color: p.border),
              for (final row in r.rows)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(children: [
                    cell(row.dayFa, c(), flex: 2),
                    cell(PriceFormat.format(row.open, decimals: dec), c()),
                    cell(PriceFormat.format(row.high, decimals: dec), c()),
                    cell(PriceFormat.format(row.low, decimals: dec), c()),
                    cell(PriceFormat.format(row.close, decimals: dec),
                        AppText.bold(AppText.small, color: p.text)),
                  ]),
                ),
            ]),
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => ArchivePage(
                    slug: widget.slug, title: r.faName.isEmpty ? widget.title : r.faName))),
            icon: const Icon(Icons.history),
            label: const Text('آرشیو کامل'),
          ),
        ]);
      },
    );
  }

  // ───── تحلیل مرتبط ─────
  Widget _analysesTab(Market? m) {
    final a = ref.watch(analysesProvider);
    final p = context.pal;
    return a.when(
      loading: () => const SkeletonPulse(
          child: Column(children: [SkeletonRow(height: 80), SkeletonRow(height: 80)])),
      error: (e, _) => SizedBox(
        height: 220,
        child: ErrorRetry(
          message: ApiException.from(e).message,
          onRetry: () => ref.invalidate(analysesProvider),
        ),
      ),
      data: (res) {
        final key = _keyword(m);
        final rel = key.isEmpty
            ? <AnalysisItem>[]
            : res.items
                .where((i) => i.title.contains(key) || i.teaser.contains(key))
                .toList();
        final show = rel.isNotEmpty ? rel : res.items;
        if (show.isEmpty) {
          return const SizedBox(
              height: 200, child: EmptyState('هنوز تحلیلی منتشر نشده است.'));
        }
        return Column(children: [
          if (rel.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text('تحلیل اختصاصی این نماد پیدا نشد؛ آخرین تحلیل‌ها:',
                  style: AppText.style(AppText.small, color: p.subtext)),
            ),
          for (final i in show.take(_anVisible))
            RCard(
              margin: const EdgeInsets.only(bottom: 8),
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => AnalysisDetailPage(item: i))),
              child: Row(children: [
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(i.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.bold(AppText.body,
                                color: p.text, height: 1.7)),
                        if (i.userName.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(i.userName,
                                style: AppText.style(AppText.caption,
                                    color: p.subtext)),
                          ),
                      ]),
                ),
                if (i.locked)
                  const Icon(Icons.lock_outline, color: AppColors.gold, size: 18),
              ]),
            ),
          if (show.length > _anVisible)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: OutlinedButton.icon(
                onPressed: () => setState(() => _anVisible += 3),
                icon: const Icon(Icons.expand_more_rounded),
                label: const Text('تحلیل بیشتر'),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: TextButton(
                onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const AnalysesPage())),
                child: const Text('همه تحلیل‌ها'),
              ),
            ),
        ]);
      },
    );
  }

  // ───── خبر مرتبط ─────
  Widget _newsTab(Market? m) {
    final a = ref.watch(newsListProvider);
    final p = context.pal;
    return a.when(
      loading: () => const SkeletonPulse(
          child: Column(children: [SkeletonRow(height: 80), SkeletonRow(height: 80)])),
      error: (e, _) => SizedBox(
        height: 220,
        child: ErrorRetry(
          message: ApiException.from(e).message,
          onRetry: () => ref.invalidate(newsListProvider),
        ),
      ),
      data: (res) {
        final key = _keyword(m);
        final rel = key.isEmpty
            ? <NewsItem>[]
            : res.items
                .where((i) => i.title.contains(key) || i.excerpt.contains(key))
                .toList();
        final show = rel.isNotEmpty ? rel : res.items;
        if (show.isEmpty) {
          return const SizedBox(
              height: 200, child: EmptyState('هنوز خبری منتشر نشده است.'));
        }
        return Column(children: [
          if (rel.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text('خبر اختصاصی این نماد پیدا نشد؛ آخرین خبرها:',
                  style: AppText.style(AppText.small, color: p.subtext)),
            ),
          for (final n in show.take(5))
            RCard(
              margin: const EdgeInsets.only(bottom: 8),
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) =>
                      NewsDetailPage(slug: n.slug, title: n.title))),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(n.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.bold(AppText.body,
                            color: p.text, height: 1.7)),
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(FaDate.fromIso(n.publishedAtIso),
                          style: AppText.style(AppText.caption,
                              color: p.subtext)),
                    ),
                  ]),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const NewsPage())),
              icon: const Icon(Icons.newspaper_outlined),
              label: const Text('اخبار بیشتر'),
            ),
          ),
        ]);
      },
    );
  }

  /// کلیدواژه‌ی جستجو: نام فارسی بدون پیشوند «قیمت».
  String _keyword(Market? m) {
    final n = (m?.faName ?? widget.title).trim();
    if (n.length < 2) return '';
    return n;
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.result,
    required this.fallbackName,
    required this.heroTag,
  });
  final DetailResult result;
  final String fallbackName;
  final Object? heroTag;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final m = result.market;
    final name = m.faName.isEmpty ? fallbackName : m.faName;
    Widget title = Text(name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppText.bold(AppText.title, color: p.text));
    if (heroTag != null) {
      title = Hero(
          tag: heroTag!,
          child: Material(type: MaterialType.transparency, child: title));
    }
    final priceText = PriceFormat.format(m.price, decimals: m.decimals);
    final when = [FaDate.fromIso(m.updatedAtIso), PriceFormat.toFa(m.timeFa)]
        .where((e) => e.isNotEmpty)
        .join(' • ');
    return RCard(
      highlight: true,
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        title,
        Align(alignment: AlignmentDirectional.centerStart, child: SourceChip(m.source, large: true)),
        const SizedBox(height: 10),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                transitionBuilder: (c, a) =>
                    FadeTransition(opacity: a, child: c),
                child: Text(priceText,
                    key: ValueKey<String>(priceText),
                    style: AppText.bold(AppText.hero, color: p.text)),
              ),
            ),
          ),
          const SizedBox(width: 8),
          if (m.unit.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(m.unit,
                  style: AppText.style(AppText.small, color: p.subtext)),
            ),
          const Spacer(),
          PercentBadge(m.percent, size: AppText.body),
        ]),
        if (m.toman != null) ...[
          const SizedBox(height: 6),
          Text('≈ ${PriceFormat.format(m.toman)} تومان',
              style: AppText.bold(AppText.bodyL, color: AppColors.gold)),
        ],
        const SizedBox(height: 14),
        Row(children: [
          Expanded(
              child: _Stat(
                  label: 'بالاترین',
                  value: PriceFormat.format(m.high, decimals: m.decimals))),
          Expanded(
              child: _Stat(
                  label: 'پایین‌ترین',
                  value: PriceFormat.format(m.low, decimals: m.decimals))),
        ]),
        const SizedBox(height: 10),
        if (result.isCached)
          OfflineBanner(savedAt: result.savedAt)
        else
          Text(when.isEmpty ? '' : 'آخرین بروزرسانی: $when',
              style: AppText.style(AppText.caption, color: p.subtext)),
      ]),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: AppText.style(AppText.caption, color: p.subtext)),
      const SizedBox(height: 2),
      Text(value, style: AppText.bold(AppText.body, color: p.text)),
    ]);
  }
}
