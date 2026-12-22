import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/price_format.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/offline_banner.dart';
import '../../../core/widgets/price_row.dart';
import '../../../core/widgets/rcard.dart';
import '../../../core/widgets/section_header.dart';
import '../../social/presentation/auth_gate.dart';
import '../data/portfolio_extra_models.dart';
import '../data/portfolio_extra_repository.dart';
import 'portfolio_charts.dart';
import 'portfolio_extra_providers.dart';
import 'portfolio_providers.dart';

const List<(String, String)> _ranges = [
  ('1m', 'یک ماه'),
  ('3m', 'سه ماه'),
  ('1y', 'یک سال'),
  ('all', 'همه'),
];

/// گزارش عملکرد سبد: منحنی ارزش در برابر دلار و طلای ۱۸، جدول ماهانه و خروجی CSV.
class PortfolioReportPage extends ConsumerStatefulWidget {
  const PortfolioReportPage({super.key, required this.id, required this.name});
  final int id;
  final String name;

  @override
  ConsumerState<PortfolioReportPage> createState() => _PortfolioReportPageState();
}

class _PortfolioReportPageState extends ConsumerState<PortfolioReportPage> {
  String _range = '3m';
  bool _exporting = false;

  Future<void> _export() async {
    setState(() => _exporting = true);
    try {
      final csv = await ref.read(portfolioExtraRepositoryProvider).exportCsv(widget.id);
      if (csv.trim().isEmpty) {
        if (mounted) showMsg(context, 'تراکنشی برای خروجی وجود ندارد.');
      } else {
        await Share.share(csv, subject: 'portfolio-${widget.id}.csv');
      }
    } catch (e) {
      if (mounted) showMsg(context, ApiException.from(e).message);
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final key = (widget.id, _range);
    final async = ref.watch(pfReportProvider(key));
    return Scaffold(
      appBar: AppBar(
        title: Text('گزارش ${widget.name}'),
        actions: [
          IconButton(
            tooltip: 'اشتراک CSV',
            icon: _exporting
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.ios_share),
            onPressed: _exporting ? null : _export,
          ),
        ],
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          child: Wrap(spacing: 8, children: [
            for (final r in _ranges)
              ChoiceChip(
                label: Text(r.$2),
                selected: _range == r.$1,
                onSelected: (_) => setState(() => _range = r.$1),
              ),
          ]),
        ),
        Expanded(
          child: async.when(
            loading: () => const SkeletonList(count: 3, height: 130),
            error: (e, _) => ErrorRetry(
                message: ApiException.from(e).message,
                onRetry: () => ref.invalidate(pfReportProvider(key))),
            data: (r) => RefreshIndicator(
              onRefresh: () async => ref.invalidate(pfReportProvider(key)),
              child: _body(context, p, r),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _body(BuildContext context, dynamic p, PfReportResult res) {
    final d = res.data;
    final up = d.pnl >= 0;
    final c = up ? AppColors.up : AppColors.down;
    return ListView(padding: const EdgeInsets.fromLTRB(12, 8, 12, 24), children: [
      if (res.isCached) OfflineBanner(savedAt: res.savedAt),
      RCard(
        highlight: true,
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('سود/زیان بازه', style: AppText.style(AppText.small, color: p.subtext)),
          const SizedBox(height: 4),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: Text('${PriceFormat.format(d.pnl)} تومان',
                key: ValueKey<double>(d.pnl), style: AppText.bold(AppText.h1, color: c)),
          ),
          const SizedBox(height: 6),
          Row(children: [PercentBadge(d.pct), const SizedBox(width: 8),
            Text('سود تحقق‌یافته: ${PriceFormat.format(d.realized)}',
                style: AppText.style(AppText.caption, color: p.subtext))]),
          const SizedBox(height: 10),
          Text(d.summaryFa, style: AppText.style(AppText.body, color: p.text, height: 1.9)),
        ]),
      ),
      const SectionHeader(title: 'ارزش سبد در برابر دلار و طلای ۱۸'),
      RCard(
        child: !d.hasCurve
            ? const SizedBox(height: 100, child: EmptyState('برای نمودار، داده‌ی کافی وجود ندارد.', icon: Icons.show_chart))
            : Column(children: [
                SizedBox(
                  height: 180,
                  width: double.infinity,
                  child: CustomPaint(
                    painter: PerfPainter([
                      PerfSeries('pf', 'سبد', [for (final x in d.curve) x.value]),
                      if (d.usd.length == d.curve.length) PerfSeries('usd', 'دلار', d.usd),
                      if (d.gold.length == d.curve.length) PerfSeries('gold', 'طلای ۱۸', d.gold),
                    ], p.border as Color),
                  ),
                ),
                const SizedBox(height: 8),
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text(PriceFormat.toFa(d.startDate), style: AppText.style(AppText.tiny, color: p.subtext)),
                  Text(PriceFormat.toFa(d.endDate), style: AppText.style(AppText.tiny, color: p.subtext)),
                ]),
                const SizedBox(height: 6),
                Wrap(spacing: 14, children: [
                  _dot(p, kPerfColors[0], 'سبد'),
                  _dot(p, kPerfColors[1], 'دلار'),
                  _dot(p, kPerfColors[2], 'طلای ۱۸'),
                ]),
              ]),
      ),
      const SectionHeader(title: 'عملکرد ماهانه'),
      RCard(
        child: d.monthly.isEmpty
            ? const SizedBox(height: 70, child: EmptyState('داده‌ای برای جدول ماهانه نیست.'))
            : Column(children: [
                for (final m in d.monthly)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(children: [
                      Expanded(child: Text(PriceFormat.toFa(m.label), style: AppText.style(AppText.body, color: p.text))),
                      Text(PriceFormat.format(m.value), style: AppText.style(AppText.small, color: p.subtext)),
                      const SizedBox(width: 12),
                      SizedBox(
                        width: 90,
                        child: Text(PriceFormat.format(m.pnl),
                            textAlign: TextAlign.left,
                            style: AppText.bold(AppText.small, color: m.pnl >= 0 ? AppColors.up : AppColors.down)),
                      ),
                    ]),
                  ),
              ]),
      ),
      const SectionHeader(title: 'بهترین و بدترین دارایی'),
      if (d.byAsset.isEmpty)
        const SizedBox(height: 70, child: EmptyState('هنوز دارایی‌ای برای مقایسه نیست.'))
      else ...[
        _assetCard(p, 'بهترین', d.byAsset.first),
        if (d.byAsset.length > 1) _assetCard(p, 'بدترین', d.byAsset.last),
      ],
    ]);
  }

  Widget _dot(dynamic p, Color c, String t) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
        const SizedBox(width: 5),
        Text(t, style: AppText.style(AppText.caption, color: p.subtext)),
      ]);

  Widget _assetCard(dynamic p, String tag, PfAssetPnl a) => RCard(
        margin: const EdgeInsets.only(bottom: 8),
        child: Row(children: [
          Icon(a.pnl >= 0 ? Icons.trending_up : Icons.trending_down,
              color: a.pnl >= 0 ? AppColors.up : AppColors.down),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('$tag: ${a.name}', style: AppText.bold(AppText.body, color: p.text)),
              Text('${PriceFormat.format(a.pnl)} تومان',
                  style: AppText.style(AppText.caption, color: p.subtext)),
            ]),
          ),
          PercentBadge(a.pct),
        ]),
      );
}
