import '../../../core/utils/analysis_media_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/cached_fetch.dart';

String _s(dynamic v) => v == null ? '' : '$v';
int _i(dynamic v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;

class NewsItem {
  const NewsItem({
    required this.id,
    required this.slug,
    required this.title,
    required this.category,
    required this.excerpt,
    required this.publishedAtIso,
    this.image,
  });
  final int id;
  final String slug;
  final String title;
  final String category;
  final String excerpt;
  final String publishedAtIso;
  final String? image;

  factory NewsItem.fromJson(Map<String, dynamic> j) => NewsItem(
        id: _i(j['id']),
        slug: _s(j['slug']),
        title: _s(j['title']),
        category: _s(j['category']),
        excerpt: _s(j['excerpt']),
        publishedAtIso: _s(j['published_at_iso']),
        image: (j['image'] is String && (j['image'] as String).isNotEmpty)
            ? j['image'] as String
            : null,
      );
}

class NewsDetail extends NewsItem {
  const NewsDetail({
    required super.id,
    required super.slug,
    required super.title,
    required super.category,
    required super.excerpt,
    required super.publishedAtIso,
    super.image,
    required this.body,
  });
  final String body;

  factory NewsDetail.fromJson(Map<String, dynamic> j) {
    final n = NewsItem.fromJson(j);
    return NewsDetail(
      id: n.id,
      slug: n.slug,
      title: n.title,
      category: n.category,
      excerpt: n.excerpt,
      publishedAtIso: n.publishedAtIso,
      image: n.image,
      body: _s(j['body']),
    );
  }
}

class NewsPageResult {
  const NewsPageResult(this.items, this.lastPage, this.isCached, this.savedAt);
  final List<NewsItem> items;
  final int lastPage;
  final bool isCached;
  final DateTime? savedAt;
}

class NewsDetailResult {
  const NewsDetailResult(this.detail, this.isCached);
  final NewsDetail detail;
  final bool isCached;
}

class AnalysisItem {
  const AnalysisItem({
    required this.id,
    required this.title,
    required this.teaser,
    required this.visibility,
    required this.userName,
    required this.likesCount,
    required this.updatedAtIso,
    this.body,
    this.locked = false,
    this.media = const <AnalysisMediaItem>[],
  });
  final List<AnalysisMediaItem> media;
  final int id;
  final String title;
  final String teaser;
  final String visibility;
  final String userName;
  final int likesCount;
  final String updatedAtIso;
  final String? body;
  final bool locked;

  factory AnalysisItem.fromJson(Map<String, dynamic> j) {
    final vis = _s(j['visibility']);
    return AnalysisItem(
      id: _i(j['id']),
      title: _s(j['title']),
      teaser: _s(j['teaser']),
      visibility: vis,
      userName: _s(j['user_name']),
      likesCount: _i(j['likes_count']),
      updatedAtIso: _s(j['updated_at_iso']),
      body: j['body'] is String ? j['body'] as String : null,
      locked: j['locked'] == true || vis == 'paid',
      media: AnalysisMediaItem.listFrom(j['media']),
    );
  }
}

class AnalysesResult {
  const AnalysesResult(this.items, this.isCached, this.savedAt);
  final List<AnalysisItem> items;
  final bool isCached;
  final DateTime? savedAt;
}

List<T> _list<T>(
    Map<String, dynamic> json, T Function(Map<String, dynamic>) f) {
  final d = json['data'];
  if (d is! List) return <T>[];
  return d
      .whereType<Map>()
      .map((e) => f(Map<String, dynamic>.from(e)))
      .toList();
}

class NewsRepository {
  NewsRepository(this._client);
  final ApiClient _client;

  Future<NewsPageResult> fetchNews({int page = 1}) async {
    final r = await fetchCached(_client, '/news', 'news_list_page$page',
        query: {'page': page});
    final meta = r.json['meta'];
    final last = meta is Map ? _i(meta['last_page']) : 1;
    return NewsPageResult(_list(r.json, NewsItem.fromJson),
        last < 1 ? 1 : last, r.isCached, r.savedAt);
  }

  Future<NewsDetailResult> fetchDetail(String slug) async {
    final r = await fetchCached(
        _client, '/news/${Uri.encodeComponent(slug)}', 'news_detail_$slug');
    final d = r.json['data'];
    if (d is! Map) throw ApiException('خبر پیدا نشد');
    return NewsDetailResult(
        NewsDetail.fromJson(Map<String, dynamic>.from(d)), r.isCached);
  }
}

class AnalysisRepository {
  AnalysisRepository(this._client);
  final ApiClient _client;

  Future<AnalysesResult> fetchAnalyses() async {
    final r = await fetchCached(_client, '/analyses', 'analyses_list');
    return AnalysesResult(
        _list(r.json, AnalysisItem.fromJson), r.isCached, r.savedAt);
  }

  /// صفحه‌های بعدی لیست تحلیل (برای دکمه‌ی «تحلیل بیشتر»).
  Future<List<AnalysisItem>> fetchAnalysesPage(int page) async {
    final r = await fetchCached(_client, '/analyses', 'analyses_list_p$page',
        query: {'page': page});
    return _list(r.json, AnalysisItem.fromJson);
  }

  Future<AnalysisItem> fetchAnalysis(int id) async {
    final r = await fetchCached(_client, '/analyses/$id', 'analysis_$id');
    final d = r.json['data'];
    if (d is! Map) throw ApiException('تحلیل پیدا نشد');
    return AnalysisItem.fromJson(Map<String, dynamic>.from(d));
  }
}

final newsRepositoryProvider = Provider<NewsRepository>(
    (ref) => NewsRepository(ref.watch(apiClientProvider)));
final analysisRepositoryProvider = Provider<AnalysisRepository>(
    (ref) => AnalysisRepository(ref.watch(apiClientProvider)));
