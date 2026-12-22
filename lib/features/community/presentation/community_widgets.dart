import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/price_format.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/skeleton.dart';
import '../../social/data/social_repository.dart';
import '../../social/presentation/analysis_detail_v2_page.dart';
import '../../social/presentation/auth_gate.dart';
import '../data/community_models.dart';
import '../data/community_repository.dart';
import 'community_providers.dart';
import 'profile_page.dart';

Color _hsl(int seed, double shift, double sat, double light) =>
    HSLColor.fromAHSL(1, ((seed * 53 + shift) % 360).toDouble(), sat, light).toColor();

/// آواتار گرد؛ اگر عکس نبود یا نیامد، حرف اول روی رنگ ثابت.
class AuthorAvatar extends StatelessWidget {
  const AuthorAvatar({super.key, required this.author, this.radius = 22});
  final CommunityAuthor author;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final url = author.avatarUrl;
    return CircleAvatar(
      radius: radius,
      backgroundColor: _hsl(author.id, 0, 0.5, 0.36),
      foregroundImage: url == null ? null : NetworkImage(url),
      onForegroundImageError: url == null ? null : (_, __) {},
      child: Text(author.initial,
          style: AppText.bold(radius * 0.8, color: AppColors.darkText)),
    );
  }
}

/// نام + تیک تأیید.
class AuthorName extends StatelessWidget {
  const AuthorName({super.key, required this.author, this.size = AppText.body});
  final CommunityAuthor author;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Flexible(
        child: Text(author.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.bold(size, color: p.text)),
      ),
      if (author.verified) ...[
        const SizedBox(width: 4),
        Icon(Icons.verified, size: size + 2, color: AppColors.gold),
      ],
    ]);
  }
}

/// پروفایل خودم را باز می‌کند (اگر وارد نشده، اول صفحه‌ی ورود).
Future<void> openMyProfile(BuildContext context, WidgetRef ref) async {
  if (!await ensureLoggedIn(context, ref)) return;
  if (!context.mounted) return;
  try {
    final me = await ref.read(communityRepositoryProvider).myProfile();
    if (!context.mounted) return;
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => ProfilePage(handle: me.handle)));
  } catch (e) {
    showMsg(context, ApiException.from(e).message);
  }
}

void openProfile(BuildContext context, String handle) {
  Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => ProfilePage(handle: handle)));
}

/// تایل مربعی اینستاگرامی. تپ → جزئیات تحلیل (Hero روی عنوان)، آیکون ذخیره روی تایل.
class CommunityTile extends ConsumerStatefulWidget {
  const CommunityTile({super.key, required this.item});
  final CommunityItem item;

  @override
  ConsumerState<CommunityTile> createState() => _CommunityTileState();
}

class _CommunityTileState extends ConsumerState<CommunityTile> {
  late bool _marked = widget.item.bookmarked;
  bool _busy = false;

  Future<void> _toggle() async {
    if (_busy) return;
    if (!await ensureLoggedIn(context, ref)) return;
    if (!mounted) return;
    _busy = true;
    try {
      final on = await ref.read(socialRepositoryProvider).bookmark(widget.item.id);
      if (mounted) setState(() => _marked = on);
    } catch (e) {
      showMsg(context, ApiException.from(e).message);
    } finally {
      _busy = false;
    }
  }

  IconData _visIcon(String v) {
    switch (v) {
      case 'paid':
        return Icons.lock_outline;
      case 'members':
        return Icons.group_outlined;
      case 'draft':
        return Icons.edit_outlined;
      default:
        return Icons.public;
    }
  }

  @override
  Widget build(BuildContext context) {
    final it = widget.item;
    final tag = 'an-${it.id}';
    final shade = AppColors.darkBg.withOpacity(0.72);
    final hasCover = it.cover != null;
    final gradient = Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [_hsl(it.id, 0, 0.55, 0.38), _hsl(it.id, 60, 0.6, 0.26)],
        ),
      ),
      padding: const EdgeInsets.all(8),
      alignment: Alignment.center,
      child: hasCover
          ? null
          : Hero(
              tag: tag,
              child: Material(
                type: MaterialType.transparency,
                child: Text(it.title,
                    maxLines: 4,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.bold(AppText.small, color: AppColors.darkText, height: 1.5)),
              ),
            ),
    );
    final lockLabel = it.level == 'login'
        ? 'ورود برای مشاهده'
        : (it.price > 0 ? 'خرید ${PriceFormat.format(it.price)}' : 'قفل');

    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Stack(fit: StackFit.expand, children: [
        if (hasCover)
          Image.network(
            it.cover!,
            fit: BoxFit.cover,
            cacheWidth: 360,
            errorBuilder: (_, __, ___) => gradient,
            loadingBuilder: (c, w, prog) => prog == null ? w : gradient,
          )
        else
          gradient,
        if (it.locked)
          Container(
            color: AppColors.darkBg.withOpacity(0.4),
            alignment: Alignment.center,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.lock, color: AppColors.gold, size: 24),
              const SizedBox(height: 4),
              Text(lockLabel,
                  textAlign: TextAlign.center,
                  style: AppText.bold(AppText.tiny, color: AppColors.darkText)),
            ]),
          ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Container(
            padding: const EdgeInsets.fromLTRB(6, 14, 6, 5),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [AppColors.darkBg.withOpacity(0), shade],
              ),
            ),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (hasCover)
                Hero(
                  tag: tag,
                  child: Material(
                    type: MaterialType.transparency,
                    child: Text(it.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.bold(AppText.tiny, color: AppColors.darkText)),
                  ),
                ),
              const SizedBox(height: 2),
              Row(children: [
                const Icon(Icons.favorite, size: 11, color: AppColors.down),
                const SizedBox(width: 2),
                Text(PriceFormat.format(it.likesCount),
                    style: AppText.style(AppText.tiny, color: AppColors.darkText)),
                const SizedBox(width: 8),
                const Icon(Icons.visibility_outlined, size: 11, color: AppColors.darkText),
                const SizedBox(width: 2),
                Flexible(
                  child: Text(PriceFormat.format(it.views),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.style(AppText.tiny, color: AppColors.darkText)),
                ),
              ]),
            ]),
          ),
        ),
        Positioned.fill(
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) =>
                      AnalysisDetailV2Page(id: it.id, title: it.title, heroTag: tag))),
            ),
          ),
        ),
        Positioned(
          top: 4,
          left: 4,
          child: Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(color: shade, shape: BoxShape.circle),
            child: Icon(it.hasVideo ? Icons.videocam_outlined : _visIcon(it.visibility),
                size: 13, color: AppColors.darkText),
          ),
        ),
        Positioned(
          top: 0,
          right: 0,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _toggle,
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Icon(_marked ? Icons.bookmark : Icons.bookmark_border,
                  size: 20, color: _marked ? AppColors.gold : AppColors.darkText),
            ),
          ),
        ),
      ]),
    );
  }
}

/// اسکرول مشترک فید گرید: لودینگ اسکلتی، خطا، خالی، اسکرول بی‌نهایت و pull-to-refresh.
class FeedScroller extends StatefulWidget {
  const FeedScroller({
    super.key,
    required this.state,
    required this.onRefresh,
    required this.onLoadMore,
    required this.onRetryMore,
    this.headers = const [],
    this.emptyText = 'موردی برای نمایش نیست.',
    this.emptyIcon = Icons.grid_view_outlined,
    this.emptyActionLabel,
    this.onEmptyAction,
  });

  final FeedState state;
  final Future<void> Function() onRefresh;
  final VoidCallback onLoadMore;
  final VoidCallback onRetryMore;
  final List<Widget> headers;
  final String emptyText;
  final IconData emptyIcon;
  final String? emptyActionLabel;
  final VoidCallback? onEmptyAction;

  @override
  State<FeedScroller> createState() => _FeedScrollerState();
}

class _FeedScrollerState extends State<FeedScroller> {
  static const int _first = 6;
  static const int _step = 3;

  final ScrollController _c = ScrollController();
  int _visible = _first;

  @override
  void didUpdateWidget(covariant FeedScroller old) {
    super.didUpdateWidget(old);
    // با تغییر فیلتر یا لیست خالی، دوباره از ۶ مورد شروع کن.
    if (widget.state.items.isEmpty && _visible != _first) _visible = _first;
  }

  void _showMore() {
    final s = widget.state;
    setState(() => _visible += _step);
    // اگر موردهای بارگذاری‌شده کم آمد و صفحه‌ی بعدی هست، همان لحظه بگیر.
    if (_visible > s.items.length && s.hasMore && !s.loadingMore) widget.onLoadMore();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final slivers = <Widget>[...widget.headers];
    final shown = s.items.length < _visible ? s.items.length : _visible;
    if (s.loading && s.items.isEmpty) {
      slivers.add(SliverToBoxAdapter(
        child: SkeletonPulse(
          child: GridView.count(
            crossAxisCount: 3,
            mainAxisSpacing: 3,
            crossAxisSpacing: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.all(3),
            children: List.generate(12, (_) => const Skeleton(radius: 8)),
          ),
        ),
      ));
    } else if (s.error != null && s.items.isEmpty) {
      slivers.add(SliverFillRemaining(
        hasScrollBody: false,
        child: ErrorRetry(message: s.error!, onRetry: () => widget.onRefresh()),
      ));
    } else if (s.items.isEmpty) {
      slivers.add(SliverFillRemaining(
        hasScrollBody: false,
        child: EmptyState(s.empty ?? widget.emptyText,
            icon: widget.emptyIcon,
            actionLabel: widget.emptyActionLabel,
            onAction: widget.onEmptyAction),
      ));
    } else {
      slivers.add(SliverPadding(
        padding: const EdgeInsets.all(3),
        sliver: SliverGrid(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 3,
            crossAxisSpacing: 3,
          ),
          delegate: SliverChildBuilderDelegate(
            (c, i) => CommunityTile(key: ValueKey<int>(s.items[i].id), item: s.items[i]),
            childCount: shown,
          ),
        ),
      ));
      final canMore = _visible < s.items.length || s.hasMore;
      if (s.loadingMore) {
        slivers.add(const SliverToBoxAdapter(
            child: Padding(padding: EdgeInsets.all(16), child: DotsLoader())));
      } else if (s.moreFailed) {
        slivers.add(SliverToBoxAdapter(
          child: Center(
            child: TextButton.icon(
              onPressed: widget.onRetryMore,
              icon: const Icon(Icons.refresh),
              label: const Text('تلاش مجدد'),
            ),
          ),
        ));
      } else if (canMore) {
        slivers.add(SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
            child: Center(
              child: OutlinedButton.icon(
                onPressed: _showMore,
                icon: const Icon(Icons.expand_more_rounded),
                label: const Text('تحلیل‌های بیشتر'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.gold,
                  side: const BorderSide(color: AppColors.gold),
                  minimumSize: const Size(180, 46),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
              ),
            ),
          ),
        ));
      }
    }
    return RefreshIndicator(
      color: AppColors.gold,
      onRefresh: widget.onRefresh,
      child: CustomScrollView(
        controller: _c,
        cacheExtent: 250,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: slivers,
      ),
    );
  }
}
