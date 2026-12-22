import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/price_format.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/offline_banner.dart';
import '../../detail/presentation/detail_page.dart';
import '../../news/presentation/analyses_page.dart';
import '../../news/presentation/news_detail_page.dart';
import '../data/search_repository.dart';
import 'search_providers.dart';

class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key});

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  final TextEditingController _ctrl = TextEditingController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    // هر بار صفحه باز می‌شود از حالت خالی شروع کن.
    Future<void>.microtask(() {
      if (mounted) ref.read(queryProvider.notifier).state = '';
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  void _onChanged(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      if (mounted) ref.read(queryProvider.notifier).state = v.trim();
    });
    setState(() {});
  }

  void _setNow(String v) {
    _debounce?.cancel();
    _ctrl.text = v;
    _ctrl.selection = TextSelection.collapsed(offset: v.length);
    ref.read(queryProvider.notifier).state = v.trim();
    setState(() {});
  }

  void _push(Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  Future<void> _openItem(String groupKey, SearchItem it) async {
    if (groupKey == 'sym' && it.slug != null) {
      _push(DetailPage(slug: it.slug!, title: it.t));
    } else if (groupKey == 'news' && it.u.startsWith('/news/')) {
      _push(NewsDetailPage(slug: it.u.substring('/news/'.length), title: it.t));
    } else if (groupKey == 'ana') {
      _push(const AnalysesPage());
    } else {
      try {
        final path = it.u.startsWith('/') ? it.u : '/${it.u}';
        await launchUrl(Uri.parse('https://roojino.com$path'),
            mode: LaunchMode.externalApplication);
      } catch (_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('باز کردن لینک ممکن نشد.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = ref.watch(queryProvider);
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _ctrl,
          autofocus: true,
          onChanged: _onChanged,
          onSubmitted: _setNow,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: 'جستجوی دلار، سکه، بیت‌کوین...',
            border: InputBorder.none,
            suffixIcon: _ctrl.text.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => _setNow(''),
                  ),
          ),
        ),
      ),
      body: q.isEmpty ? _trending() : _results(q),
    );
  }

  Widget _results(String q) {
    final res = ref.watch(searchProvider(q));
    return res.when(
      loading: () => const SkeletonList(count: 6, height: 64),
      error: (e, _) => ErrorRetry(
        message: '$e',
        onRetry: () => ref.invalidate(searchProvider(q)),
      ),
      data: (r) {
        if (r.groups.isEmpty) {
          return const Center(child: Text('موردی پیدا نشد'));
        }
        return ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            if (r.isCached) OfflineBanner(savedAt: r.savedAt),
            for (final g in r.groups) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                child: Text(g.title,
                    style: const TextStyle(
                        color: AppColors.gold, fontWeight: FontWeight.w700)),
              ),
              for (final it in g.items) _itemTile(g.key, it),
            ],
          ],
        );
      },
    );
  }

  Widget _itemTile(String groupKey, SearchItem it) {
    final isSym = groupKey == 'sym' && it.p != null;
    final color = it.d == 'up'
        ? AppColors.up
        : (it.d == 'down' ? AppColors.down : AppColors.lightSub);
    final arrow = it.d == 'up'
        ? Icons.arrow_drop_up
        : (it.d == 'down' ? Icons.arrow_drop_down : Icons.remove);
    return ListTile(
      leading: Text(it.i.isEmpty ? '•' : it.i, style: const TextStyle(fontSize: 22)),
      title: Text(it.t, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: it.s.isEmpty
          ? null
          : Text(it.s,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, color: AppColors.lightSub)),
      trailing: isSym
          ? Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(it.p ?? '',
                    style: const TextStyle(
                        color: AppColors.gold, fontWeight: FontWeight.w700)),
                if (it.c != null)
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(arrow, color: color, size: 18),
                    Text('${it.c}٪',
                        style: TextStyle(color: color, fontSize: 11)),
                  ]),
              ],
            )
          : null,
      onTap: () => _openItem(groupKey, it),
    );
  }

  Widget _trending() {
    final d = ref.watch(trendDaysProvider);
    final res = ref.watch(trendingProvider(d));
    const labels = {1: 'امروز', 7: 'هفته', 30: 'ماه'};
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Row(
            children: [
              const Text('پرجستجوترین‌ها',
                  style: TextStyle(
                      color: AppColors.gold, fontWeight: FontWeight.w700)),
              const Spacer(),
              for (final k in const [1, 7, 30])
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 6),
                  child: ChoiceChip(
                    label: Text(labels[k]!, style: const TextStyle(fontSize: 11)),
                    selected: d == k,
                    showCheckmark: false,
                    selectedColor: AppColors.gold,
                    labelStyle: TextStyle(color: d == k ? AppColors.darkBg : null),
                    onSelected: (_) =>
                        ref.read(trendDaysProvider.notifier).state = k,
                  ),
                ),
            ],
          ),
        ),
        res.when(
          loading: () => const SizedBox(
              height: 380, child: SkeletonList(count: 5, height: 64)),
          error: (e, _) => SizedBox(
            height: 300,
            child: ErrorRetry(
              message: '$e',
              onRetry: () => ref.invalidate(trendingProvider(d)),
            ),
          ),
          data: (r) => Column(
            children: [
              if (r.isCached) OfflineBanner(savedAt: r.savedAt),
              if (r.cards.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('موردی پیدا نشد'),
                ),
              for (final c in r.cards) _trendTile(c),
              if (r.terms.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final t in r.terms)
                        ActionChip(
                          label: Text(t.t, style: const TextStyle(fontSize: 12)),
                          onPressed: () => _setNow(t.t),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _trendTile(TrendCard c) {
    final p = c.percent;
    final color = p > 0.004
        ? AppColors.up
        : (p < -0.004 ? AppColors.down : AppColors.lightSub);
    final icon = p > 0.004
        ? Icons.arrow_drop_up
        : (p < -0.004 ? Icons.arrow_drop_down : Icons.remove);
    final ps = c.price.toString();
    final dec = ps.contains('.') && !ps.contains('e')
        ? (ps.length - ps.indexOf('.') - 1).clamp(0, 6)
            .toInt()
        : 0;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radius),
        onTap: () => _push(DetailPage(slug: c.slug, title: c.name)),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(c.name,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(c.unit,
                        style: const TextStyle(fontSize: 11, color: AppColors.lightSub)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(PriceFormat.format(c.price, decimals: dec),
                      style: const TextStyle(
                          color: AppColors.gold,
                          fontWeight: FontWeight.w700,
                          fontSize: 16)),
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(icon, color: color, size: 18),
                    Text(PriceFormat.percent(p),
                        textDirection: TextDirection.ltr,
                        style: TextStyle(color: color, fontSize: 12)),
                  ]),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
