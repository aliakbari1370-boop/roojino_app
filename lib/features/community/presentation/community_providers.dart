import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../auth/presentation/auth_providers.dart';
import '../data/community_models.dart';
import '../data/community_repository.dart';

/// فیلترهای اکسپلورر: t نوع (public/members/paid)، o مرتب‌سازی (new/top/views)، s نماد، q جست‌وجو.
class ExploreFilter {
  const ExploreFilter({this.t, this.o = 'new', this.s, this.q = ''});
  final String? t;
  final String o;
  final String? s;
  final String q;

  ExploreFilter withT(String? v) => ExploreFilter(t: v, o: o, s: s, q: q);
  ExploreFilter withO(String v) => ExploreFilter(t: t, o: v, s: s, q: q);
  ExploreFilter withQ(String v) => ExploreFilter(t: t, o: o, s: s, q: v);

  @override
  bool operator ==(Object other) =>
      other is ExploreFilter && other.t == t && other.o == o && other.s == s && other.q == q;

  @override
  int get hashCode => Object.hash(t, o, s, q);
}

final exploreFilterProvider = StateProvider<ExploreFilter>((ref) => const ExploreFilter());

/// وضعیت یک فید بی‌نهایت.
class FeedState {
  const FeedState({
    this.items = const [],
    this.loading = true,
    this.loadingMore = false,
    this.moreFailed = false,
    this.error,
    this.hasMore = false,
    this.nextPage = 2,
    this.empty,
    this.topAuthors = const [],
    this.profile,
  });

  final List<CommunityItem> items;
  final bool loading;
  final bool loadingMore;
  final bool moreFailed;
  final String? error;
  final bool hasMore;
  final int nextPage;
  final String? empty;
  final List<CommunityAuthor> topAuthors;
  final CommunityProfile? profile;

  FeedState copyWith({
    List<CommunityItem>? items,
    bool? loading,
    bool? loadingMore,
    bool? moreFailed,
    String? error,
    bool clearError = false,
    bool? hasMore,
    int? nextPage,
    CommunityProfile? profile,
  }) =>
      FeedState(
        items: items ?? this.items,
        loading: loading ?? this.loading,
        loadingMore: loadingMore ?? this.loadingMore,
        moreFailed: moreFailed ?? this.moreFailed,
        error: clearError ? null : (error ?? this.error),
        hasMore: hasMore ?? this.hasMore,
        nextPage: nextPage ?? this.nextPage,
        empty: empty,
        topAuthors: topAuthors,
        profile: profile ?? this.profile,
      );
}

typedef FeedLoader = Future<CommunityPage> Function(int page);

class FeedController extends StateNotifier<FeedState> {
  FeedController(this._load) : super(const FeedState()) {
    refresh();
  }

  final FeedLoader _load;

  Future<void> refresh() async {
    state = state.copyWith(loading: state.items.isEmpty, clearError: true, moreFailed: false);
    try {
      final p = await _load(1);
      if (!mounted) return;
      state = FeedState(
        items: p.items,
        loading: false,
        hasMore: p.hasMore,
        nextPage: p.nextPage ?? 2,
        empty: p.empty,
        topAuthors: p.topAuthors,
        profile: p.profile,
      );
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(loading: false, error: ApiException.from(e).message);
    }
  }

  Future<void> loadMore() async {
    if (state.loading || state.loadingMore || !state.hasMore || state.moreFailed) return;
    state = state.copyWith(loadingMore: true);
    try {
      final p = await _load(state.nextPage);
      if (!mounted) return;
      final seen = state.items.map((e) => e.id).toSet();
      state = FeedState(
        items: [...state.items, ...p.items.where((e) => !seen.contains(e.id))],
        loading: false,
        hasMore: p.hasMore,
        nextPage: p.nextPage ?? state.nextPage + 1,
        empty: state.empty,
        topAuthors: state.topAuthors,
        profile: state.profile,
      );
    } catch (_) {
      if (!mounted) return;
      state = state.copyWith(loadingMore: false, moreFailed: true);
    }
  }

  void retryMore() {
    state = state.copyWith(moreFailed: false);
    loadMore();
  }

  /// بعد از دنبال‌کردن، شمارنده‌ها را بدون بارگذاری دوباره به‌روز می‌کند.
  void applyFollow(bool on, int followers) {
    final p = state.profile;
    if (p == null) return;
    state = state.copyWith(profile: p.copyWith(isFollowing: on, followers: followers));
  }
}

final exploreProvider = StateNotifierProvider.autoDispose<FeedController, FeedState>((ref) {
  final f = ref.watch(exploreFilterProvider);
  ref.watch(tokenProvider);
  final repo = ref.read(communityRepositoryProvider);
  return FeedController((page) => repo.explore(t: f.t, o: f.o, s: f.s, q: f.q, page: page));
});

final followingProvider = StateNotifierProvider.autoDispose<FeedController, FeedState>((ref) {
  ref.watch(tokenProvider);
  final repo = ref.read(communityRepositoryProvider);
  return FeedController(repo.followingFeed);
});

final savedProvider = StateNotifierProvider.autoDispose<FeedController, FeedState>((ref) {
  ref.watch(tokenProvider);
  final repo = ref.read(communityRepositoryProvider);
  return FeedController(repo.savedFeed);
});

typedef ProfileArgs = ({String handle, String? t});

final profileProvider =
    StateNotifierProvider.autoDispose.family<FeedController, FeedState, ProfileArgs>((ref, a) {
  ref.watch(tokenProvider);
  final repo = ref.read(communityRepositoryProvider);
  return FeedController((page) => repo.profile(a.handle, page: page, t: a.t));
});

final analystsProvider =
    FutureProvider.autoDispose.family<AnalystsResult, String>((ref, g) {
  return ref.read(communityRepositoryProvider).analysts(g);
});

typedef PeopleArgs = ({String handle, String kind});

final peopleProvider =
    FutureProvider.autoDispose.family<List<CommunityAuthor>, PeopleArgs>((ref, a) {
  ref.watch(tokenProvider);
  return ref.read(communityRepositoryProvider).people(a.handle, a.kind);
});

final myProfileProvider = FutureProvider.autoDispose<MyProfile>((ref) {
  ref.watch(tokenProvider);
  return ref.read(communityRepositoryProvider).myProfile();
});
