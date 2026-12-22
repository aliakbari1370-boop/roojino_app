import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/fa_date.dart';
import '../data/portfolio_extra_models.dart';
import '../data/portfolio_extra_repository.dart';
import '../data/portfolio_models.dart';

/// فرم افزودن/ویرایش هدف. true یعنی ذخیره شد.
Future<bool> showGoalSheet(BuildContext context, int pid, {PfGoal? goal}) async {
  final r = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _GoalForm(pid: pid, goal: goal),
  );
  return r == true;
}

class _GoalForm extends ConsumerStatefulWidget {
  const _GoalForm({required this.pid, this.goal});
  final int pid;
  final PfGoal? goal;

  @override
  ConsumerState<_GoalForm> createState() => _GoalFormState();
}

class _GoalFormState extends ConsumerState<_GoalForm> {
  late final TextEditingController _title =
      TextEditingController(text: widget.goal?.title ?? '');
  late final TextEditingController _amount = TextEditingController(
      text: widget.goal == null ? '' : widget.goal!.targetAmount.toStringAsFixed(0));
  DateTime? _date;
  String? _err;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final t = widget.goal?.targetAt;
    if (t != null) _date = DateTime.tryParse(t);
  }

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    super.dispose();
  }

  String? _validate() {
    final t = _title.text.trim();
    if (t.isEmpty) return 'عنوان هدف را وارد کنید.';
    if (t.length > 80) return 'عنوان هدف حداکثر ۸۰ نویسه است.';
    final a = parseNum(_amount.text);
    if (a == null || a < 100000 || a > 1e15) return 'مبلغ هدف باید حداقل ۱۰۰٬۰۰۰ تومان باشد.';
    final d = _date;
    if (d != null) {
      final n = DateTime.now();
      if (DateTime(d.year, d.month, d.day).isBefore(DateTime(n.year, n.month, n.day))) {
        return 'تاریخ هدف نباید در گذشته باشد.';
      }
    }
    return null;
  }

  Future<void> _submit() async {
    final v = _validate();
    if (v != null) {
      setState(() => _err = v);
      return;
    }
    setState(() {
      _busy = true;
      _err = null;
    });
    String two(int n) => n.toString().padLeft(2, '0');
    final d = _date;
    final ds = d == null ? null : '${d.year}-${two(d.month)}-${two(d.day)}';
    final repo = ref.read(portfolioExtraRepositoryProvider);
    final amount = faToEn(_amount.text).replaceAll(RegExp(r'[^0-9.]'), '');
    try {
      if (widget.goal == null) {
        await repo.createGoal(widget.pid, _title.text.trim(), amount, ds);
      } else {
        await repo.updateGoal(widget.pid, widget.goal!.id, _title.text.trim(), amount, ds);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _err = ApiException.from(e).message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, MediaQuery.of(context).viewInsets.bottom + 16),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(widget.goal == null ? 'هدف جدید' : 'ویرایش هدف',
              style: AppText.bold(AppText.bodyL, color: context.pal.text)),
          const SizedBox(height: 8),
          TextField(
              controller: _title,
              maxLength: 80,
              decoration: const InputDecoration(labelText: 'عنوان هدف')),
          TextField(
              controller: _amount,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'مبلغ هدف (تومان)')),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event),
            title: Text(_date == null ? 'تاریخ هدف (اختیاری)' : 'تاریخ: ${FaDate.fromDateTime(_date!)}'),
            trailing: _date == null
                ? null
                : IconButton(icon: const Icon(Icons.clear), onPressed: () => setState(() => _date = null)),
            onTap: () async {
              final now = DateTime.now();
              final d = await showDatePicker(
                  context: context,
                  initialDate: _date != null && !_date!.isBefore(now) ? _date! : now,
                  firstDate: now,
                  lastDate: DateTime(now.year + 30));
              if (d != null) setState(() => _date = d);
            },
          ),
          if (_err != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(_err!, style: AppText.style(AppText.small, color: AppColors.red)),
            ),
          FilledButton(
              onPressed: _busy ? null : _submit,
              child: Text(_busy ? 'در حال ذخیره…' : 'ذخیره')),
        ]),
      ),
    );
  }
}
