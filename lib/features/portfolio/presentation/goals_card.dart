import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/price_format.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/rcard.dart';
import '../../social/presentation/auth_gate.dart';
import '../data/portfolio_extra_models.dart';
import '../data/portfolio_extra_repository.dart';
import 'goal_sheet.dart';
import 'portfolio_extra_providers.dart';

/// کارت اهداف سبد با نوار پیشرفت.
class GoalsCard extends ConsumerWidget {
  const GoalsCard({super.key, required this.pid});
  final int pid;

  Future<void> _delete(BuildContext context, WidgetRef ref, PfGoal g) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف هدف'),
        content: Text('هدف «${g.title}» حذف شود؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حذف')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(portfolioExtraRepositoryProvider).deleteGoal(pid, g.id);
      ref.invalidate(pfGoalsProvider(pid));
    } catch (e) {
      if (context.mounted) showMsg(context, ApiException.from(e).message);
    }
  }

  Future<void> _edit(BuildContext context, WidgetRef ref, [PfGoal? g]) async {
    final ok = await showGoalSheet(context, pid, goal: g);
    if (ok) ref.invalidate(pfGoalsProvider(pid));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.pal;
    final async = ref.watch(pfGoalsProvider(pid));
    return RCard(
      padding: const EdgeInsets.all(12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          const Icon(Icons.flag_outlined, color: AppColors.gold),
          const SizedBox(width: 8),
          Expanded(child: Text('اهداف مالی', style: AppText.bold(AppText.bodyL, color: p.text))),
          TextButton.icon(
              onPressed: () => _edit(context, ref),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('هدف جدید')),
        ]),
        async.when(
          loading: () => const Padding(
              padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator())),
          error: (e, _) => ErrorRetry(
              message: ApiException.from(e).message,
              onRetry: () => ref.invalidate(pfGoalsProvider(pid))),
          data: (r) {
            if (r.items.isEmpty) {
              return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: EmptyState('هنوز هدفی تعریف نکرده‌اید.', icon: Icons.flag_outlined));
            }
            return Column(children: [
              if (r.isCached)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text('آفلاین - نمایش کش',
                      style: AppText.style(AppText.caption, color: p.subtext)),
                ),
              for (final g in r.items) _GoalTile(
                  goal: g,
                  onEdit: () => _edit(context, ref, g),
                  onDelete: () => _delete(context, ref, g)),
            ]);
          },
        ),
      ]),
    );
  }
}

class _GoalTile extends StatelessWidget {
  const _GoalTile({required this.goal, required this.onEdit, required this.onDelete});
  final PfGoal goal;
  final VoidCallback onEdit, onDelete;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final done = goal.pct >= 100;
    final color = done ? AppColors.up : AppColors.gold;
    final frac = (goal.pct / 100).clamp(0.0, 1.0).toDouble();
    String? left;
    if (goal.daysLeft != null) {
      left = goal.daysLeft! < 0
          ? 'موعد گذشته'
          : '${PriceFormat.toFa('${goal.daysLeft}')} روز مانده';
    }
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(goal.title, style: AppText.bold(AppText.body, color: p.text))),
          if (done)
            Container(
              margin: const EdgeInsetsDirectional.only(end: 6),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.gold.withOpacity(0.16),
                border: Border.all(color: AppColors.gold),
                borderRadius: BorderRadius.circular(AppTheme.radius),
              ),
              child: Text('رسیده ✅',
                  style: AppText.bold(AppText.small, color: AppColors.gold)),
            ),
          Text('${PriceFormat.format(goal.pct, decimals: 1)}٪',
              style: AppText.bold(AppText.body, color: color)),
          IconButton(
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.edit_outlined, size: 20),
              onPressed: onEdit),
          IconButton(
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.delete_outline, size: 20),
              onPressed: onDelete),
        ]),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
              value: frac, minHeight: 8, color: color, backgroundColor: p.border),
        ),
        const SizedBox(height: 4),
        Text(
            '${PriceFormat.format(goal.currentValue)} از ${PriceFormat.toFa(goal.targetAmountFa)} تومان'
            '${left == null ? '' : '  •  $left'}',
            style: AppText.style(AppText.caption, color: p.subtext)),
      ]),
    );
  }
}
