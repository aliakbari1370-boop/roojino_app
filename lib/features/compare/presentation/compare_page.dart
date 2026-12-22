import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/price_format.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/offline_banner.dart';
import '../../market/data/market_model.dart';
import '../data/compare_repository.dart';
import 'compare_providers.dart';

const Map<String, String> _rangeLabels = {
  '1m': 'ماه',
  '3m': 'سه‌ماهه',
  '6m': 'شش‌ماهه',
  '1y': 'سال',
  '2y': 'دوسال',
  'all': 'همه',
};

const List<Color> _palette = [
  AppColors.gold,
  AppColors.up,
  Color(0xFF4DA3FF),
  Color(0xFFFF7A59),
  Color(0xFFB07CFF),
  Color(0xFFFF4D9A),
];

class ComparePage extends ConsumerStatefulWidget {
  const ComparePage({super.key});

  @override
  ConsumerState<ComparePage> createState() => _ComparePageState();
}

class _ComparePageState extends ConsumerState<ComparePage> {
  int? _sel;

  String _name(String slug, CompareData? data, List<Market> all) {
    final s = data?.series[slug];
    if (s != null && s.name.isNotEmpty) return s.name;
    for (final m in all) {
      if (m.slug == slug) return m.faName;
    }
    return slug;
  }

  List<double?> _line(CompareSeries s, bool pct) {
    if (!pct) return s.v;
    double? base;
    for (final x in s.v) {
      if (x != null && x != 0) {
        base = x;
        break;
      }
    }
    if (base == null) return List<double?>.filled(s.v.length, null);
    final b = base;
    return s.v.map((x) => x == null ? null : (x / b - 1) * 100).toList();
  }

  void _share(List<String> slugs, String range, String mode, List<String> names) {
    try {
      Share.share(
        'مقایسه ${names.join(' و ')} در روژینو:\nhttps://roojino.com/compare?s=${slugs.join(',')}&r=$range&m=$mode',
      );
    } catch (_) {}
  }

  Future<void> _pick() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).cardColor,
      builder: (_) => const _PickerSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final slugs = ref.watch(selectedSlugsProvider);
    final range = ref.watch(compareRangeProvider);
    final mode = ref.watch(compareModeProvider);
    final all = ref.watch(allMarketsProvider).valueOrNull ?? const <Market>[];
    final key = '${slugs.join(',')}|$range';
    final res = slugs.isEmpty ? null : ref.watch(compareProvider(key));
    final data = res?.valueOrNull;
    final names = [for (final s in slugs) _name(s, data, all)];

    return Scaffold(
      appBar: AppBar(
        title: const Text('مقایسه'),
        actions: [
          IconButton(
            tooltip: 'اشتراک‌گذاری لینک',
            icon: const Icon(Icons.share),
            onPressed:
                slugs.isEmpty ? null : () => _share(slugs, range, mode, names),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.gold,
        onRefresh: () async {
          if (slugs.isEmpty) return;
          ref.invalidate(compareProvider(key));
          try {
            await ref.read(compareProvider(key).future);
          } catch (_) {}
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(12),
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (var i = 0; i < slugs.length; i++)
                  InputChip(
                    avatar: CircleAvatar(
                        backgroundColor: _palette[i % _palette.length],
                        radius: 6),
                    label: Text(names[i], style: const TextStyle(fontSize: 12)),
                    onDeleted: () {
                      _sel = null;
                      ref.read(selectedSlugsProvider.notifier).state = [
                        for (final s in slugs)
                          if (s != slugs[i]) s
                      ];
                    },
                  ),
                if (slugs.length < 6)
                  ActionChip(
                    avatar: const Icon(Icons.add, size: 16),
                    label: const Text('افزودن نماد',
                        style: TextStyle(fontSize: 12)),
                    onPressed: _pick,
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                for (final k in kCompareRanges)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: ChoiceChip(
                        label: SizedBox(
                          width: double.infinity,
                          child: Text(_rangeLabels[k]!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 10)),
                        ),
                        showCheckmark: false,
                        selected: range == k,
                        selectedColor: AppColors.gold,
                        labelStyle:
                            TextStyle(color: range == k ? AppColors.darkBg : null),
                        padding: EdgeInsets.zero,
                        onSelected: (_) {
                          _sel = null;
                          ref.read(compareRangeProvider.notifier).state = k;
                        },
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment<String>(value: 'pct', label: Text('درصد تغییر')),
                ButtonSegment<String>(value: 'abs', label: Text('قیمت واقعی')),
              ],
              selected: {mode},
              onSelectionChanged: (s) {
                _sel = null;
                ref.read(compareModeProvider.notifier).state = s.first;
              },
            ),
            const SizedBox(height: 12),
            if (res == null)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: Text('یک نماد برای مقایسه انتخاب کنید.')),
              )
            else
              res.when(
                loading: () => Container(
                  height: 300,
                  decoration: BoxDecoration(
                    color: AppColors.lightSub.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(AppTheme.radius),
                  ),
                ),
                error: (e, _) => SizedBox(
                  height: 300,
                  child: ErrorRetry(
                    message: '$e',
                    onRetry: () => ref.invalidate(compareProvider(key)),
                  ),
                ),
                data: (d) => _content(d, slugs, mode == 'pct'),
              ),
            const SizedBox(height: 16),
            const Text(
              'اطلاعات این برنامه صرفاً جنبه‌ی آگاهی‌رسانی دارد و توصیه‌ی خرید یا سرمایه‌گذاری نیست.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 10, color: AppColors.lightSub),
            ),
          ],
        ),
      ),
    );
  }

  Widget _content(CompareData d, List<String> slugs, bool pct) {
    final shown = [for (final s in slugs) if (d.series.containsKey(s)) s];
    if (shown.isEmpty || d.labels.length < 2) {
      return Container(
        height: 200,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(AppTheme.radius),
        ),
        child: const Text('دیتای نمودار موجود نیست'),
      );
    }
    final colors = <Color>[
      for (final s in shown) _palette[slugs.indexOf(s) % _palette.length]
    ];
    final lines = [for (final s in shown) _line(d.series[s]!, pct)];
    final n = d.labels.length;
    final idx = (_sel ?? (n - 1)).clamp(0, n - 1).toInt();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (d.isCached) OfflineBanner(savedAt: d.savedAt),
        Container(
          height: 280,
          padding: const EdgeInsets.fromLTRB(4, 12, 8, 8),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(AppTheme.radius),
          ),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: LayoutBuilder(
              builder: (_, c) {
                void pick(double dx) {
                  final w = c.maxWidth - _LinesPainter.left - _LinesPainter.right;
                  if (w <= 0) return;
                  final i = (((dx - _LinesPainter.left) / w) * (n - 1))
                      .round()
                      .clamp(0, n - 1)
                      .toInt();
                  setState(() => _sel = i);
                }

                return GestureDetector(
                  onTapDown: (t) => pick(t.localPosition.dx),
                  onHorizontalDragUpdate: (t) => pick(t.localPosition.dx),
                  child: CustomPaint(
                    size: Size(c.maxWidth, c.maxHeight),
                    painter: _LinesPainter(
                      lines: lines,
                      colors: colors,
                      sel: _sel,
                      pct: pct,
                      gridColor: AppColors.lightSub.withOpacity(0.2),
                      textColor: AppColors.lightSub,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(AppTheme.radius),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(idx < d.fa.length ? d.fa[idx] : '',
                  style: const TextStyle(fontSize: 11, color: AppColors.lightSub)),
              const SizedBox(height: 6),
              for (var k = 0; k < shown.length; k++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      CircleAvatar(backgroundColor: colors[k], radius: 5),
                      const SizedBox(width: 8),
                      Expanded(
                          child: Text(d.series[shown[k]]!.name,
                              style: const TextStyle(fontSize: 12))),
                      Text(
                        lines[k][idx] == null
                            ? '—'
                            : (pct
                                ? PriceFormat.percent(lines[k][idx])
                                : PriceFormat.format(d.series[shown[k]]!.v[idx],
                                    decimals: d.series[shown[k]]!.dec)),
                        textDirection: TextDirection.ltr,
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: colors[k]),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _stats(d, shown, colors),
        const SizedBox(height: 12),
        if (shown.length > 1) _corr(d, shown),
      ],
    );
  }

  Widget _stats(CompareData d, List<String> shown, List<Color> colors) {
    const h = TextStyle(
        fontSize: 11, color: AppColors.gold, fontWeight: FontWeight.w700);
    Widget cell(String t, {TextStyle? st, int flex = 2}) => Expanded(
        flex: flex,
        child: Text(t,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: st ?? const TextStyle(fontSize: 11)));
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Column(
        children: [
          Row(children: [
            cell('نماد', st: h, flex: 3),
            cell('تغییر', st: h),
            cell('نوسان', st: h),
            cell('افت', st: h),
          ]),
          const Divider(height: 14),
          for (var k = 0; k < shown.length; k++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(children: [
                cell(d.series[shown[k]]!.name,
                    st: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: colors[k]),
                    flex: 3),
                cell(PriceFormat.percent(d.series[shown[k]]!.chg),
                    st: TextStyle(
                        fontSize: 11,
                        color: d.series[shown[k]]!.chg >= 0
                            ? AppColors.up
                            : AppColors.down)),
                cell('${PriceFormat.format(d.series[shown[k]]!.vol, decimals: 2)}٪'),
                cell(PriceFormat.percent(d.series[shown[k]]!.dd),
                    st: const TextStyle(fontSize: 11, color: AppColors.down)),
              ]),
            ),
        ],
      ),
    );
  }

  Widget _corr(CompareData d, List<String> shown) {
    Widget cell(String t, {Color? bg, bool bold = false}) => Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
          color: bg,
          child: Text(t,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: 10,
                  fontWeight: bold ? FontWeight.w700 : FontWeight.w400)),
        );
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('ماتریس همبستگی',
              style: TextStyle(
                  fontSize: 12,
                  color: AppColors.gold,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Table(
            defaultVerticalAlignment: TableCellVerticalAlignment.middle,
            children: [
              TableRow(children: [
                cell(''),
                for (final s in shown) cell(d.series[s]!.name, bold: true),
              ]),
              for (final a in shown)
                TableRow(children: [
                  cell(d.series[a]!.name, bold: true),
                  for (final b in shown)
                    () {
                      final v = d.corr[a]?[b];
                      if (v == null) return cell('—');
                      final c = v >= 0 ? AppColors.up : AppColors.down;
                      return cell(PriceFormat.format(v, decimals: 2),
                          bg: c.withOpacity(v.abs().clamp(0.0, 1.0).toDouble() * 0.45));
                    }(),
                ]),
            ],
          ),
        ],
      ),
    );
  }
}

class _PickerSheet extends ConsumerStatefulWidget {
  const _PickerSheet();

  @override
  ConsumerState<_PickerSheet> createState() => _PickerSheetState();
}

class _PickerSheetState extends ConsumerState<_PickerSheet> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(allMarketsProvider);
    final sel = ref.watch(selectedSlugsProvider);
    return SafeArea(
      child: Padding(
        padding:
            EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.7,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: TextField(
                  onChanged: (v) => setState(() => _q = v.trim().toLowerCase()),
                  decoration: const InputDecoration(
                    hintText: 'جستجوی نماد (حداکثر ۶ مورد)',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
              ),
              Expanded(
                child: all.when(
                  loading: () => const Center(
                      child: DotsLoader()),
                  error: (e, _) => ErrorRetry(
                    message: '$e',
                    onRetry: () => ref.invalidate(allMarketsProvider),
                  ),
                  data: (list) {
                    final f = [
                      for (final m in list)
                        if (_q.isEmpty ||
                            m.faName.toLowerCase().contains(_q) ||
                            m.slug.toLowerCase().contains(_q))
                          m
                    ];
                    if (f.isEmpty) {
                      return const Center(child: Text('موردی پیدا نشد'));
                    }
                    return ListView.builder(
                      itemCount: f.length,
                      itemBuilder: (_, i) {
                        final m = f[i];
                        final on = sel.contains(m.slug);
                        return CheckboxListTile(
                          value: on,
                          activeColor: AppColors.gold,
                          checkColor: AppColors.darkBg,
                          title: Text(m.faName),
                          subtitle: Text(m.unit,
                              style: const TextStyle(fontSize: 11)),
                          onChanged: (v) {
                            final cur = [...ref.read(selectedSlugsProvider)];
                            if (v == true) {
                              if (cur.length >= 6) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                        content: Text(
                                            'حداکثر ۶ نماد قابل مقایسه است.')));
                                return;
                              }
                              if (!cur.contains(m.slug)) cur.add(m.slug);
                            } else {
                              cur.remove(m.slug);
                            }
                            ref.read(selectedSlugsProvider.notifier).state = cur;
                          },
                        );
                      },
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('تایید'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LinesPainter extends CustomPainter {
  _LinesPainter({
    required this.lines,
    required this.colors,
    required this.sel,
    required this.pct,
    required this.gridColor,
    required this.textColor,
  });

  static const double left = 56;
  static const double right = 6;
  static const double top = 6;
  static const double bottom = 6;

  final List<List<double?>> lines;
  final List<Color> colors;
  final int? sel;
  final bool pct;
  final Color gridColor;
  final Color textColor;

  String _label(double v) {
    if (pct) return '${PriceFormat.format(v, decimals: 0)}٪';
    final a = v.abs();
    if (a >= 1e9) return '${PriceFormat.format(v / 1e9, decimals: 1)} میلیارد';
    if (a >= 1e6) return '${PriceFormat.format(v / 1e6, decimals: 1)} میلیون';
    if (a >= 1e4) return '${PriceFormat.format(v / 1e3, decimals: 0)} هزار';
    return PriceFormat.format(v, decimals: a < 100 ? 2 : 0);
  }

  void _text(Canvas canvas, String t, Offset o, {bool right = true}) {
    final tp = TextPainter(
      text: TextSpan(
          text: t,
          style: TextStyle(
              color: textColor, fontSize: 9, fontFamily: AppTheme.fontFamily)),
      textDirection: TextDirection.rtl,
    )..layout(maxWidth: left - 4);
    tp.paint(canvas, right ? Offset(o.dx - tp.width, o.dy - tp.height / 2) : o);
  }

  @override
  void paint(Canvas canvas, Size size) {
    double? lo;
    double? hi;
    var n = 0;
    for (final l in lines) {
      if (l.length > n) n = l.length;
      for (final v in l) {
        if (v == null || v.isNaN || v.isInfinite) continue;
        lo = lo == null || v < lo ? v : lo;
        hi = hi == null || v > hi ? v : hi;
      }
    }
    if (lo == null || hi == null || n < 2) return;
    if (hi == lo) {
      hi += 1;
      lo -= 1;
    }
    final pad = (hi - lo) * 0.05;
    final minV = lo - pad;
    final maxV = hi + pad;
    final w = size.width - left - right;
    final h = size.height - top - bottom;
    if (w <= 0 || h <= 0) return;

    double xAt(int i) => left + w * i / (n - 1);
    double yAt(double v) => top + h * (1 - (v - minV) / (maxV - minV));

    final grid = Paint()
      ..color = gridColor
      ..strokeWidth = 0.7;
    for (var g = 0; g <= 4; g++) {
      final y = top + h * g / 4;
      canvas.drawLine(Offset(left, y), Offset(left + w, y), grid);
      _text(canvas, _label(maxV - (maxV - minV) * g / 4), Offset(left - 4, y));
    }

    for (var k = 0; k < lines.length; k++) {
      final p = Paint()
        ..color = colors[k % colors.length]
        ..strokeWidth = 1.8
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round;
      final path = Path();
      var pen = false;
      for (var i = 0; i < lines[k].length; i++) {
        final v = lines[k][i];
        if (v == null || v.isNaN || v.isInfinite) {
          pen = false;
          continue;
        }
        final o = Offset(xAt(i), yAt(v));
        if (pen) {
          path.lineTo(o.dx, o.dy);
        } else {
          path.moveTo(o.dx, o.dy);
          pen = true;
        }
      }
      canvas.drawPath(path, p);
    }

    final s = sel;
    if (s != null && s >= 0 && s < n) {
      final x = xAt(s);
      canvas.drawLine(
          Offset(x, top),
          Offset(x, top + h),
          Paint()
            ..color = textColor
            ..strokeWidth = 0.8);
      for (var k = 0; k < lines.length; k++) {
        if (s < lines[k].length && lines[k][s] != null) {
          canvas.drawCircle(Offset(x, yAt(lines[k][s]!)), 3.5,
              Paint()..color = colors[k % colors.length]);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _LinesPainter old) =>
      old.lines != lines || old.sel != sel || old.pct != pct;
}
