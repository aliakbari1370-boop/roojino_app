import 'package:flutter/material.dart';
import '../../../core/widgets/offline_banner.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/rcard.dart';
import '../../../core/utils/fa_date.dart';
import '../../../core/utils/price_format.dart';
import '../../../core/widgets/common_widgets.dart';
import '../data/calendar_repository.dart';
import 'calendar_providers.dart';

Color impColor(int imp) =>
    imp >= 3 ? AppColors.down : (imp == 2 ? AppColors.gold : AppColors.lightSub);

String impLabel(int imp) =>
    imp >= 3 ? 'مهم' : (imp == 2 ? 'متوسط' : 'کم‌اهمیت');

class CalendarPage extends ConsumerWidget {
  const CalendarPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.watch(calendarProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('تقویم اقتصادی')),
      body: c.when(
        loading: () => const SkeletonList(count: 7, height: 64),
        error: (e, _) => ErrorRetry(
          message: ApiException.from(e).message,
          onRetry: () => ref.invalidate(calendarProvider),
        ),
        data: (res) {
          // امروز و آینده (صعودی) اول، سپس گذشته (نزولی).
          final today = DateTime.now().toIso8601String().substring(0, 10);
          final groups = <String, List<CalEvent>>{};
          for (final e in res.events) {
            groups.putIfAbsent(e.day, () => []).add(e);
          }
          final days = groups.keys.toList()..sort();
          final upcoming = days.where((d) => d.compareTo(today) >= 0).toList();
          final past = days.where((d) => d.compareTo(today) < 0).toList().reversed;
          final ordered = [...upcoming, ...past];
          return Column(children: [
            if (res.isCached) OfflineBanner(savedAt: res.savedAt),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.gold,
                onRefresh: () async {
                  ref.invalidate(calendarProvider);
                  try {
                    await ref.read(calendarProvider.future);
                  } catch (_) {}
                },
                child: ordered.isEmpty
                    ? const EmptyMessage('رویدادی برای نمایش نیست.')
                    : ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(12),
                        children: [
                          for (final d in ordered) ...[
                            Padding(
                              padding: const EdgeInsets.fromLTRB(4, 12, 4, 6),
                              child: Text(
                                (d == today ? 'امروز • ' : '') +
                                    FaDate.fromDay(d),
                                style: AppText.bold(AppText.body, color: AppColors.gold),
                              ),
                            ),
                            for (final e in groups[d]!) _EventRow(e: e),
                          ],
                        ],
                      ),
              ),
            ),
          ]);
        },
      ),
    );
  }
}

class _EventRow extends StatelessWidget {
  const _EventRow({required this.e});
  final CalEvent e;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final col = impColor(e.imp);
    final title = e.fa.isNotEmpty ? e.fa : e.en;
    return RCard(
      margin: const EdgeInsets.only(bottom: 8),
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppTheme.radius),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            border: BorderDirectional(start: BorderSide(color: col, width: 4)),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                child: Text(title,
                    style: AppText.bold(AppText.body, color: p.text, height: 1.7)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: col.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(impLabel(e.imp),
                    style: AppText.style(AppText.caption, color: col)),
              ),
            ]),
            const SizedBox(height: 6),
            Row(children: [
              if (e.time.isNotEmpty) ...[
                Icon(Icons.schedule, size: 14, color: p.subtext),
                const SizedBox(width: 4),
                Text(PriceFormat.toFa(e.time),
                    style: AppText.style(AppText.small, color: p.subtext)),
                const SizedBox(width: 12),
              ],
              if (e.cc.isNotEmpty)
                Text(e.cc, style: AppText.style(AppText.small, color: p.subtext)),
            ]),
            if (e.fc.isNotEmpty || e.pv.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  [
                    if (e.fc.isNotEmpty) 'پیش‌بینی: ${PriceFormat.toFa(e.fc)}',
                    if (e.pv.isNotEmpty) 'قبلی: ${PriceFormat.toFa(e.pv)}',
                  ].join('   '),
                  style: AppText.style(AppText.caption, color: p.subtext),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}
