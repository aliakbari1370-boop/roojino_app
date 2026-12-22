import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/price_format.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/rcard.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../bubble/presentation/bubble_page.dart';
import '../../calendar/presentation/calendar_page.dart';
import '../../compare/presentation/compare_page.dart';
import '../../detail/presentation/detail_page.dart';
import '../../news/presentation/analyses_page.dart';
import '../../news/presentation/news_detail_page.dart';
import '../../portfolio/data/portfolio_assistant.dart';
import '../../portfolio/presentation/portfolio_detail_page.dart';
import '../../portfolio/presentation/portfolio_list_page.dart';
import '../data/assistant_models.dart';
import 'assistant_providers.dart';

class AssistantPage extends ConsumerStatefulWidget {
  const AssistantPage({super.key, this.initialQuestion});

  /// اگر داده شود بعد از باز شدن صفحه خودکار پرسیده می‌شود.
  final String? initialQuestion;

  @override
  ConsumerState<AssistantPage> createState() => _AssistantPageState();
}

class _AssistantPageState extends ConsumerState<AssistantPage> {
  final _ctl = TextEditingController();
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    final q = widget.initialQuestion;
    if (q != null && q.trim().isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _send(q);
      });
    }
  }

  @override
  void dispose() {
    _ctl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send(String q) async {
    _ctl.clear();
    final f = ref.read(messagesProvider.notifier).send(q);
    _toEnd();
    await f;
    _toEnd();
  }

  void _toEnd() {
    Future<void>.delayed(const Duration(milliseconds: 120), () {
      if (!mounted || !_scroll.hasClients) return;
      _scroll.animateTo(_scroll.position.maxScrollExtent + 200,
          duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
    });
  }

  Future<void> _open(AsstCard c) async {
    final nav = Navigator.of(context);
    final u = c.u.split('?').first;
    final parts = u.split('/').where((e) => e.isNotEmpty).toList();
    void go(Widget w) =>
        nav.push(MaterialPageRoute<void>(builder: (_) => w));
    final pf = parsePortfolioCard(c);
    if (pf != null) {
      go(pf.id == null
          ? const PortfolioListPage()
          : PortfolioDetailPage(id: pf.id!, name: c.t));
    } else if (parts.length >= 2 && parts[0] == 'market') {
      go(DetailPage(slug: parts[1], title: c.t));
    } else if (parts.length >= 2 && parts[0] == 'news') {
      go(NewsDetailPage(slug: parts[1], title: c.t));
    } else if (parts.isNotEmpty && parts[0] == 'analysis') {
      go(const AnalysesPage());
    } else if (parts.isNotEmpty && parts[0] == 'compare') {
      go(const ComparePage());
    } else if (parts.isNotEmpty && parts[0] == 'bubble') {
      go(const BubblePage());
    } else if (parts.isNotEmpty && parts[0] == 'calendar') {
      go(const CalendarPage());
    } else {
      try {
        final url = c.u.startsWith('http')
            ? c.u
            : 'https://roojino.com${c.u.startsWith('/') ? '' : '/'}${c.u}';
        await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      } catch (_) {}
    }
  }

  Widget _card(AsstCard c) {
    final p = context.pal;
    final up = c.d == 'up';
    final down = c.d == 'down';
    final col = up ? AppColors.up : (down ? AppColors.down : p.subtext);
    return SizedBox(
      width: 220,
      child: RCard(
        margin: const EdgeInsetsDirectional.only(end: 8),
        padding: const EdgeInsets.all(12),
        onTap: () => _open(c),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('${c.i} ${c.t}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.bold(AppText.body, color: p.text)),
            const SizedBox(height: 2),
            Text(PriceFormat.toFa(c.s),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppText.style(AppText.caption, color: p.subtext)),
            const Spacer(),
            Row(children: [
              if (c.p != null)
                Expanded(
                    child: Text(PriceFormat.toFa(c.p!),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.bold(AppText.body, color: AppColors.gold))),
              if (c.c != null)
                Text('${up ? '▲' : (down ? '▼' : '')} ${PriceFormat.toFa(c.c!)}٪',
                    style: AppText.style(AppText.small, color: col)),
            ]),
            const SizedBox(height: 6),
            Text('باز کردن',
                style: AppText.bold(AppText.small, color: AppColors.gold)),
          ],
        ),
      ),
    );
  }

  Widget _bubble(ChatMsg m) {
    final p = context.pal;
    final user = m.role == 'user';
    final r = BorderRadius.circular(AppTheme.radius);
    return Align(
      alignment: user
          ? AlignmentDirectional.centerStart
          : AlignmentDirectional.centerEnd,
      child: ConstrainedBox(
        constraints:
            BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.88),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: user ? AppColors.gold : p.card,
            borderRadius: r,
            border: user ? null : Border.all(color: p.border),
            boxShadow: user ? null : p.shadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(PriceFormat.toFa(m.text),
                  style: AppText.style(AppText.body,
                      height: 1.8,
                      color: user ? AppColors.darkBg : p.text)),
              if (m.cards.isNotEmpty) ...[
                const SizedBox(height: 8),
                SizedBox(
                  height: 124,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: m.cards.length,
                    itemBuilder: (_, i) => _card(m.cards[i]),
                  ),
                ),
              ],
              if (m.failed && m.retryQ != null)
                TextButton.icon(
                  onPressed: () => _send(m.retryQ!),
                  icon: const Icon(Icons.refresh, size: 16),
                  label: const Text('تلاش مجدد'),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final msgs = ref.watch(messagesProvider);
    final loading = ref.watch(asstLoadingProvider);
    final chips = ref.watch(asstChipsProvider);
    final loggedIn = ref.watch(tokenProvider) != null;
    return Scaffold(
      appBar: AppBar(
        title: const Text('دستیار هوشمند'),
        actions: [
          IconButton(
            tooltip: 'پاک کردن گفتگو',
            icon: const Icon(Icons.delete_outline),
            onPressed: () => ref.read(messagesProvider.notifier).clear(),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              controller: _scroll,
              padding: const EdgeInsets.all(12),
              children: [
                for (final m in msgs) _bubble(m),
                if (loading)
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: p.card,
                        border: Border.all(color: p.border),
                        borderRadius: BorderRadius.circular(AppTheme.radius),
                      ),
                      child: const DotsLoader(),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (final c in chips)
                    ActionChip(
                      label: Text(c, style: const TextStyle(fontSize: AppText.small)),
                      onPressed: loading ? null : () => _send(c),
                    ),
                ],
              ),
            ),
          ),
          if (loggedIn)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    for (final q in buildPortfolioQuestions())
                      ActionChip(
                        avatar: const Icon(Icons.pie_chart_outline,
                            size: 16, color: AppColors.gold),
                        label: Text(q,
                            style: const TextStyle(fontSize: AppText.small)),
                        onPressed: loading ? null : () => _send(q),
                      ),
                  ],
                ),
              ),
            ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
              child: Row(children: [
                Expanded(
                  child: TextField(
                    controller: _ctl,
                    maxLength: 300,
                    textInputAction: TextInputAction.send,
                    onSubmitted: _send,
                    decoration: const InputDecoration(
                        hintText: 'سؤال خود را بنویسید…', counterText: ''),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  style: IconButton.styleFrom(
                      backgroundColor: AppColors.gold,
                      foregroundColor: AppColors.darkBg),
                  onPressed: loading ? null : () => _send(_ctl.text),
                  icon: const Icon(Icons.send),
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}
