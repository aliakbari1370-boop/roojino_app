import 'package:flutter/material.dart';
import '../../../core/widgets/offline_banner.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/analysis_media.dart';
import '../../../core/widgets/rcard.dart';
import '../../../core/utils/fa_date.dart';
import '../../../core/utils/price_format.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../social/presentation/analysis_detail_v2_page.dart';
import '../data/news_repository.dart';
import 'news_providers.dart';

class AnalysesPage extends ConsumerStatefulWidget {
  const AnalysesPage({super.key});

  @override
  ConsumerState<AnalysesPage> createState() => _AnalysesPageState();
}

class _AnalysesPageState extends ConsumerState<AnalysesPage> {
  static const int _first = 6;
  static const int _step = 3;
  int _visible = _first;
  final List<AnalysisItem> _extra = <AnalysisItem>[];
  int _page = 1;
  bool _exhausted = false;
  bool _loading = false;

  Future<void> _more(List<AnalysisItem> base) async {
    if (_loading) return;
    final want = _visible + _step;
    setState(() {
      _visible = want;
      _loading = true;
    });
    try {
      while (!_exhausted && base.length + _extra.length < want) {
        final next = await ref
            .read(analysisRepositoryProvider)
            .fetchAnalysesPage(_page + 1);
        if (next.isEmpty) {
          _exhausted = true;
        } else {
          _page += 1;
          _extra.addAll(next);
        }
      }
    } catch (_) {
      _exhausted = true;
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final a = ref.watch(analysesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('تحلیل‌ها')),
      body: a.when(
        loading: () => const SkeletonList(),
        error: (e, _) => ErrorRetry(
          message: ApiException.from(e).message,
          onRetry: () => ref.invalidate(analysesProvider),
        ),
        data: (res) => Column(children: [
          if (res.isCached) OfflineBanner(savedAt: res.savedAt),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.gold,
              onRefresh: () async {
                setState(() {
                  _visible = _first;
                  _extra.clear();
                  _page = 1;
                  _exhausted = false;
                });
                ref.invalidate(analysesProvider);
                try {
                  await ref.read(analysesProvider.future);
                } catch (_) {}
              },
              child: res.items.isEmpty
                  ? const EmptyMessage('هنوز تحلیلی منتشر نشده است.')
                  : _list(context, res.items),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _list(BuildContext context, List<AnalysisItem> base) {
    final all = <AnalysisItem>[...base, ..._extra];
    final shown = all.length < _visible ? all.length : _visible;
    final canMore = all.length > shown || (!_exhausted && all.length >= _first);
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(12),
      itemCount: shown + (canMore ? 1 : 0),
      itemBuilder: (_, i) {
        if (i < shown) return _tile(context, all[i]);
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Center(
            child: _loading
                ? const SizedBox(
                    width: 26,
                    height: 26,
                    child: CircularProgressIndicator(
                        strokeWidth: 2.5, color: AppColors.gold))
                : OutlinedButton.icon(
                    onPressed: () => _more(base),
                    icon: const Icon(Icons.expand_more_rounded),
                    label: const Text('تحلیل بیشتر'),
                  ),
          ),
        );
      },
    );
  }

  Widget _tile(BuildContext context, AnalysisItem a) {
    final p = context.pal;
    return RCard(
      margin: const EdgeInsets.only(bottom: 10),
      onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => AnalysisDetailPage(item: a))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (a.media.isNotEmpty) ...[
          AnalysisCover(media: a.media),
          const SizedBox(height: 10),
        ],
        Row(children: [
          Expanded(
            child: Text(a.title,
                style: AppText.bold(AppText.bodyL, color: p.text, height: 1.7)),
          ),
          if (a.locked)
            const Icon(Icons.lock_outline, size: 18, color: AppColors.gold),
        ]),
        if (a.teaser.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(a.teaser,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppText.style(AppText.small, color: p.subtext, height: 1.7)),
        ],
        const SizedBox(height: 8),
        Row(children: [
          Icon(Icons.person_outline, size: 15, color: p.subtext),
          const SizedBox(width: 4),
          Flexible(
            child: Text(a.userName,
                overflow: TextOverflow.ellipsis,
                style: AppText.style(AppText.small, color: p.text)),
          ),
          const SizedBox(width: 12),
          const Icon(Icons.favorite_border, size: 15, color: AppColors.down),
          const SizedBox(width: 4),
          Text(PriceFormat.toFa('${a.likesCount}'),
              style: AppText.style(AppText.small, color: p.text)),
          const Spacer(),
          Text(FaDate.fromIso(a.updatedAtIso),
              style: AppText.style(AppText.caption, color: p.subtext)),
        ]),
      ]),
    );
  }
}

/// صفحه‌ی تحلیل: نسخه‌ی کامل اجتماعی (لایک، کامنت، امتیاز، خرید).
class AnalysisDetailPage extends StatelessWidget {
  const AnalysisDetailPage({super.key, required this.item});
  final AnalysisItem item;

  @override
  Widget build(BuildContext context) =>
      AnalysisDetailV2Page(id: item.id, title: item.title);
}
