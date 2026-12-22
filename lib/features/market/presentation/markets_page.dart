import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/offline_banner.dart';
import '../../cars/presentation/cars_list_page.dart';
import '../../cars/presentation/cars_providers.dart';
import '../../detail/presentation/detail_page.dart';
import '../data/market_model.dart';
import '../data/market_stats.dart';
import '../data/spark_repository.dart';
import 'market_providers.dart';
import 'overview_providers.dart';
import 'widgets/market_row.dart';
import 'widgets/overview_widgets.dart';

const List<MapEntry<String, String>> _groups = [
  MapEntry('gold', 'طلا و سکه'),
  MapEntry('currency', 'ارز'),
  MapEntry('crypto', 'کریپتو'),
  MapEntry('union', 'اتحادیه'),
  MapEntry('stock', 'بورس'),
  MapEntry('global', 'جهانی'),
  MapEntry('fund', 'صندوق'),
];

const Map<String, String> _sorts = {
  'sort': 'ترتیب پیش‌فرض',
  'up': 'بیشترین رشد',
  'down': 'بیشترین کاهش',
  'pd': 'قیمت: زیاد به کم',
  'pa': 'قیمت: کم به زیاد',
  'name': 'نام (الفبا)',
};

/// تب «بازارها»: «نمای کلی» (همه‌ی بازارها) + ۷ گروه. هر گروه مثل سایت:
/// نبض بازار، برندگان و بازندگان، نقشه‌ی حرارتی، فیلتر و مرتب‌سازی و ردیف‌هایی با نمودار روند.
class MarketsPage extends ConsumerStatefulWidget {
  const MarketsPage({super.key});

  @override
  ConsumerState<MarketsPage> createState() => _MarketsPageState();
}

class _MarketsPageState extends ConsumerState<MarketsPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;
  String _q = '';
  String _filter = 'all'; // all | up | down
  String _sort = 'sort';

  bool get _isCars => _tab.index == _groups.length + 1;

  /// کشیدن چپ/راست روی صفحه: تب بعدی/قبلی (RTL: کشیدن به راست = تب بعدی).
  void _swipe(DragEndDetails d) {
    final v = d.primaryVelocity ?? 0;
    if (v.abs() < 300) return;
    final next = v > 0 ? _tab.index + 1 : _tab.index - 1;
    if (next < 0 || next >= _tab.length) return;
    _tab.animateTo(next);
  }

  int _indexOf(String g) {
    final i = _groups.indexWhere((e) => e.key == g);
    return i < 0 ? 1 : i + 1;
  }

  @override
  void initState() {
    super.initState();
    _tab = TabController(
      length: _groups.length + 2,
      vsync: this,
      initialIndex: _indexOf(ref.read(groupProvider)),
    );
    _tab.addListener(() {
      if (_tab.indexIsChanging) return;
      setState(() {
        _filter = 'all';
        _sort = 'sort';
      });
      if (_tab.index == 0 || _isCars) return;
      final g = _groups[_tab.index - 1].key;
      if (ref.read(groupProvider) != g) {
        ref.read(groupProvider.notifier).state = g;
      }
    });
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    if (_tab.index == 0) {
      ref.invalidate(allMarketsProvider);
      ref.invalidate(sparksProvider(''));
      try {
        await ref.read(allMarketsProvider.future);
      } catch (_) {}
      return;
    }
    if (_isCars) {
      ref.invalidate(carsListProvider(ref.read(carsQueryProvider)));
      return;
    }
    ref.invalidate(sparksProvider(_groups[_tab.index - 1].key));
    await ref.read(marketsProvider.notifier).load(silent: true);
  }

  void _open(Market m) {
    final tag = 'mk-${m.slug}';
    Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => DetailPage(slug: m.slug, title: m.faName, heroTag: tag)));
  }

  void _goGroup(String key) {
    final i = _indexOf(key);
    if (_tab.index != i) _tab.animateTo(i);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<String>(groupProvider, (_, g) {
      if (_tab.index == 0 || _isCars) return;
      final i = _indexOf(g);
      if (_tab.index != i) _tab.animateTo(i);
    });
    final p = context.pal;
    final overview = _tab.index == 0;
    final cars = _isCars;

    final AsyncValue<List<Market>> data;
    bool cached;
    String last;
    if (overview) {
      final a = ref.watch(allMarketsProvider);
      data = a.whenData((r) => r.list);
      cached = a.valueOrNull?.isCached ?? false;
      final t = a.valueOrNull?.savedAt;
      last = t == null ? '' : '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}:${t.second.toString().padLeft(2, '0')}';
    } else {
      data = ref.watch(marketsProvider);
      cached = ref.watch(cachedProvider);
      last = ref.watch(lastUpdateProvider);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('بازارها')),
      body: Column(children: [
        if (!cars)
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 2, 12, 8),
          child: TextField(
            onChanged: (v) => setState(() => _q = v.trim()),
            textInputAction: TextInputAction.search,
            decoration: const InputDecoration(
              hintText: 'جستجوی دلار، سکه، بیت‌کوین...',
              prefixIcon: Icon(Icons.search),
              isDense: true,
            ),
          ),
        ),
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
          tabs: [
            const Tab(text: 'نمای کلی'),
            for (final g in _groups) Tab(text: g.value),
            const Tab(text: 'خودرو'),
          ],
        ),
        if (cached && !cars) OfflineBanner(hms: last),
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onHorizontalDragEnd: _swipe,
            child: cars
                ? const CarsListPage(embedded: true)
                : data.when(
            loading: () => const SkeletonList(count: 8, height: 66),
            error: (e, _) => ErrorRetry(
              message: ApiException.from(e).message,
              onRetry: () {
                if (overview) {
                  ref.invalidate(allMarketsProvider);
                } else {
                  ref.read(marketsProvider.notifier).load();
                }
              },
            ),
            data: (list) => _Body(
              key: ValueKey<int>(_tab.index),
              list: list,
              overview: overview,
              sparkGroup: overview ? '' : _groups[_tab.index - 1].key,
              query: _q,
              filter: _filter,
              sort: _sort,
              onFilter: (v) => setState(() => _filter = v),
              onSort: (v) => setState(() => _sort = v),
              onOpen: _open,
              onGroup: _goGroup,
              onRefresh: _refresh,
            ),
          ),
          ),
        ),
      ]),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({
    super.key,
    required this.list,
    required this.overview,
    required this.sparkGroup,
    required this.query,
    required this.filter,
    required this.sort,
    required this.onFilter,
    required this.onSort,
    required this.onOpen,
    required this.onGroup,
    required this.onRefresh,
  });

  final List<Market> list;
  final bool overview;
  final String sparkGroup;
  final String query;
  final String filter;
  final String sort;
  final void Function(String) onFilter;
  final void Function(String) onSort;
  final void Function(Market) onOpen;
  final void Function(String) onGroup;
  final Future<void> Function() onRefresh;

  List<Market> _rows() {
    final q = query.toLowerCase();
    var l = list.where((m) {
      if (q.isNotEmpty && !(m.faName.contains(query) || m.slug.toLowerCase().contains(q))) {
        return false;
      }
      if (filter == 'up') return m.percent > 0.004;
      if (filter == 'down') return m.percent < -0.004;
      return true;
    }).toList();
    switch (sort) {
      case 'up':
        l.sort((a, b) => b.percent.compareTo(a.percent));
        break;
      case 'down':
        l.sort((a, b) => a.percent.compareTo(b.percent));
        break;
      case 'pd':
        l.sort((a, b) => b.price.compareTo(a.price));
        break;
      case 'pa':
        l.sort((a, b) => a.price.compareTo(b.price));
        break;
      case 'name':
        l.sort((a, b) => a.faName.compareTo(b.faName));
        break;
    }
    return l;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = MarketStats.of(list);
    final rows = _rows();
    final sparks = ref.watch(sparksProvider(sparkGroup)).valueOrNull ?? const <String, List<double>>{};
    final showStats = query.isEmpty && stats.n >= 3;
    final headers = <Widget>[];
    if (showStats) {
      headers.addAll([
        PulseSection(s: stats),
        const SizedBox(height: 8),
        TopsSection(s: stats, onOpen: onOpen),
        const SizedBox(height: 8),
        if (overview) ...[
          BreadthSection(s: stats, onGroup: onGroup),
          const SizedBox(height: 8),
        ],
        HeatMapSection(s: stats, onOpen: onOpen),
        const SizedBox(height: 14),
      ]);
    }
    headers.add(_Controls(
      filter: filter,
      sort: sort,
      count: rows.length,
      onFilter: onFilter,
      onSort: onSort,
    ));

    return RefreshIndicator(
      color: AppColors.gold,
      onRefresh: onRefresh,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(top: 6, bottom: 16),
        itemCount: 1 + (rows.isEmpty ? 1 : rows.length),
        itemBuilder: (context, i) {
          if (i == 0) {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: headers),
            );
          }
          if (rows.isEmpty) {
            return SizedBox(
              height: 160,
              child: EmptyMessage(query.isEmpty && filter == 'all'
                  ? 'در این گروه هنوز قیمتی ثبت نشده است.'
                  : 'موردی پیدا نشد.'),
            );
          }
          final m = rows[i - 1];
          return MarketRow(
            key: ValueKey<String>(m.slug),
            m: m,
            spark: sparks[m.slug],
            heroTag: 'mk-${m.slug}',
            onTap: () => onOpen(m),
          );
        },
      ),
    );
  }
}

/// فیلتر (همه، صعودی، نزولی) و مرتب‌سازی مثل نوار بالای جدول سایت.
class _Controls extends StatelessWidget {
  const _Controls({
    required this.filter,
    required this.sort,
    required this.count,
    required this.onFilter,
    required this.onSort,
  });

  final String filter;
  final String sort;
  final int count;
  final void Function(String) onFilter;
  final void Function(String) onSort;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    Widget chip(String k, String label) => Padding(
          padding: const EdgeInsetsDirectional.only(end: 6),
          child: ChoiceChip(
            label: Text(label, style: const TextStyle(fontSize: AppText.small)),
            selected: filter == k,
            showCheckmark: false,
            selectedColor: AppColors.gold,
            labelStyle: TextStyle(color: filter == k ? AppColors.scaffold : p.text),
            onSelected: (_) => onFilter(k),
          ),
        );
    return Row(children: [
      chip('all', 'همه'),
      chip('up', 'صعودی'),
      chip('down', 'نزولی'),
      const Spacer(),
      PopupMenuButton<String>(
        tooltip: 'مرتب‌سازی',
        onSelected: onSort,
        itemBuilder: (_) => [
          for (final e in _sorts.entries)
            PopupMenuItem<String>(value: e.key, child: Text(e.value)),
        ],
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.sort, size: 18, color: p.subtext),
          const SizedBox(width: 4),
          Text(_sorts[sort] ?? '', style: AppText.style(AppText.small, color: p.subtext)),
        ]),
      ),
    ]);
  }
}
