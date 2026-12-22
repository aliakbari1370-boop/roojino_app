import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/price_format.dart';
import '../../../core/widgets/rcard.dart';
import '../../../core/widgets/skeleton.dart';
import '../../social/data/social_repository.dart';
import '../../social/presentation/auth_gate.dart';
import '../data/community_models.dart';
import 'community_providers.dart';
import 'community_widgets.dart';
import 'people_page.dart';
import 'profile_edit_page.dart';

/// پروفایل عمومی به سبک اینستاگرام: هدر، تب‌های نوع تحلیل و گرید.
class ProfilePage extends ConsumerStatefulWidget {
  const ProfilePage({super.key, required this.handle});
  final String handle;

  @override
  ConsumerState<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends ConsumerState<ProfilePage> {
  String? _t;

  ProfileArgs get _args => (handle: widget.handle, t: _t);

  Future<void> _follow(CommunityProfile pr) async {
    if (!await ensureLoggedIn(context, ref)) return;
    if (!mounted) return;
    try {
      final r = await ref.read(socialRepositoryProvider).follow(pr.author.handle);
      ref.read(profileProvider(_args).notifier).applyFollow(r.on, r.count);
    } catch (e) {
      showMsg(context, ApiException.from(e).message);
    }
  }

  Future<void> _edit() async {
    final ok = await Navigator.of(context)
        .push<bool>(MaterialPageRoute<bool>(builder: (_) => const ProfileEditPage()));
    if (ok == true && mounted) {
      ref.invalidate(profileProvider(_args));
      ref.invalidate(myProfileProvider);
    }
  }

  void _people(String kind) => Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => PeoplePage(handle: widget.handle, kind: kind)));

  Widget _stat(String value, String label, {VoidCallback? onTap}) {
    final p = context.pal;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radius),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(children: [
            Text(value, style: AppText.bold(AppText.title, color: p.text)),
            Text(label, style: AppText.style(AppText.small, color: p.subtext)),
          ]),
        ),
      ),
    );
  }

  Widget _header(CommunityProfile pr) {
    final p = context.pal;
    final a = pr.author;
    return RCard(
      margin: const EdgeInsets.fromLTRB(12, 10, 12, 6),
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          AuthorAvatar(author: a, radius: 38),
          const SizedBox(width: 8),
          _stat(PriceFormat.format(pr.count), 'تحلیل'),
          _stat(PriceFormat.format(pr.followers), 'دنبال‌کننده', onTap: () => _people('followers')),
          _stat(PriceFormat.format(pr.following), 'دنبال‌شونده', onTap: () => _people('following')),
        ]),
        const SizedBox(height: 10),
        AuthorName(author: a, size: AppText.bodyL),
        if (a.username != null)
          Text('@${a.username}',
              textDirection: TextDirection.ltr,
              style: AppText.style(AppText.small, color: p.subtext)),
        if (a.bio != null) ...[
          const SizedBox(height: 6),
          Text(a.bio!, style: AppText.style(AppText.body, color: p.text, height: 1.7)),
        ],
        const SizedBox(height: 6),
        Row(children: [
          const Icon(Icons.favorite, size: 14, color: AppColors.down),
          const SizedBox(width: 4),
          Text('${PriceFormat.format(pr.likes)} لایک دریافتی',
              style: AppText.style(AppText.small, color: p.subtext)),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: pr.mine
                ? OutlinedButton.icon(
                    onPressed: _edit,
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('ویرایش پروفایل'),
                  )
                : AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: pr.isFollowing
                        ? OutlinedButton.icon(
                            key: const ValueKey<String>('on'),
                            onPressed: () => _follow(pr),
                            icon: const Icon(Icons.check),
                            label: const Text('دنبال شده'),
                          )
                        : FilledButton.icon(
                            key: const ValueKey<String>('off'),
                            onPressed: () => _follow(pr),
                            icon: const Icon(Icons.person_add_alt_1_outlined),
                            label: const Text('دنبال کردن'),
                          ),
                  ),
          ),
          const SizedBox(width: 8),
          IconButton(
            tooltip: 'اشتراک پروفایل',
            icon: const Icon(Icons.share_outlined),
            onPressed: () {
              final url = pr.profileUrl.isEmpty ? 'https://roojino.com' : pr.profileUrl;
              Share.share('${a.name} در روژینو\n$url');
            },
          ),
        ]),
      ]),
    );
  }

  Widget _tabs(CommunityProfile pr) {
    final tabs = <String?, String>{
      null: 'همه',
      'public': 'عمومی (${PriceFormat.format(pr.countPublic)})',
      'members': 'ویژه (${PriceFormat.format(pr.countMembers)})',
      'paid': 'پولی (${PriceFormat.format(pr.countPaid)})',
      if (pr.mine) 'draft': 'پیش‌نویس',
    };
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(children: [
        for (final e in tabs.entries)
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 6),
            child: ChoiceChip(
              label: Text(e.value),
              selected: _t == e.key,
              showCheckmark: false,
              selectedColor: AppColors.gold,
              labelStyle: TextStyle(color: _t == e.key ? AppColors.darkBg : null),
              onSelected: (_) => setState(() => _t = e.key),
            ),
          ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final st = ref.watch(profileProvider(_args));
    final ctrl = ref.read(profileProvider(_args).notifier);
    final pr = st.profile;
    final headers = <Widget>[
      if (pr != null)
        SliverToBoxAdapter(child: _header(pr))
      else if (st.loading)
        const SliverToBoxAdapter(
          child: SkeletonPulse(
            child: Padding(
              padding: EdgeInsets.fromLTRB(12, 10, 12, 6),
              child: Skeleton(height: 190, radius: AppTheme.radius),
            ),
          ),
        ),
      if (pr != null) SliverToBoxAdapter(child: _tabs(pr)),
      const SliverToBoxAdapter(child: SizedBox(height: 6)),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(pr?.author.name ?? 'پروفایل')),
      body: FeedScroller(
        state: st,
        headers: headers,
        onRefresh: ctrl.refresh,
        onLoadMore: ctrl.loadMore,
        onRetryMore: ctrl.retryMore,
        emptyText: 'هنوز تحلیلی در این بخش نیست.',
      ),
    );
  }
}
