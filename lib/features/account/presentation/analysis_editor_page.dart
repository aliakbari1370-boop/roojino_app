import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_call.dart' show normalizeDigits;
import '../../../core/widgets/common_widgets.dart';
import '../../market/presentation/market_providers.dart';
import '../../social/data/social_repository.dart';
import '../data/account_models.dart';
import '../data/account_repository.dart';

/// فرم متنی ساخت/ویرایش تحلیل. عکس و ویدیو فقط از سایت اضافه می‌شود.
class AnalysisEditorPage extends ConsumerStatefulWidget {
  const AnalysisEditorPage({super.key, this.analysisId});
  final int? analysisId;

  @override
  ConsumerState<AnalysisEditorPage> createState() => _AnalysisEditorPageState();
}

class _AnalysisEditorPageState extends ConsumerState<AnalysisEditorPage> {
  static const Map<String, String> _fallback = {
    'geram18': 'طلای ۱۸ عیار',
    'usdollar': 'دلار',
    'sekeh': 'سکه',
    'bitcoin': 'بیت‌کوین',
  };

  final _title = TextEditingController();
  final _teaser = TextEditingController();
  final _body = TextEditingController();
  final _price = TextEditingController();
  String _slug = 'geram18';
  String _vis = 'public';
  bool _loading = false;
  bool _saving = false;
  String? _loadError;

  bool get _isEdit => widget.analysisId != null;

  @override
  void initState() {
    super.initState();
    if (_isEdit) _load();
  }

  @override
  void dispose() {
    _title.dispose();
    _teaser.dispose();
    _body.dispose();
    _price.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _loadError = null; });
    try {
      final r = await ref.read(socialRepositoryProvider).detail(widget.analysisId!);
      final d = r.detail;
      _title.text = d.title;
      _teaser.text = d.teaser;
      _body.text = d.body ?? '';
      _slug = d.slug.isEmpty ? _slug : d.slug;
      _vis = d.visibility == 'draft' ? 'public' : d.visibility;
      _price.text = d.price > 0 ? '${d.price}' : '';
    } catch (e) {
      _loadError = ApiException.from(e).message;
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _msg(String t) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(t)));
  }

  Future<void> _save({required bool draft}) async {
    final title = _title.text.trim();
    if (title.isEmpty) {
      _msg('عنوان را بنویسید.');
      return;
    }
    final vis = draft ? 'draft' : _vis;
    final price = int.tryParse(normalizeDigits(_price.text)) ?? 0;
    if (vis == 'paid' && price <= 0) {
      _msg('برای تحلیل پولی، قیمت را به تومان وارد کنید.');
      return;
    }
    if (!draft && _body.text.trim().length < 20) {
      _msg('برای انتشار، متن تحلیل باید حداقل ۲۰ نویسه باشد.');
      return;
    }
    final d = AnalysisDraft(
      title: title,
      slug: _slug,
      teaser: _teaser.text.trim(),
      body: _body.text.trim(),
      visibility: vis,
      price: price,
    );
    setState(() => _saving = true);
    try {
      final repo = ref.read(accountRepositoryProvider);
      final r = _isEdit ? await repo.update(widget.analysisId!, d) : await repo.create(d);
      if (!mounted) return;
      _msg(draft
          ? 'به‌عنوان پیش‌نویس ذخیره شد.'
          : (r.approval == 'pending'
              ? 'ذخیره شد و پس از تأیید مدیر برای عموم نمایش داده می‌شود.'
              : 'ذخیره و منتشر شد.'));
      Navigator.of(context).pop();
    } catch (e) {
      _msg(ApiException.from(e).message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _openSite() async {
    final url = _isEdit
        ? 'https://roojino.com/account/analysis/${widget.analysisId}'
        : 'https://roojino.com/account/analysis/new';
    var ok = false;
    try {
      ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {}
    if (!ok) _msg('باز کردن لینک ممکن نشد.');
  }

  Map<String, String> _slugs() {
    final out = <String, String>{};
    final m = ref.watch(marketsProvider).asData?.value;
    if (m != null) {
      for (final x in m) {
        out[x.slug] = x.faName;
      }
    }
    if (out.isEmpty) out.addAll(_fallback);
    out.putIfAbsent(_slug, () => _slug);
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final slugs = _slugs();
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'ویرایش تحلیل' : 'تحلیل جدید')),
      body: _loading
          ? const DotsLoader()
          : _loadError != null
              ? ErrorRetry(message: _loadError!, onRetry: _load)
              : ListView(padding: const EdgeInsets.all(16), children: [
                  TextField(
                    controller: _title,
                    maxLength: 100,
                    decoration: const InputDecoration(labelText: 'عنوان'),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value: _slug,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'نماد'),
                    items: [
                      for (final e in slugs.entries)
                        DropdownMenuItem(value: e.key, child: Text(e.value)),
                    ],
                    onChanged: (v) => setState(() => _slug = v ?? _slug),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _teaser,
                    maxLength: 300,
                    maxLines: 2,
                    decoration: const InputDecoration(
                        labelText: 'خلاصه (نمایش برای کسانی که تحلیل قفل است)'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _body,
                    maxLength: 20000,
                    minLines: 8,
                    maxLines: 16,
                    decoration: const InputDecoration(labelText: 'متن تحلیل'),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value: _vis,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'نوع انتشار'),
                    items: const [
                      DropdownMenuItem(value: 'public', child: Text('عمومی (همه)')),
                      DropdownMenuItem(value: 'members', child: Text('اعضا (کاربران واردشده)')),
                      DropdownMenuItem(value: 'paid', child: Text('پولی (با خرید)')),
                    ],
                    onChanged: (v) => setState(() => _vis = v ?? _vis),
                  ),
                  if (_vis == 'paid') ...[
                    const SizedBox(height: 8),
                    TextField(
                      controller: _price,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'قیمت (تومان)'),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Row(children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _saving ? null : () => _save(draft: true),
                        child: const Text('ذخیره پیش‌نویس'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed: _saving ? null : () => _save(draft: false),
                        child: _saving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2))
                            : const Text('انتشار'),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: _openSite,
                    icon: const Icon(Icons.image_outlined),
                    label: const Text('افزودن عکس از سایت'),
                  ),
                ]),
    );
  }
}
