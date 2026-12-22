import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/build_flags.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/fa_date.dart';
import '../../../core/utils/price_format.dart';
import '../../../core/widgets/analysis_media.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/offline_banner.dart';
import '../../news/presentation/news_detail_page.dart' show stripHtml;
import '../../analysis_chart/presentation/analysis_chart_card.dart';
import '../data/social_models.dart';
import '../data/social_repository.dart';
import 'auth_gate.dart';
import 'social_providers.dart';

Future<void> _openUrl(BuildContext context, String url) async {
  var ok = false;
  try {
    ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  } catch (_) {}
  if (!ok) showMsg(context, 'باز کردن لینک ممکن نشد.');
}

/// صفحه‌ی کامل تحلیل: متن/قفل، لایک، ذخیره، دنبال‌کردن، امتیاز، کامنت، خرید و گزارش.
class AnalysisDetailV2Page extends ConsumerWidget {
  const AnalysisDetailV2Page({super.key, required this.id, this.title = 'تحلیل', this.heroTag});
  final int id;
  final String title;
  final Object? heroTag;

  Future<void> _report(BuildContext context, WidgetRef ref) async {
    if (!await ensureLoggedIn(context, ref)) return;
    if (!context.mounted) return;
    final ctrl = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('گزارش تحلیل'),
        content: TextField(
          controller: ctrl,
          maxLength: 200,
          maxLines: 3,
          decoration: const InputDecoration(hintText: 'دلیل گزارش را بنویسید'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('انصراف')),
          FilledButton(
              onPressed: () => Navigator.of(ctx).pop(ctrl.text.trim()),
              child: const Text('ارسال گزارش')),
        ],
      ),
    );
    if (reason == null || !context.mounted) return;
    try {
      await ref.read(socialRepositoryProvider).report(id, reason);
      showMsg(context, 'گزارش شما ثبت شد؛ مدیران بررسی می‌کنند.');
    } catch (e) {
      showMsg(context, ApiException.from(e).message);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(socialDetailProvider(id));
    final data = d.asData?.value;
    return Scaffold(
      appBar: AppBar(
        title: heroTag == null
            ? Text(data?.detail.title ?? title, maxLines: 1, overflow: TextOverflow.ellipsis)
            : Hero(
                tag: heroTag!,
                child: Material(
                  type: MaterialType.transparency,
                  child: Text(data?.detail.title ?? title,
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              ),
        actions: [
          if (data != null && !data.detail.isMine)
            IconButton(
              tooltip: 'گزارش',
              icon: const Icon(Icons.flag_outlined),
              onPressed: () => _report(context, ref),
            ),
        ],
      ),
      body: d.when(
        loading: () => const DotsLoader(),
        error: (e, _) => ErrorRetry(
          message: ApiException.from(e).message,
          onRetry: () => ref.invalidate(socialDetailProvider(id)),
        ),
        data: (res) => Column(children: [
          if (res.cached) OfflineBanner(savedAt: res.savedAt),
          Expanded(child: _DetailBody(id: id, res: res)),
        ]),
      ),
    );
  }
}

class _DetailBody extends ConsumerStatefulWidget {
  const _DetailBody({required this.id, required this.res});
  final int id;
  final SocialDetailResult res;

  @override
  ConsumerState<_DetailBody> createState() => _DetailBodyState();
}

class _DetailBodyState extends ConsumerState<_DetailBody> {
  late bool _liked;
  late int _likes;
  late bool _bookmarked;
  late bool _following;
  late int _followers;
  int _pick = 0;
  final _rvCtrl = TextEditingController();
  bool _busy = false;

  SocialDetail get d => widget.res.detail;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(covariant _DetailBody old) {
    super.didUpdateWidget(old);
    if (!identical(old.res, widget.res)) _sync();
  }

  void _sync() {
    _liked = d.liked;
    _likes = d.likes;
    _bookmarked = d.bookmarked;
    _following = d.following;
    _followers = d.followers;
    _pick = d.myRating;
    _rvCtrl.text = d.myReviewBody;
  }

  @override
  void dispose() {
    _rvCtrl.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() job) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await job();
    } catch (e) {
      final ex = ApiException.from(e);
      showMsg(context, ex.statusCode == 401 ? 'اول وارد شوید' : ex.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _like() async {
    if (!await ensureLoggedIn(context, ref)) return;
    await _run(() async {
      final r = await ref.read(socialRepositoryProvider).like(widget.id);
      if (mounted) setState(() { _liked = r.on; _likes = r.count; });
    });
  }

  Future<void> _bookmark() async {
    if (!await ensureLoggedIn(context, ref)) return;
    await _run(() async {
      final on = await ref.read(socialRepositoryProvider).bookmark(widget.id);
      if (mounted) setState(() => _bookmarked = on);
      showMsg(context, on ? 'به ذخیره‌شده‌ها اضافه شد.' : 'از ذخیره‌شده‌ها برداشته شد.');
    });
  }

  Future<void> _follow() async {
    if (!await ensureLoggedIn(context, ref)) return;
    await _run(() async {
      final r = await ref.read(socialRepositoryProvider).follow(d.authorHandle);
      if (mounted) setState(() { _following = r.on; _followers = r.count; });
    });
  }

  Future<void> _buy() async {
    if (!await ensureLoggedIn(context, ref)) return;
    await _run(() async {
      final r = await ref.read(socialRepositoryProvider).buy(widget.id);
      if (!mounted) return;
      if (r.ok) {
        showMsg(context, r.already ? 'این تحلیل را قبلاً خریده‌اید.' : 'خرید انجام شد.');
        ref.invalidate(socialDetailProvider(widget.id));
        return;
      }
      final site = r.siteUrl.isNotEmpty ? r.siteUrl : 'https://roojino.com/account/wallet';
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('خرید انجام نشد'),
          content: Text(r.message),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('بستن')),
            if (!kMarketBuild)
              FilledButton(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  _openUrl(context, site);
                },
                child: const Text('شارژ از سایت'),
              ),
          ],
        ),
      );
    });
  }

  Future<void> _saveReview() async {
    if (_pick < 1) {
      showMsg(context, 'امتیاز ۱ تا ۵ را انتخاب کنید.');
      return;
    }
    await _run(() async {
      await ref.read(socialRepositoryProvider).reviewSet(widget.id, _pick, _rvCtrl.text.trim());
      showMsg(context, 'نظر شما ثبت شد.');
      ref.invalidate(socialDetailProvider(widget.id));
    });
  }

  Future<void> _deleteReview() async {
    await _run(() async {
      await ref.read(socialRepositoryProvider).reviewDelete(widget.id);
      showMsg(context, 'نظر شما حذف شد.');
      ref.invalidate(socialDetailProvider(widget.id));
    });
  }

  String _visLabel() {
    switch (d.visibility) {
      case 'paid':
        return 'پولی';
      case 'members':
        return 'ویژه‌ی اعضا';
      case 'draft':
        return 'پیش‌نویس';
      default:
        return 'عمومی';
    }
  }

  Widget _lockCard() {
    final needBuy = d.level == 'buy';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.gold.withOpacity(0.12),
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (d.teaser.isNotEmpty)
          Text('${d.teaser}…', style: const TextStyle(fontSize: 14, height: 1.9)),
        const SizedBox(height: 10),
        const Row(children: [
          Icon(Icons.lock_outline, color: AppColors.gold),
          SizedBox(width: 8),
          Expanded(child: Text('ادامه‌ی تحلیل قفل است.')),
        ]),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          if (needBuy)
            FilledButton.icon(
              onPressed: _busy ? null : _buy,
              icon: const Icon(Icons.shopping_cart_outlined),
              label: Text('خرید با کیف پول (${PriceFormat.format(d.price)} تومان)'),
            )
          else
            FilledButton.icon(
              onPressed: () async {
                if (await ensureLoggedIn(context, ref)) {
                  ref.invalidate(socialDetailProvider(widget.id));
                }
              },
              icon: const Icon(Icons.login),
              label: const Text('ورود برای مشاهده'),
            ),
          if (d.siteUrl.isNotEmpty)
            OutlinedButton(
              onPressed: () => _openUrl(context, d.siteUrl),
              child: const Text('مشاهده در سایت'),
            ),
        ]),
      ]),
    );
  }

  Widget _actionRow() {
    return Row(children: [
      IconButton(
        tooltip: 'پسندیدن',
        onPressed: _busy ? null : _like,
        icon: Icon(_liked ? Icons.favorite : Icons.favorite_border,
            color: _liked ? AppColors.down : null),
      ),
      Text(PriceFormat.toFa('$_likes')),
      IconButton(
        tooltip: 'ذخیره',
        onPressed: _busy ? null : _bookmark,
        icon: Icon(_bookmarked ? Icons.bookmark : Icons.bookmark_border,
            color: _bookmarked ? AppColors.gold : null),
      ),
      IconButton(
        tooltip: 'اشتراک‌گذاری',
        onPressed: () {
          try {
            Share.share('${d.title}\n${d.siteUrl}');
          } catch (_) {
            showMsg(context, 'اشتراک‌گذاری ممکن نشد.');
          }
        },
        icon: const Icon(Icons.share_outlined),
      ),
      const Spacer(),
      if (!d.isMine && d.authorHandle.isNotEmpty)
        OutlinedButton(
          onPressed: _busy ? null : _follow,
          child: Text(_following ? 'دنبال می‌کنید' : 'دنبال کردن'),
        ),
    ]);
  }

  Widget _ratingBox() {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radius)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Text('امتیاز شما', style: TextStyle(fontWeight: FontWeight.w700)),
            const Spacer(),
            for (var i = 1; i <= 5; i++)
              InkWell(
                onTap: () => setState(() => _pick = i),
                child: Padding(
                  padding: const EdgeInsets.all(2),
                  child: Icon(i <= _pick ? Icons.star : Icons.star_border,
                      color: AppColors.gold, size: 28),
                ),
              ),
          ]),
          TextField(
            controller: _rvCtrl,
            maxLines: 2,
            maxLength: 600,
            decoration: const InputDecoration(hintText: 'نظر شما (اختیاری)'),
          ),
          Row(children: [
            FilledButton(onPressed: _busy ? null : _saveReview, child: const Text('ثبت امتیاز')),
            const SizedBox(width: 8),
            if (d.myRating > 0)
              TextButton(onPressed: _busy ? null : _deleteReview, child: const Text('حذف نظر من')),
          ]),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: AppColors.gold,
      onRefresh: () async {
        ref.invalidate(socialDetailProvider(widget.id));
        ref.invalidate(socialCommentsProvider(widget.id));
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          AnalysisGallery(media: d.media),
          Text(d.title,
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, height: 1.6)),
          const SizedBox(height: 6),
          Text(
              '${d.authorName} • ${_visLabel()} • ${FaDate.fromIso(d.updatedAtIso)}'
              '${_followers > 0 ? ' • ${PriceFormat.toFa('$_followers')} دنبال‌کننده' : ''}',
              style: const TextStyle(fontSize: 12, color: AppColors.gold)),
          const SizedBox(height: 14),
          if (d.isFull && d.chart != null) AnalysisChartCard(spec: d.chart!),
          if (d.isFull)
            Text(stripHtml(d.body ?? ''), style: const TextStyle(fontSize: 14, height: 2))
          else
            _lockCard(),
          const SizedBox(height: 8),
          _actionRow(),
          const Divider(),
          Row(children: [
            const Icon(Icons.star, color: AppColors.gold, size: 20),
            const SizedBox(width: 4),
            Text(d.rcount == 0
                ? 'هنوز امتیازی ثبت نشده'
                : '${PriceFormat.format(d.ravg, decimals: 1)} از ۵ (${PriceFormat.toFa('${d.rcount}')} نظر)'),
          ]),
          const SizedBox(height: 8),
          if (d.isFull && !d.isMine) _ratingBox(),
          for (final r in d.reviews)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Row(children: [
                Text(r.user, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                const SizedBox(width: 8),
                Text('${'★' * r.rating}${'☆' * (5 - r.rating)}',
                    style: const TextStyle(color: AppColors.gold, fontSize: 12)),
              ]),
              subtitle: r.body.isEmpty ? null : Text(r.body),
            ),
          const Divider(),
          const Text('نظرات', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          _CommentsSection(id: widget.id),
        ],
      ),
    );
  }
}

class _CommentsSection extends ConsumerStatefulWidget {
  const _CommentsSection({required this.id});
  final int id;

  @override
  ConsumerState<_CommentsSection> createState() => _CommentsSectionState();
}

class _CommentsSectionState extends ConsumerState<_CommentsSection> {
  final _ctrl = TextEditingController();
  final Map<int, SocialComment> _over = {};
  int? _replyTo;
  String _replyName = '';
  bool _sending = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _ctrl.text.trim();
    if (text.length < 3) {
      showMsg(context, 'نظر خیلی کوتاه است.');
      return;
    }
    if (!await ensureLoggedIn(context, ref)) return;
    if (!mounted) return;
    setState(() => _sending = true);
    try {
      final pending = await ref
          .read(socialRepositoryProvider)
          .commentPost(widget.id, text, parentId: _replyTo);
      _ctrl.clear();
      _over.clear();
      setState(() { _replyTo = null; _replyName = ''; });
      ref.invalidate(socialCommentsProvider(widget.id));
      if (mounted) {
        showMsg(context, pending
            ? 'نظر شما ثبت شد و پس از تأیید مدیر نمایش داده می‌شود.'
            : 'نظر شما ثبت شد.');
      }
    } catch (e) {
      showMsg(context, ApiException.from(e).message);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _vote(SocialComment c, bool like) async {
    if (!await ensureLoggedIn(context, ref)) return;
    try {
      final u = await ref.read(socialRepositoryProvider).vote(c, like);
      if (u != null && mounted) setState(() => _over[c.id] = u);
    } catch (e) {
      showMsg(context, ApiException.from(e).message);
    }
  }

  Future<void> _delete(SocialComment c) async {
    try {
      await ref.read(socialRepositoryProvider).commentDelete(c.id);
      _over.clear();
      ref.invalidate(socialCommentsProvider(widget.id));
    } catch (e) {
      showMsg(context, ApiException.from(e).message);
    }
  }

  Widget _tile(SocialComment raw, {bool reply = false}) {
    final c = _over[raw.id] ?? raw;
    return Container(
      margin: EdgeInsets.only(bottom: 8, right: reply ? 24 : 0),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(c.user, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
          const Spacer(),
          Text(FaDate.fromIso(c.createdAt),
              style: const TextStyle(fontSize: 11, color: AppColors.lightSub)),
        ]),
        const SizedBox(height: 4),
        Text(c.body, style: const TextStyle(height: 1.8)),
        Row(children: [
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: Icon(Icons.thumb_up_alt_outlined,
                size: 18, color: c.my == 1 ? AppColors.up : null),
            onPressed: () => _vote(c, true),
          ),
          Text(PriceFormat.toFa('${c.likes}'), style: const TextStyle(fontSize: 12)),
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: Icon(Icons.thumb_down_alt_outlined,
                size: 18, color: c.my == -1 ? AppColors.down : null),
            onPressed: () => _vote(c, false),
          ),
          Text(PriceFormat.toFa('${c.dislikes}'), style: const TextStyle(fontSize: 12)),
          const Spacer(),
          if (!reply)
            TextButton(
              onPressed: () => setState(() { _replyTo = c.id; _replyName = c.user; }),
              child: const Text('پاسخ'),
            ),
          if (c.mine)
            TextButton(onPressed: () => _delete(c), child: const Text('حذف')),
        ]),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cm = ref.watch(socialCommentsProvider(widget.id));
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (_replyTo != null)
        Row(children: [
          Expanded(child: Text('پاسخ به $_replyName', style: const TextStyle(color: AppColors.gold))),
          IconButton(
            icon: const Icon(Icons.close, size: 18),
            onPressed: () => setState(() { _replyTo = null; _replyName = ''; }),
          ),
        ]),
      TextField(
        controller: _ctrl,
        maxLines: 3,
        maxLength: 1000,
        decoration: InputDecoration(
          hintText: 'نظر خود را بنویسید (لینک مجاز نیست)',
          suffixIcon: _sending
              ? const Padding(
                  padding: EdgeInsets.all(12),
                  child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)))
              : IconButton(icon: const Icon(Icons.send, color: AppColors.gold), onPressed: _send),
        ),
      ),
      cm.when(
        loading: () => const Padding(padding: EdgeInsets.all(16), child: DotsLoader()),
        error: (e, _) => ErrorRetry(
          message: ApiException.from(e).message,
          onRetry: () => ref.invalidate(socialCommentsProvider(widget.id)),
        ),
        data: (list) {
          if (list.isEmpty) {
            return const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: Text('هنوز نظری ثبت نشده؛ اولین نفر باشید.')),
            );
          }
          final top = list.where((c) => c.parentId == null).toList();
          final byParent = <int, List<SocialComment>>{};
          for (final c in list) {
            final p = c.parentId;
            if (p != null) byParent.putIfAbsent(p, () => []).add(c);
          }
          return Column(children: [
            for (final c in top) ...[
              _tile(c),
              for (final r in byParent[c.id] ?? const <SocialComment>[]) _tile(r, reply: true),
            ],
          ]);
        },
      ),
    ]);
  }
}
