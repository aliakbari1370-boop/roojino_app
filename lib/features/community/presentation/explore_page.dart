import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_text.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/section_header.dart';
import '../../social/presentation/auth_gate.dart';
import 'analysts_page.dart';
import 'community_providers.dart';
import 'community_widgets.dart';
import 'following_feed_page.dart';

/// تب «جامعه»: اکسپلورر گرید ۳ستونه مثل اینستاگرام.
class ExplorePage extends ConsumerStatefulWidget {
  const ExplorePage({super.key});

  @override
  ConsumerState<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends ConsumerState<ExplorePage> {
  final TextEditingController _q = TextEditingController();

  static const _types = <String?, String>{
    null: 'همه',
    'public': 'عمومی',
    'members': 'ویژه',
    'paid': 'پولی',
  };
  static const _sorts = <String, String>{
    'new': 'جدید',
    'top': 'محبوب',
    'views': 'پربازدید',
  };

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  Widget _chip(String label, bool sel, VoidCallback onTap) => Padding(
        padding: const EdgeInsetsDirectional.only(end: 6),
        child: ChoiceChip(
          label: Text(label),
          selected: sel,
          showCheckmark: false,
          selectedColor: AppColors.gold,
          labelStyle: TextStyle(color: sel ? AppColors.darkBg : null),
          onSelected: (_) => onTap(),
        ),
      );

  Future<void> _needLogin(Widget Function() page) async {
    if (!await ensureLoggedIn(context, ref)) return;
    if (!mounted) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page()));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final f = ref.watch(exploreFilterProvider);
    final st = ref.watch(exploreProvider);
    final ctrl = ref.read(exploreProvider.notifier);
    void setFilter(ExploreFilter v) => ref.read(exploreFilterProvider.notifier).state = v;
    final showTop = st.topAuthors.isNotEmpty && f.t == null && f.q.isEmpty && f.o == 'new';

    final headers = <Widget>[
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
          child: TextField(
            controller: _q,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'جست‌وجو در عنوان تحلیل‌ها',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: f.q.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        _q.clear();
                        setFilter(f.withQ(''));
                      },
                    ),
            ),
            onSubmitted: (v) => setFilter(f.withQ(v.trim())),
          ),
        ),
      ),
      SliverToBoxAdapter(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(children: [
            for (final e in _types.entries) _chip(e.value, f.t == e.key, () => setFilter(f.withT(e.key))),
            Container(width: 1, height: 22, margin: const EdgeInsets.symmetric(horizontal: 6), color: p.border),
            for (final e in _sorts.entries) _chip(e.value, f.o == e.key, () => setFilter(f.withO(e.key))),
          ]),
        ),
      ),
      if (showTop) ...[
        const SliverToBoxAdapter(
            child: SectionHeader(title: 'نویسندگان برتر', padding: EdgeInsets.fromLTRB(16, 12, 16, 6))),
        SliverToBoxAdapter(
          child: SizedBox(
            height: 92,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              itemCount: st.topAuthors.length,
              itemBuilder: (_, i) {
                final a = st.topAuthors[i];
                return InkWell(
                  borderRadius: BorderRadius.circular(AppTheme.radius),
                  onTap: () => openProfile(context, a.handle),
                  child: SizedBox(
                    width: 74,
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      AuthorAvatar(author: a, radius: 28),
                      const SizedBox(height: 4),
                      Text(a.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.style(AppText.tiny, color: p.text)),
                    ]),
                  ),
                );
              },
            ),
          ),
        ),
      ],
      const SliverToBoxAdapter(child: SizedBox(height: 8)),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('جامعه'),
        actions: [
          IconButton(
            tooltip: 'فید دنبال‌شده‌ها',
            icon: const Icon(Icons.dynamic_feed_outlined),
            onPressed: () => _needLogin(() => const FollowingFeedPage()),
          ),
          IconButton(
            tooltip: 'ذخیره‌شده‌ها',
            icon: const Icon(Icons.bookmark_border),
            onPressed: () => _needLogin(() => const FollowingFeedPage(saved: true)),
          ),
          IconButton(
            tooltip: 'رتبه‌ی تحلیل‌گران',
            icon: const Icon(Icons.emoji_events_outlined),
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute<void>(builder: (_) => const AnalystsPage())),
          ),
          IconButton(
            tooltip: 'پروفایل من',
            icon: const Icon(Icons.account_circle_outlined),
            onPressed: () => openMyProfile(context, ref),
          ),
        ],
      ),
      body: FeedScroller(
        state: st,
        headers: headers,
        onRefresh: ctrl.refresh,
        onLoadMore: ctrl.loadMore,
        onRetryMore: ctrl.retryMore,
        emptyText: 'تحلیلی با این فیلتر پیدا نشد.',
      ),
    );
  }
}
