import 'package:flutter/material.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/notifications/local_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/price_format.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../auth/presentation/login_page.dart';
import '../../market/data/market_model.dart';
import '../../market/data/market_repository.dart';
import '../data/alert_repository.dart';
import 'alert_providers.dart';

/// ساخت هشدار با BottomSheet؛ از هر جا قابل فراخوانی است.
Future<void> showCreateAlertSheet(BuildContext context, WidgetRef ref,
    {String? slug}) async {
  if (ref.read(tokenProvider) == null) {
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('اول وارد شو')));
    await Navigator.of(context)
        .push(MaterialPageRoute<bool>(builder: (_) => const LoginPage()));
    return;
  }
  final ok = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _CreateSheet(initialSlug: slug),
  );
  if (ok == true) ref.invalidate(alertsProvider);
}

class _CreateSheet extends ConsumerStatefulWidget {
  const _CreateSheet({this.initialSlug});
  final String? initialSlug;
  @override
  ConsumerState<_CreateSheet> createState() => _CreateSheetState();
}

class _CreateSheetState extends ConsumerState<_CreateSheet> {
  final _target = TextEditingController();
  List<Market> _markets = [];
  String? _slug;
  String _dir = 'above';
  String _kind = 'price';
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _slug = widget.initialSlug;
    _loadMarkets();
  }

  Future<void> _loadMarkets() async {
    try {
      final res = await ref.read(marketRepositoryProvider).fetchMarkets();
      if (!mounted) return;
      setState(() {
        _markets = res.list;
        if (_slug == null || !_markets.any((m) => m.slug == _slug)) {
          _slug = widget.initialSlug != null &&
                  _markets.any((m) => m.slug == widget.initialSlug)
              ? widget.initialSlug
              : (_markets.isNotEmpty ? _markets.first.slug : null);
        }
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    _target.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_slug == null) {
      setState(() => _error = 'نماد را انتخاب کن.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(alertRepositoryProvider).createAlert(
          instrumentSlug: _slug!,
          direction: _dir,
          target: _target.text,
          kind: _kind);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) setState(() => _error = ApiException.from(e).message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _seg(String a, String al, String b, String bl, String cur,
      void Function(String) on) {
    return Row(children: [
      for (final x in [[a, al], [b, bl]])
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(3),
            child: ChoiceChip(
              label: SizedBox(
                  width: double.infinity,
                  child: Text(x[1], textAlign: TextAlign.center)),
              selected: cur == x[0],
              showCheckmark: false,
              selectedColor: AppColors.gold,
              labelStyle: TextStyle(color: cur == x[0] ? AppColors.darkBg : null),
              onSelected: (_) => on(x[0]),
            ),
          ),
        ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
            16, 16, 16, MediaQuery.of(context).viewInsets.bottom + 16),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('هشدار جدید',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _markets.any((m) => m.slug == _slug) ? _slug : null,
                isExpanded: true,
                decoration: const InputDecoration(
                    labelText: 'نماد', border: OutlineInputBorder()),
                items: [
                  for (final m in _markets)
                    DropdownMenuItem(value: m.slug, child: Text(m.faName)),
                ],
                onChanged: (v) => setState(() => _slug = v),
              ),
              const SizedBox(height: 8),
              _seg('above', 'بالاتر از', 'below', 'پایین‌تر از', _dir,
                  (v) => setState(() => _dir = v)),
              _seg('price', 'قیمتی', 'percent', 'درصدی', _kind,
                  (v) => setState(() => _kind = v)),
              const SizedBox(height: 8),
              TextField(
                controller: _target,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                textDirection: TextDirection.ltr,
                decoration: InputDecoration(
                    labelText: _kind == 'price' ? 'قیمت هدف' : 'درصد (۰ تا ۱۰۰)',
                    border: const OutlineInputBorder()),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(_error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.down)),
                ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _busy ? null : _submit,
                child: _busy
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('ثبت هشدار'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AlertsPage extends ConsumerWidget {
  const AlertsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final token = ref.watch(tokenProvider);
    final alerts = ref.watch(alertsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('هشدارها'), actions: [
        IconButton(
          tooltip: 'اعلان آزمایشی',
          icon: const Icon(Icons.notifications_active_outlined),
          onPressed: () => LocalService.showTest(),
        ),
      ]),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.gold,
        foregroundColor: AppColors.darkBg,
        onPressed: () => showCreateAlertSheet(context, ref),
        child: const Icon(Icons.add),
      ),
      body: token == null
          ? Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Text('برای ساخت هشدار اول وارد شو'),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<bool>(
                          builder: (_) => const LoginPage())),
                  child: const Text('ورود'),
                ),
              ]),
            )
          : alerts.when(
              loading: () => const Center(
                  child: DotsLoader()),
              error: (e, _) => Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text('$e'),
                  const SizedBox(height: 8),
                  FilledButton(
                      onPressed: () => ref.invalidate(alertsProvider),
                      child: const Text('تلاش مجدد')),
                ]),
              ),
              data: (list) => RefreshIndicator(
                color: AppColors.gold,
                onRefresh: () async => ref.invalidate(alertsProvider),
                child: list.isEmpty
                    ? ListView(children: const [
                        SizedBox(height: 120),
                        Center(child: Text('هنوز هشداری نساخته‌ای')),
                      ])
                    : ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: list.length,
                        itemBuilder: (_, i) => _tile(context, ref, list[i]),
                      ),
              ),
            ),
    );
  }

  Widget _tile(BuildContext context, WidgetRef ref, AlertItem a) {
    final dir = a.direction == 'above' ? 'بالاتر از' : 'پایین‌تر از';
    final kind = a.kind == 'percent' ? 'درصدی' : 'قیمتی';
    final tgt = PriceFormat.format(a.target, decimals: a.kind == 'percent' ? 2 : 0);
    Future<void> run(Future<void> Function() f) async {
      try {
        await f();
        ref.invalidate(alertsProvider);
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(ApiException.from(e).message)));
        }
      }
    }

    final repo = ref.read(alertRepositoryProvider);
    return Card(
      color: Theme.of(context).cardColor,
      child: ListTile(
        title: Text(a.faName),
        subtitle: Text('$dir $tgt • $kind${a.hit ? ' • فعال شده' : ''}'),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          if (a.hit)
            IconButton(
              tooltip: 'فعال‌سازی مجدد',
              icon: const Icon(Icons.replay, color: AppColors.gold),
              onPressed: () => run(() => repo.rearm(a.id)),
            ),
          IconButton(
            tooltip: 'حذف',
            icon: const Icon(Icons.delete_outline),
            onPressed: () => run(() => repo.deleteAlert(a.id)),
          ),
        ]),
      ),
    );
  }
}
