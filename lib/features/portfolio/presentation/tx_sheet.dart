import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/fa_date.dart';
import '../../../core/utils/price_format.dart';
import '../../cars/presentation/cars_providers.dart';
import '../../market/data/market_repository.dart';
import '../data/portfolio_models.dart';
import '../data/portfolio_repository.dart';

class _Pick {
  const _Pick(this.key, this.name, this.price);
  final String key, name;
  final double price;
}

/// فرم خرید/فروش. true یعنی تراکنش ثبت شد.
Future<bool> showTxSheet(BuildContext context, int pid, List<Holding> holdings,
    {Holding? initial}) async {
  final r = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _TxForm(pid: pid, holdings: holdings, initial: initial),
  );
  return r == true;
}

class _TxForm extends ConsumerStatefulWidget {
  const _TxForm({required this.pid, required this.holdings, this.initial});
  final int pid;
  final List<Holding> holdings;
  final Holding? initial;

  @override
  ConsumerState<_TxForm> createState() => _TxFormState();
}

class _TxFormState extends ConsumerState<_TxForm> {
  String _type = 'instrument';
  String _side = 'buy';
  _Pick? _pick;
  DateTime _date = DateTime.now();
  final _qty = TextEditingController();
  final _price = TextEditingController();
  final _fee = TextEditingController();
  final _note = TextEditingController();
  String? _err;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final h = widget.initial;
    if (h != null) {
      _type = h.assetType;
      _side = 'sell';
      _pick = _Pick(h.assetKey, h.name, h.currentPrice);
      _price.text = h.currentPrice.toStringAsFixed(h.assetType == 'instrument' ? h.decimals : 0);
    }
  }

  @override
  void dispose() {
    _qty.dispose();
    _price.dispose();
    _fee.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _choose() async {
    List<_Pick> items = [];
    try {
      if (_type == 'instrument') {
        final res = await ref.read(marketRepositoryProvider).fetchMarkets();
        items = [for (final m in res.list) _Pick(m.slug, m.faName, m.price)];
      } else {
        final res = await ref.read(carsRepositoryProvider).list();
        items = [
          for (final c in res.data)
            _Pick(c.slug, '${c.brand} ${c.name}', (c.market ?? c.factory ?? 0).toDouble())
        ];
      }
    } catch (e) {
      setState(() => _err = ApiException.from(e).message);
      return;
    }
    if (!mounted) return;
    final got = await showModalBottomSheet<_Pick>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        var q = '';
        return StatefulBuilder(builder: (ctx, set) {
          final list = items.where((e) => e.name.contains(q) || e.key.contains(q.toLowerCase())).toList();
          return SizedBox(
            height: MediaQuery.of(ctx).size.height * 0.75,
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: TextField(
                  decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'جستجو'),
                  onChanged: (v) => set(() => q = v.trim()),
                ),
              ),
              Expanded(
                child: list.isEmpty
                    ? const Center(child: Text('موردی پیدا نشد.'))
                    : ListView.builder(
                        itemCount: list.length,
                        itemBuilder: (_, i) => ListTile(
                          title: Text(list[i].name),
                          trailing: Text(PriceFormat.format(list[i].price)),
                          onTap: () => Navigator.pop(ctx, list[i]),
                        ),
                      ),
              ),
            ]),
          );
        });
      },
    );
    if (got != null) {
      setState(() {
        _pick = got;
        if (got.price > 0) _price.text = got.price.toStringAsFixed(0);
      });
    }
  }

  String? _validate() {
    if (_type != 'cash' && _pick == null) return 'دارایی را انتخاب کنید.';
    final q = parseNum(_qty.text);
    if (q == null || q <= 0) return 'مقدار باید بیشتر از صفر باشد.';
    if (_type == 'cash' && q < 1000) return 'حداقل مبلغ نقد ۱٬۰۰۰ تومان است.';
    var p = 1.0;
    if (_type != 'cash') {
      final v = parseNum(_price.text);
      if (v == null) return 'قیمت نامعتبر است.';
      p = v;
    }
    final f = _fee.text.trim().isEmpty ? 0.0 : parseNum(_fee.text);
    if (f == null) return 'کارمزد نامعتبر است.';
    if (f > q * p * 0.1 + 0.5) return 'کارمزد نباید بیشتر از ۱۰٪ مبلغ باشد.';
    if (_side == 'sell') {
      var net = 0.0;
      for (final h in widget.holdings) {
        if (h.assetType == _type && h.assetKey == (_type == 'cash' ? 'IRT' : _pick?.key)) {
          net = h.netQty;
        }
      }
      if (q > net + 0.0000005) return 'موجودی کافی نیست.';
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
    try {
      await ref.read(portfolioRepositoryProvider).addTx(widget.pid, {
        'asset_type': _type,
        'asset_key': _type == 'cash' ? 'IRT' : _pick!.key,
        'side': _side,
        'qty': faToEn(_qty.text),
        'price': _type == 'cash' ? '1' : faToEn(_price.text),
        'fee': _fee.text.trim().isEmpty ? '0' : faToEn(_fee.text),
        'tx_at': '${_date.year}-${two(_date.month)}-${two(_date.day)}',
        if (_note.text.trim().isNotEmpty) 'note': _note.text.trim(),
      });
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
    final p = context.pal;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, MediaQuery.of(context).viewInsets.bottom + 16),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'instrument', label: Text('نماد')),
              ButtonSegment(value: 'car', label: Text('خودرو')),
              ButtonSegment(value: 'cash', label: Text('نقد')),
            ],
            selected: {_type},
            onSelectionChanged: (s) => setState(() {
              _type = s.first;
              _pick = null;
              _price.clear();
            }),
          ),
          const SizedBox(height: 10),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'buy', label: Text('خرید / واریز')),
              ButtonSegment(value: 'sell', label: Text('فروش / برداشت')),
            ],
            selected: {_side},
            onSelectionChanged: (s) => setState(() => _side = s.first),
          ),
          const SizedBox(height: 10),
          if (_type != 'cash')
            OutlinedButton.icon(
              onPressed: _choose,
              icon: const Icon(Icons.search),
              label: Text(_pick?.name ?? (_type == 'car' ? 'انتخاب خودرو' : 'انتخاب نماد')),
            ),
          TextField(
            controller: _qty,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: _type == 'cash' ? 'مبلغ (تومان)' : 'مقدار'),
          ),
          if (_type != 'cash')
            TextField(
              controller: _price,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'قیمت هر واحد (تومان)'),
            ),
          TextField(
            controller: _fee,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'کارمزد (تومان، اختیاری)'),
          ),
          TextField(controller: _note, maxLength: 255, decoration: const InputDecoration(labelText: 'یادداشت (اختیاری)')),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event),
            title: Text('تاریخ: ${FaDate.fromDateTime(_date)}'),
            onTap: () async {
              final now = DateTime.now();
              final d = await showDatePicker(
                  context: context,
                  initialDate: _date,
                  firstDate: DateTime(now.year - 10, now.month, now.day),
                  lastDate: now);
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
            child: Text(_busy ? 'در حال ثبت…' : 'ثبت تراکنش', style: TextStyle(color: p.isDark ? null : null)),
          ),
        ]),
      ),
    );
  }
}
