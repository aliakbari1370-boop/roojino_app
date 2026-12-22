import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/price_format.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/rcard.dart';
import '../../../core/widgets/section_header.dart';
import '../data/community_models.dart';
import 'community_providers.dart';
import 'community_widgets.dart';

/// رتبه‌بندی ۵۰ تحلیل‌گر برتر؛ امتیاز با همان فرمول وب.
class AnalystsPage extends ConsumerStatefulWidget {
  const AnalystsPage({super.key});

  @override
  ConsumerState<AnalystsPage> createState() => _AnalystsPageState();
}

class _AnalystsPageState extends ConsumerState<AnalystsPage> {
  String _g = '';

  static const _labels = <String, String>{
    'gold': 'طلا',
    'currency': 'ارز',
    'crypto': 'کریپتو',
    'coin': 'سکه',
    'union': 'اتحادیه',
    'bourse': 'بورس',
    'world': 'جهانی',
    'global': 'جهانی',
    'fund': 'صندوق',
    'funds': 'صندوق',
  };

  Widget _stat(IconData i, int? v, Color c) {
    final p = context.pal;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 12),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(i, size: 14, color: c),
        const SizedBox(width: 3),
        Text(PriceFormat.format(v ?? 0), style: AppText.style(AppText.small, color: p.subtext)),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final res = ref.watch(analystsProvider(_g));
    return Scaffold(
      appBar: AppBar(title: const Text('رتبه‌ی تحلیل‌گران')),
      body: res.when(
        loading: () => const SkeletonList(),
        error: (e, _) => ErrorRetry(
          message: ApiException.from(e).message,
          onRetry: () => ref.invalidate(analystsProvider(_g)),
        ),
        data: (r) => RefreshIndicator(
          color: AppColors.gold,
          onRefresh: () async {
            ref.invalidate(analystsProvider(_g));
            try {
              await ref.read(analystsProvider(_g).future);
            } catch (_) {}
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(12),
            children: [
              if (r.groups.isNotEmpty)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(children: [
                    for (final g in ['', ...r.groups])
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 6),
                        child: ChoiceChip(
                          label: Text(g.isEmpty ? 'همه' : (_labels[g] ?? g)),
                          selected: _g == g,
                          showCheckmark: false,
                          selectedColor: AppColors.gold,
                          labelStyle: TextStyle(color: _g == g ? AppColors.darkBg : null),
                          onSelected: (_) => setState(() => _g = g),
                        ),
                      ),
                  ]),
                ),
              const SectionHeader(
                  title: 'برترین تحلیل‌گران', padding: EdgeInsets.fromLTRB(4, 14, 4, 8)),
              if (r.rows.isEmpty)
                const SizedBox(
                    height: 260,
                    child: EmptyState('هنوز تحلیل‌گری در این گروه رتبه ندارد.',
                        icon: Icons.emoji_events_outlined)),
              for (var i = 0; i < r.rows.length; i++)
                _row(p, i, r.rows[i]),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(AppPalette p, int i, CommunityAuthor a) {
    return RCard(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      highlight: i < 3,
      onTap: () => openProfile(context, a.handle),
      child: Row(children: [
        SizedBox(
          width: 30,
          child: Text(PriceFormat.toFa('${i + 1}'),
              textAlign: TextAlign.center,
              style: AppText.bold(AppText.bodyL, color: i < 3 ? AppColors.gold : p.subtext)),
        ),
        AuthorAvatar(author: a),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            AuthorName(author: a),
            const SizedBox(height: 4),
            Row(children: [
              _stat(Icons.insights_outlined, a.n, AppColors.gold),
              _stat(Icons.people_outline, a.f, AppColors.up),
              _stat(Icons.favorite_border, a.l, AppColors.down),
            ]),
          ]),
        ),
        Column(children: [
          Text(PriceFormat.toFa((a.score ?? 0).toStringAsFixed(1)),
              style: AppText.bold(AppText.title, color: AppColors.gold)),
          Text('امتیاز', style: AppText.style(AppText.caption, color: p.subtext)),
        ]),
      ]),
    );
  }
}
