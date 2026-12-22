import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/price_format.dart';
import '../../detail/data/candle_model.dart';
import '../../detail/presentation/detail_providers.dart';
import '../data/analysis_chart_model.dart';
import 'analysis_chart_painter.dart';

const _types = {'candle': 'کندل', 'ha': 'هایکن‌آشی', 'line': 'خطی', 'area': 'ناحیه'};

const _indNames = {
  'sma': 'SMA',
  'sma2': 'SMA۲',
  'ema': 'EMA',
  'bb': 'بولینگر',
  'rsi': 'RSI',
  'macd': 'MACD',
  'stoch': 'استوکاستیک',
  'atr': 'ATR',
};

/// نمودار تحلیل (مثل سایت): کندل/خطی/ناحیه/هایکن‌آشی، اندیکاتورها و ابزارهای رسم‌شده
/// توسط تحلیل‌گر (خط روند، فیبوناچی، حمایت و مقاومت، ناحیه، یادداشت، اندازه‌گیری).
class AnalysisChartCard extends ConsumerStatefulWidget {
  const AnalysisChartCard({super.key, required this.spec});
  final AcSpec spec;

  @override
  ConsumerState<AnalysisChartCard> createState() => _AnalysisChartCardState();
}

class _AnalysisChartCardState extends ConsumerState<AnalysisChartCard> {
  double _n = 110;
  double _start = 0;
  int? _cross;
  bool _inited = false;
  String? _initKey;
  AcCalc? _calc;
  Object? _calcFor;
  String _calcSig = '';

  AcSpec get spec => widget.spec;

  /// بازهٔ دادهٔ لازم بر اساس قدیمی‌ترین ابزار رسم‌شده.
  String _range() {
    var minT = double.infinity;
    for (final d in spec.drawings) {
      minT = math.min(minT, d.a.t);
      if (d.b != null) minT = math.min(minT, d.b!.t);
    }
    if (!minT.isFinite) return '1y';
    final age = (DateTime.now().millisecondsSinceEpoch / 1000 - minT) / 86400;
    if (age < 300) return '1y';
    if (age < 650) return '2y';
    if (age < 1700) return '5y';
    return 'all';
  }

  String _sig() => '${spec.type}|${spec.log}|${spec.ind.entries.map((e) => '${e.key}${e.value.on}${e.value.p}').join()}';

  AcCalc _calcFrom(List<Candle> raw) {
    final sig = _sig();
    if (_calc != null && identical(_calcFor, raw) && _calcSig == sig) return _calc!;
    final bars = spec.type == 'ha' ? AcMath.ha(raw) : raw;
    _calc = AcCalc(bars, spec);
    _calcFor = raw;
    _calcSig = sig;
    return _calc!;
  }

  double _tIdx(List<Candle> d, double t) {
    final len = d.length;
    if (len < 2) return 0;
    final avg = (d.last.t - d.first.t) / (len - 1);
    if (avg <= 0) return 0;
    if (t <= d.first.t) return (t - d.first.t) / avg;
    if (t >= d.last.t) return len - 1 + (t - d.last.t) / avg;
    var lo = 0, hi = len - 1;
    while (hi - lo > 1) {
      final m = (lo + hi) >> 1;
      if (d[m].t <= t) {
        lo = m;
      } else {
        hi = m;
      }
    }
    return lo + (t - d[lo].t) / (d[hi].t - d[lo].t);
  }

  void _reset(List<Candle> d) {
    var n = math.min(110, math.max(30, d.length)).toDouble();
    if (spec.drawings.isNotEmpty && d.length > 1) {
      var lo = double.infinity;
      for (final o in spec.drawings) {
        lo = math.min(lo, _tIdx(d, o.a.t));
        if (o.b != null) lo = math.min(lo, _tIdx(d, o.b!.t));
      }
      final need = d.length - lo + 12;
      if (need > n) n = math.min(need, d.length + 40.0);
    }
    _n = n;
    _start = d.length - n + (n * 0.08).roundToDouble();
    _cross = null;
    _clamp(d.length);
  }

  void _clamp(int len) {
    _n = _n.clamp(15, math.max(60, len + 40)).toDouble();
    _start = _start.clamp(-(_n - 5), len - 5.0).toDouble();
  }

  void _zoom(double f, int len) {
    final center = _start + _n / 2;
    setState(() {
      _n *= f;
      _clamp(len);
      _start = center - _n / 2;
      _clamp(len);
    });
  }

  void _pick(double dx, double width, List<Candle> bars) {
    final w = width - kAcAxisW;
    if (w <= 0 || bars.isEmpty) return;
    if (dx > w) return;
    final cw = w / _n;
    final i = (dx / cw - 0.5 + _start).round().clamp(0, bars.length - 1);
    setState(() => _cross = i);
  }

  void _toggle(String k, bool v) {
    setState(() {
      spec.ind[k]!.on = v;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final range = _range();
    final chart = ref.watch(chartProvider(ChartArgs(spec.slug, range)));
    final detail = ref.watch(detailProvider(spec.slug)).valueOrNull;
    final name = detail?.market.faName ?? spec.slug;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: p.border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.candlestick_chart_outlined, color: AppColors.gold, size: 20),
          const SizedBox(width: 6),
          Expanded(
            child: Text('نمودار تحلیل · $name',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.bold(AppText.body, color: p.text)),
          ),
          if (spec.drawings.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.gold.withOpacity(0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text('${PriceFormat.toFa('${spec.drawings.length}')} ابزار رسم‌شده',
                  style: AppText.style(AppText.caption, color: AppColors.gold)),
            ),
        ]),
        const SizedBox(height: 10),
        chart.when(
          loading: () => const SizedBox(
              height: 220, child: Center(child: CircularProgressIndicator(color: AppColors.gold))),
          error: (e, _) => SizedBox(
            height: 160,
            child: Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(ApiException.from(e).message,
                    textAlign: TextAlign.center, style: AppText.style(AppText.small, color: p.subtext)),
                TextButton(
                    onPressed: () => ref.invalidate(chartProvider(ChartArgs(spec.slug, range))),
                    child: const Text('تلاش مجدد')),
              ]),
            ),
          ),
          data: (res) {
            final raw = AcMath.aggregate(res.candles, spec.tf);
            if (raw.length < 2) {
              return SizedBox(
                height: 120,
                child: Center(
                    child: Text('داده‌ی کافی برای نمودار نیست.',
                        style: AppText.style(AppText.small, color: p.subtext))),
              );
            }
            final key = '${spec.slug}|$range|${raw.length}';
            if (!_inited || _initKey != key) {
              _inited = true;
              _initKey = key;
              _reset(raw);
            }
            return _chartBody(context, raw, name, res.isCached);
          },
        ),
      ]),
    );
  }

  Widget _chartBody(BuildContext context, List<Candle> raw, String name, bool cached) {
    final p = context.pal;
    final calc = _calcFrom(raw);
    final subs = calc.subs();
    final dec = ref.watch(detailProvider(spec.slug)).valueOrNull?.market.decimals ?? _guessDec(raw);
    final h = kAcMainH + subs.length * kAcSubH + kAcTimeH;

    Widget chip(String label, bool on, VoidCallback f) => Padding(
          padding: const EdgeInsetsDirectional.only(end: 6),
          child: ChoiceChip(
            label: Text(label, style: const TextStyle(fontSize: AppText.caption)),
            selected: on,
            showCheckmark: false,
            selectedColor: AppColors.gold,
            visualDensity: VisualDensity.compact,
            labelStyle: TextStyle(color: on ? AppColors.scaffold : p.text),
            onSelected: (_) => f(),
          ),
        );

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(
        height: 38,
        child: ListView(scrollDirection: Axis.horizontal, children: [
          for (final e in _types.entries)
            chip(e.value, spec.type == e.key, () => setState(() => spec.type = e.key)),
          chip('لگاریتمی', spec.log, () => setState(() => spec.log = !spec.log)),
        ]),
      ),
      SizedBox(
        height: 38,
        child: ListView(scrollDirection: Axis.horizontal, children: [
          for (final e in _indNames.entries)
            chip(e.value, spec.ind[e.key]!.on, () => _toggle(e.key, !spec.ind[e.key]!.on)),
        ]),
      ),
      const SizedBox(height: 6),
      ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: LayoutBuilder(builder: (context, box) {
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragUpdate: (d) {
              final cw = (box.maxWidth - kAcAxisW) / _n;
              setState(() {
                _start -= d.delta.dx / cw;
                _clamp(raw.length);
              });
            },
            onTapDown: (d) => _pick(d.localPosition.dx, box.maxWidth, calc.bars),
            onLongPressStart: (d) => _pick(d.localPosition.dx, box.maxWidth, calc.bars),
            onLongPressMoveUpdate: (d) => _pick(d.localPosition.dx, box.maxWidth, calc.bars),
            onDoubleTap: () => setState(() => _reset(raw)),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: CustomPaint(
                size: Size(box.maxWidth, h),
                painter: AcPainter(
                  calc: calc,
                  raw: raw,
                  decimals: dec,
                  n: _n,
                  start: _start,
                  cross: _cross,
                  pal: p,
                  name: name,
                ),
              ),
            ),
          );
        }),
      ),
      const SizedBox(height: 6),
      Row(children: [
        IconButton(
            tooltip: 'بزرگ‌نمایی',
            visualDensity: VisualDensity.compact,
            onPressed: () => _zoom(0.8, raw.length),
            icon: const Icon(Icons.zoom_in)),
        IconButton(
            tooltip: 'کوچک‌نمایی',
            visualDensity: VisualDensity.compact,
            onPressed: () => _zoom(1.25, raw.length),
            icon: const Icon(Icons.zoom_out)),
        IconButton(
            tooltip: 'بازنشانی',
            visualDensity: VisualDensity.compact,
            onPressed: () => setState(() => _reset(raw)),
            icon: const Icon(Icons.center_focus_strong_outlined)),
        const Spacer(),
        Flexible(
          child: Text(
            cached ? 'آفلاین · با کشیدن جابه‌جا و با لمس قیمت را ببینید' : 'با کشیدن جابه‌جا کنید، با لمس قیمت را ببینید',
            textAlign: TextAlign.end,
            maxLines: 2,
            style: AppText.style(AppText.caption, color: p.subtext),
          ),
        ),
      ]),
    ]);
  }

  int _guessDec(List<Candle> d) {
    final v = d.last.c.abs();
    if (v >= 1000) return 0;
    if (v >= 1) return 2;
    return 6;
  }
}
