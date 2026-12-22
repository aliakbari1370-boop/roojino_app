import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/rcard.dart';
import '../../../core/utils/fa_date.dart';
import '../../../core/utils/price_format.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/offline_banner.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../auth/presentation/login_page.dart';
import '../../social/presentation/analysis_detail_v2_page.dart';
import '../data/account_models.dart';
import '../data/account_repository.dart';
import 'account_providers.dart';
import 'analysis_editor_page.dart';

class MyAnalysesPage extends ConsumerWidget {
  const MyAnalysesPage({super.key});

  String _vis(String v) {
    switch (v) {
      case 'paid':
        return 'پولی';
      case 'members':
        return 'اعضا';
      case 'draft':
        return 'پیش‌نویس';
      default:
        return 'عمومی';
    }
  }

  Future<void> _edit(BuildContext context, WidgetRef ref, int? id) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => AnalysisEditorPage(analysisId: id)));
    ref.invalidate(myAnalysesProvider);
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, MyAnalysis a) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف تحلیل'),
        content: Text('«${a.title}» حذف شود؟ این کار برگشت‌ناپذیر است.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('انصراف')),
          FilledButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('حذف')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(accountRepositoryProvider).delete(a.id);
      ref.invalidate(myAnalysesProvider);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(ApiException.from(e).message)));
      }
    }
  }

  Widget _tile(BuildContext context, WidgetRef ref, MyAnalysis a, {required bool mine}) {
    final p = context.pal;
    final pending = a.approval == 'pending';
    return RCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      onTap: () {
        if (mine) {
          _edit(context, ref, a.id);
        } else {
          Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => AnalysisDetailV2Page(id: a.id, title: a.title)));
        }
      },
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
              child: Text(a.title,
                  style: AppText.bold(AppText.body, color: p.text))),
          if (mine)
            PopupMenuButton<String>(
              onSelected: (v) {
                if (v == 'view') {
                  Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (_) => AnalysisDetailV2Page(id: a.id, title: a.title)));
                } else if (v == 'del') {
                  _delete(context, ref, a);
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'view', child: Text('مشاهده')),
                PopupMenuItem(value: 'del', child: Text('حذف')),
              ],
            ),
        ]),
        const SizedBox(height: 4),
        Wrap(spacing: 8, children: [
          _chip(_vis(a.visibility), AppColors.gold),
          if (a.visibility == 'paid') _chip('${PriceFormat.format(a.price)} تومان', AppColors.up),
          if (pending) _chip('در انتظار تأیید', AppColors.gold),
          if (a.approval == 'rejected') _chip('رد شده', AppColors.down),
        ]),
        const SizedBox(height: 6),
        Text(
          [
            if (!mine && a.author.isNotEmpty) a.author,
            if (mine) 'بازدید ${PriceFormat.toFa('${a.views}')}',
            if (mine && a.visibility == 'paid') 'فروش ${PriceFormat.toFa('${a.sales}')}',
            FaDate.fromIso(a.updatedAtIso),
          ].join(' • '),
          style: AppText.style(AppText.caption, color: p.subtext),
        ),
        if (a.rejectReason.isNotEmpty)
          Text('دلیل: ${a.rejectReason}',
              style: AppText.style(AppText.caption, color: AppColors.down)),
      ]),
    );
  }

  Widget _chip(String t, Color c) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
            color: c.withOpacity(0.15), borderRadius: BorderRadius.circular(10)),
        child: Text(t, style: TextStyle(fontSize: AppText.caption, color: c)),
      );

  Widget _list(BuildContext context, WidgetRef ref, List<MyAnalysis> l, String empty,
      {required bool mine}) {
    return RefreshIndicator(
      color: AppColors.gold,
      onRefresh: () async {
        ref.invalidate(myAnalysesProvider);
        try {
          await ref.read(myAnalysesProvider.future);
        } catch (_) {}
      },
      child: l.isEmpty
          ? EmptyMessage(empty)
          : ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(12),
              itemCount: l.length,
              itemBuilder: (_, i) => _tile(context, ref, l[i], mine: mine),
            ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final token = ref.watch(tokenProvider);
    if (token == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('تحلیل‌های من')),
        body: EmptyState('برای دیدن تحلیل‌هایتان وارد شوید.',
            icon: Icons.edit_note_outlined,
            actionLabel: 'ورود',
            onAction: () => Navigator.of(context)
                .push(MaterialPageRoute<bool>(builder: (_) => const LoginPage()))),
      );
    }
    final st = ref.watch(myAnalysesProvider);
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('تحلیل‌های من'),
          bottom: const TabBar(
            indicatorColor: AppColors.gold,
            tabs: [Tab(text: 'من'), Tab(text: 'ذخیره‌شده'), Tab(text: 'خریداری‌شده')],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: AppColors.gold,
          foregroundColor: AppColors.darkBg,
          onPressed: () => _edit(context, ref, null),
          icon: const Icon(Icons.add),
          label: const Text('تحلیل جدید'),
        ),
        body: st.when(
          loading: () => const DotsLoader(),
          error: (e, _) => ErrorRetry(
            message: ApiException.from(e).message,
            onRetry: () => ref.invalidate(myAnalysesProvider),
          ),
          data: (res) => Column(children: [
            if (res.cached) OfflineBanner(savedAt: res.savedAt),
            Expanded(
              child: TabBarView(children: [
                _list(context, ref, res.data.mine, 'هنوز تحلیلی ننوشته‌اید.', mine: true),
                _list(context, ref, res.data.saved, 'تحلیل ذخیره‌شده‌ای ندارید.', mine: false),
                _list(context, ref, res.data.bought, 'هنوز تحلیلی نخریده‌اید.', mine: false),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
