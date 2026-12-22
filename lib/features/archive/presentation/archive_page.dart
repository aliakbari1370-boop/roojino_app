import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/price_format.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/offline_banner.dart';
import '../data/archive_repository.dart';

const Map<String, String> _kArchiveSymbols = {
  'geram18': 'طلای ۱۸ عیار',
  'sekeh-emami': 'سکه امامی',
  'usdollar': 'دلار',
  'tether': 'تتر',
  'bitcoin': 'بیت‌کوین',
};

const Map<int, String> _kDaysLabels = {
  30: '۳۰ روز',
  90: '۹۰ روز',
  180: '۱۸۰ روز',
  0: 'همه',
};

class ArchivePage extends ConsumerStatefulWidget {
  const ArchivePage({super.key, this.slug = 'geram18', this.title = ''});
  final String slug;
  final String title;

  @override
  ConsumerState<ArchivePage> createState() => _ArchivePageState();
}

class _ArchivePageState extends ConsumerState<ArchivePage> {
  final ScrollController _sc = ScrollController();
  final List<ArchiveRow> _rows = <ArchiveRow>[];
  late String _slug;
  String _name = '';
  int _days = 30;
  int _page = 0;
  int _lastPage = 1;
  int _total = 0;
  bool _loading = false;
  int _gen = 0;
  bool _cached = false;
  DateTime? _savedAt;
  String? _error;

  @override
  void initState() {
    super.initState();
    _slug = widget.slug;
    _name = widget.title.isNotEmpty
        ? widget.title
        : (_kArchiveSymbols[_slug] ?? '');
    _sc.addListener(() {
      if (_sc.hasClients &&
          _sc.position.pixels >= _sc.position.maxScrollExtent - 200) {
        _loadMore();
      }
    });
    _reload();
  }

  @override
  void dispose() {
    _sc.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    _gen++;
    _loading = false;
    setState(() {
      _rows.clear();
      _page = 0;
      _lastPage = 1;
      _total = 0;
      _error = null;
      _cached = false;
    });
    await _loadMore();
  }

  Future<void> _loadMore() async {
    if (_loading || (_page > 0 && _page >= _lastPage)) return;
    final gen = _gen;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final r = await ref
          .read(archiveRepositoryProvider)
          .fetchArchive(_slug, _days, _page + 1);
      if (!mounted || gen != _gen) return;
      setState(() {
        _rows.addAll(r.rows);
        _page = r.page;
        _lastPage = r.lastPage;
        _total = r.total;
        _cached = _cached || r.isCached;
        _savedAt = r.savedAt;
        if (r.faName.isNotEmpty) _name = r.faName;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || gen != _gen) return;
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  int _decimals() {
    var d = 0;
    for (final r in _rows) {
      for (final v in [r.open, r.high, r.low, r.close]) {
        final s = v.toString();
        if (s.contains('.') && !s.contains('e')) {
          final n = s.length - s.indexOf('.') - 1;
          if (n > d) d = n;
        }
      }
    }
    return d > 6 ? 6 : d;
  }

  @override
  Widget build(BuildContext context) {
    final dec = _decimals();
    return Scaffold(
      appBar: AppBar(
        title: Text(_name.isEmpty ? 'آرشیو قیمت' : 'آرشیو $_name'),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'انتخاب نماد',
            icon: const Icon(Icons.swap_vert),
            onSelected: (v) {
              _slug = v;
              _name = _kArchiveSymbols[v] ?? '';
              _reload();
            },
            itemBuilder: (_) => [
              for (final e in _kArchiveSymbols.entries)
                PopupMenuItem<String>(value: e.key, child: Text(e.value)),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: Row(
              children: [
                for (final e in _kDaysLabels.entries)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: ChoiceChip(
                        label: SizedBox(
                          width: double.infinity,
                          child: Text(e.value,
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 11)),
                        ),
                        showCheckmark: false,
                        selected: _days == e.key,
                        selectedColor: AppColors.gold,
                        labelStyle:
                            TextStyle(color: _days == e.key ? AppColors.darkBg : null),
                        padding: EdgeInsets.zero,
                        onSelected: (_) {
                          _days = e.key;
                          _reload();
                        },
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (_cached) OfflineBanner(savedAt: _savedAt),
          _headerRow(),
          Expanded(child: _body(dec)),
        ],
      ),
    );
  }

  Widget _headerRow() {
    const st = TextStyle(
        fontSize: 11, color: AppColors.gold, fontWeight: FontWeight.w700);
    return Container(
      color: Theme.of(context).cardColor,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: const Row(
        children: [
          Expanded(flex: 3, child: Text('روز', style: st)),
          Expanded(flex: 3, child: Text('باز', style: st)),
          Expanded(flex: 3, child: Text('سقف', style: st)),
          Expanded(flex: 3, child: Text('کف', style: st)),
          Expanded(flex: 3, child: Text('بسته', style: st)),
        ],
      ),
    );
  }

  Widget _body(int dec) {
    if (_rows.isEmpty && _loading) {
      return const SkeletonList(count: 8, height: 44);
    }
    if (_rows.isEmpty && _error != null) {
      return ErrorRetry(message: _error!, onRetry: _reload);
    }
    if (_rows.isEmpty) {
      return const Center(child: Text('موردی پیدا نشد'));
    }
    return RefreshIndicator(
      color: AppColors.gold,
      onRefresh: _reload,
      child: ListView.builder(
        controller: _sc,
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: _rows.length + 1,
        itemBuilder: (_, i) {
          if (i == _rows.length) return _footer();
          final r = _rows[i];
          final up = r.close >= r.open;
          String f(double v) => PriceFormat.format(v, decimals: dec);
          const st = TextStyle(fontSize: 11);
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              border: Border(
                  bottom: BorderSide(color: AppColors.lightSub.withOpacity(0.15))),
            ),
            child: Row(
              children: [
                Expanded(flex: 3, child: Text(r.dayFa, style: st)),
                Expanded(flex: 3, child: Text(f(r.open), style: st)),
                Expanded(flex: 3, child: Text(f(r.high), style: st)),
                Expanded(flex: 3, child: Text(f(r.low), style: st)),
                Expanded(
                  flex: 3,
                  child: Text(f(r.close),
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: up ? AppColors.up : AppColors.down)),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _footer() {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(
            child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: AppColors.gold))),
      );
    }
    if (_error != null) {
      return Padding(
        padding: const EdgeInsets.all(12),
        child: Column(children: [
          Text(_error!, textAlign: TextAlign.center),
          const SizedBox(height: 6),
          FilledButton(onPressed: _loadMore, child: const Text('تلاش مجدد')),
        ]),
      );
    }
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Text(
        _page >= _lastPage
            ? 'پایان فهرست (${PriceFormat.format(_total)} روز)'
            : '',
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 11, color: AppColors.lightSub),
      ),
    );
  }
}
