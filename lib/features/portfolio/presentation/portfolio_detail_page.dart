import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/price_format.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/offline_banner.dart';
import '../../../core/widgets/rcard.dart';
import '../../assistant/presentation/assistant_page.dart';
import '../../social/presentation/auth_gate.dart';
import '../data/portfolio_assistant.dart';
import '../data/portfolio_models.dart';
import '../data/portfolio_repository.dart';
import 'goals_card.dart';
import 'pf_widgets.dart';
import 'portfolio_charts.dart';
import 'portfolio_extra_providers.dart';
import 'portfolio_providers.dart';
import 'report_page.dart';
import 'tx_sheet.dart';

class PortfolioDetailPage extends ConsumerWidget {
  const PortfolioDetailPage({super.key, required this.id, required this.name});
  final int id;
  final String name;

  void _refresh(WidgetRef ref) {
    ref.invalidate(pfDetailProvider(id));
    ref.invalidate(pfPerfProvider(id));
    ref.invalidate(pfGoalsProvider(id));
    ref.invalidate(pfListProvider);
  }

  Future<void> _add(BuildContext context, WidgetRef ref, PortfolioDetail d, [Holding? h]) async {
    final ok = await showTxSheet(context, id, d.holdings, initial: h);
    if (ok) _refresh(ref);
  }

  Future<void> _del(BuildContext context, WidgetRef ref, PfTx t) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف تراکنش'),
        content: const Text('این تراکنش حذف شود؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حذف')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(portfolioRepositoryProvider).delTx(id, t.id);
      _refresh(ref);
    } catch (e) {
      if (context.mounted) showMsg(context, ApiException.from(e).message);
    }
  }

  Color _pnl(double v) => v >= 0 ? AppColors.up : AppColors.down;

  Widget _holdingCard(BuildContext context, WidgetRef ref, PortfolioDetail d, Holding h, int i) {
    final p = context.pal;
    final color = kPieColors[i % kPieColors.length];
    final total = d.totals.currentValue;
    final up = h.unrealized >= 0;
    return RCard(
      margin: const EdgeInsets.only(bottom: 8),
      onTap: () => _add(context, ref, d, h),
      child: Column(children: [
        Row(children: [
          Container(
              width: 6,
              height: 38,
              decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4))),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(h.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.bold(AppText.body, color: p.text)),
              Text('${fmtQty(h.netQty)} واحد • میانگین خرید ${PriceFormat.format(h.avgBuy)}',
                  style: AppText.style(AppText.caption, color: p.subtext)),
            ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(PriceFormat.format(h.currentValue),
                style: AppText.bold(AppText.body, color: p.text)),
            const SizedBox(height: 2),
            Text('${up ? 'سود' : 'زیان'} ${PriceFormat.format(h.unrealized.abs())}',
                style: AppText.bold(AppText.caption, color: up ? AppColors.up : AppColors.down)),
          ]),
          const SizedBox(width: 6),
          PfPill(h.pct),
        ]),
        const SizedBox(height: 8),
        PfShareBar(fraction: total > 0 ? h.currentValue / total : 0, color: color),
      ]),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.pal;
    final async = ref.watch(pfDetailProvider(id));
    final d = async.valueOrNull?.data;
    return Scaffold(
      appBar: AppBar(title: Text(d?.name ?? name), actions: [
        if (d != null)
          IconButton(
            icon: const Icon(Icons.share_outlined),
            onPressed: () => Share.share(
                'سرمایه‌ی من (سبد «${d.name}») در روژینو\nارزش: ${PriceFormat.format(d.totals.currentValue)} تومان\nسود/زیان: ${PriceFormat.percent(d.totals.pct)}'),
          ),
        IconButton(icon: const Icon(Icons.refresh), onPressed: () => _refresh(ref)),
      ]),
      floatingActionButton: d == null
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _add(context, ref, d),
              icon: const Icon(Icons.add),
              label: const Text('خرید / فروش')),
      body: async.when(
        loading: () => const SkeletonList(count: 4, height: 110),
        error: (e, _) => ErrorRetry(
            message: ApiException.from(e).message, onRetry: () => _refresh(ref)),
        data: (r) {
          final t = r.data.totals;
          return RefreshIndicator(
            onRefresh: () async => _refresh(ref),
            child: ListView(padding: const EdgeInsets.fromLTRB(12, 8, 12, 96), children: [
              if (r.isCached) OfflineBanner(savedAt: r.savedAt),
              PfHero(
                label: 'ارزش امروز این سبد',
                value: t.currentValue,
                pnl: t.unrealized,
                pct: t.pct,
                stats: [
                  PfStat('اصل سرمایه', PriceFormat.format(t.invested)),
                  PfStat('سود فروش‌ها', PriceFormat.format(t.realized)),
                  PfStat('جمع کل', PriceFormat.format(t.totalPnl)),
                ],
              ),
              const SizedBox(height: 12),
              Row(children: [
                PfAction(
                    icon: Icons.swap_vert_circle_outlined,
                    label: 'خرید / فروش',
                    onTap: () => _add(context, ref, r.data)),
                PfAction(
                    icon: Icons.analytics_outlined,
                    label: 'گزارش کامل',
                    onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                        builder: (_) => PortfolioReportPage(id: id, name: r.data.name)))),
                PfAction(
                    icon: Icons.chat_bubble_outline,
                    label: 'از دستیار بپرس',
                    onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                        builder: (_) => AssistantPage(
                            initialQuestion: portfolioQuestionFor(r.data.name))))),
              ]),
              const PfTitle('پول شما کجا خوابیده؟', hint: 'سهم هر دسته از ارزش کل سبد'),
              RCard(
                child: t.groups.isEmpty
                    ? const SizedBox(height: 110, child: EmptyState('هنوز دارایی‌ای ثبت نشده است.', icon: Icons.pie_chart_outline))
                    : Row(children: [
                        SizedBox(
                          width: 130,
                          height: 130,
                          child: Stack(alignment: Alignment.center, children: [
                            CustomPaint(
                                size: const Size(130, 130),
                                painter: PiePainter([for (final g in t.groups) g.value], p.card)),
                            Column(mainAxisSize: MainAxisSize.min, children: [
                              Text(PriceFormat.toFa('${t.groups.length}'),
                                  style: AppText.bold(AppText.h2, color: p.text)),
                              Text('دسته',
                                  style: AppText.style(AppText.caption, color: p.subtext)),
                            ]),
                          ]),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(children: [
                            for (var i = 0; i < t.groups.length; i++)
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 3),
                                child: Row(children: [
                                  Container(
                                      width: 10,
                                      height: 10,
                                      decoration: BoxDecoration(
                                          color: kPieColors[i % kPieColors.length],
                                          shape: BoxShape.circle)),
                                  const SizedBox(width: 8),
                                  Expanded(
                                      child: Text(t.groups[i].label,
                                          style: AppText.style(AppText.small, color: p.text))),
                                  Text(
                                      PriceFormat.format(
                                          t.currentValue > 0 ? t.groups[i].value / t.currentValue * 100 : 0,
                                          decimals: 1) +
                                          '٪',
                                      style: AppText.style(AppText.small, color: p.subtext)),
                                ]),
                              ),
                          ]),
                        ),
                      ]),
              ),
              const SizedBox(height: 12),
              GoalsCard(pid: id),
              const PfTitle('مقایسه با دلار و طلا', hint: 'اگر همان پول را در دلار یا طلای ۱۸ نگه می‌داشتید'),
              RCard(
                child: ref.watch(pfPerfProvider(id)).when(
                      loading: () => const SizedBox(height: 150, child: Center(child: CircularProgressIndicator())),
                      error: (_, __) => const SizedBox(height: 80, child: EmptyState('نمودار در دسترس نیست.')),
                      data: (pd) => !pd.ok
                          ? const SizedBox(height: 90, child: EmptyState('برای نمودار، داده‌ی کافی وجود ندارد.', icon: Icons.show_chart))
                          : Column(children: [
                              SizedBox(
                                  height: 150,
                                  width: double.infinity,
                                  child: CustomPaint(painter: PerfPainter(pd.series, p.border))),
                              const SizedBox(height: 8),
                              Wrap(spacing: 14, children: [
                                for (var i = 0; i < pd.series.length; i++)
                                  Row(mainAxisSize: MainAxisSize.min, children: [
                                    Container(
                                        width: 10,
                                        height: 10,
                                        decoration: BoxDecoration(
                                            color: kPerfColors[i % kPerfColors.length],
                                            shape: BoxShape.circle)),
                                    const SizedBox(width: 5),
                                    Text(
                                        '${pd.series[i].label} ${PriceFormat.percent(pd.series[i].values.last - 100)}',
                                        style: AppText.style(AppText.caption, color: p.subtext)),
                                  ]),
                              ]),
                            ]),
                    ),
              ),
              const PfTitle('دارایی‌های این سبد', hint: 'برای خرید یا فروش بیشتر روی هر دارایی بزنید'),
              if (r.data.holdings.isEmpty)
                const SizedBox(height: 120, child: EmptyState('دارایی‌ای در این سبد نیست. با «خرید / فروش» شروع کنید.'))
              else
                for (var hi = 0; hi < r.data.holdings.length; hi++)
                  _holdingCard(context, ref, r.data, r.data.holdings[hi], hi),
              const PfTitle('سابقه‌ی خرید و فروش'),
              if (r.data.txs.isEmpty)
                const SizedBox(height: 100, child: EmptyState('هنوز تراکنشی ثبت نشده است.'))
              else
                for (final x in r.data.txs)
                  RCard(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
                    child: Row(children: [
                      Icon(x.isBuy ? Icons.arrow_downward : Icons.arrow_upward,
                          color: x.isBuy ? AppColors.up : AppColors.down),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${x.isBuy ? 'خرید' : 'فروش'} ${x.name}',
                              style: AppText.bold(AppText.body, color: p.text)),
                          Text(
                              '${fmtQty(x.qty)} × ${PriceFormat.format(x.price)} • ${PriceFormat.toFa(x.txAtFa)}',
                              style: AppText.style(AppText.caption, color: p.subtext)),
                        ]),
                      ),
                      IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => _del(context, ref, x)),
                    ]),
                  ),
            ]),
          );
        },
      ),
    );
  }
}
