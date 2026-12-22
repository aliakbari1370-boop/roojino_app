import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/rcard.dart';
import '../../social/data/social_repository.dart';
import '../../social/presentation/auth_gate.dart';
import '../data/community_models.dart';
import 'community_providers.dart';
import 'community_widgets.dart';

/// فهرست دنبال‌کننده‌ها یا دنبال‌شونده‌های یک کاربر (حداکثر ۲۰۰).
class PeoplePage extends ConsumerStatefulWidget {
  const PeoplePage({super.key, required this.handle, required this.kind});
  final String handle;
  final String kind;

  @override
  ConsumerState<PeoplePage> createState() => _PeoplePageState();
}

class _PeoplePageState extends ConsumerState<PeoplePage> {
  final Map<int, bool> _follow = {};
  final Set<int> _busy = {};

  PeopleArgs get _args => (handle: widget.handle, kind: widget.kind);

  Future<void> _toggle(CommunityAuthor a) async {
    if (_busy.contains(a.id)) return;
    if (!await ensureLoggedIn(context, ref)) return;
    if (!mounted) return;
    setState(() => _busy.add(a.id));
    try {
      final r = await ref.read(socialRepositoryProvider).follow(a.handle);
      if (mounted) setState(() => _follow[a.id] = r.on);
    } catch (e) {
      showMsg(context, ApiException.from(e).message);
    } finally {
      if (mounted) setState(() => _busy.remove(a.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final res = ref.watch(peopleProvider(_args));
    return Scaffold(
      appBar: AppBar(
          title: Text(widget.kind == 'followers' ? 'دنبال‌کنندگان' : 'دنبال‌شوندگان')),
      body: res.when(
        loading: () => const SkeletonList(),
        error: (e, _) => ErrorRetry(
          message: ApiException.from(e).message,
          onRetry: () => ref.invalidate(peopleProvider(_args)),
        ),
        data: (list) => RefreshIndicator(
          color: AppColors.gold,
          onRefresh: () async {
            ref.invalidate(peopleProvider(_args));
            try {
              await ref.read(peopleProvider(_args).future);
            } catch (_) {}
          },
          child: list.isEmpty
              ? ListView(children: const [
                  SizedBox(height: 120),
                  SizedBox(height: 260, child: EmptyState('فهرست خالی است.', icon: Icons.people_outline)),
                ])
              : ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(12),
                  itemCount: list.length,
                  itemBuilder: (_, i) {
                    final a = list[i];
                    final on = _follow[a.id] ?? a.isFollowing;
                    return RCard(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      onTap: () => openProfile(context, a.handle),
                      child: Row(children: [
                        AuthorAvatar(author: a),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            AuthorName(author: a),
                            if (a.username != null)
                              Text('@${a.username}',
                                  textDirection: TextDirection.ltr,
                                  style: AppText.style(AppText.caption, color: p.subtext)),
                          ]),
                        ),
                        if (!a.me)
                          on
                              ? OutlinedButton(
                                  onPressed: _busy.contains(a.id) ? null : () => _toggle(a),
                                  child: const Text('دنبال شده'))
                              : FilledButton(
                                  onPressed: _busy.contains(a.id) ? null : () => _toggle(a),
                                  child: const Text('دنبال کردن')),
                      ]),
                    );
                  },
                ),
        ),
      ),
    );
  }
}
