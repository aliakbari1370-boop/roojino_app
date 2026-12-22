import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_constants.dart';
import '../../../core/utils/json_utils.dart';

class SearchItem {
  const SearchItem({
    required this.t,
    required this.u,
    required this.s,
    required this.i,
    this.slug,
    this.p,
    this.c,
    this.d,
  });

  final String t; // عنوان
  final String u; // آدرس نسبی روی سایت
  final String s; // زیرعنوان
  final String i; // آیکون (ایموجی)
  final String? slug;
  final String? p; // قیمت (فارسی از سرور)
  final String? c; // درصد (فارسی از سرور، بدون علامت)
  final String? d; // up / down / flat

  factory SearchItem.fromJson(Map<String, dynamic> j) => SearchItem(
        t: jStr(j['t']),
        u: jStr(j['u']),
        s: jStr(j['s']),
        i: jStr(j['i']),
        slug: j['slug'] == null ? null : jStr(j['slug']),
        p: j['p'] == null ? null : jStr(j['p']),
        c: j['c'] == null ? null : jStr(j['c']),
        d: j['d'] == null ? null : jStr(j['d']),
      );
}

class SearchGroup {
  const SearchGroup({required this.key, required this.title, required this.items});
  final String key;
  final String title;
  final List<SearchItem> items;

  factory SearchGroup.fromJson(Map<String, dynamic> j) => SearchGroup(
        key: jStr(j['key']),
        title: jStr(j['title']),
        items: jList(j['items'])
            .whereType<Map>()
            .map((e) => SearchItem.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
      );
}

class SearchResult {
  const SearchResult({
    required this.q,
    required this.groups,
    required this.isCached,
    required this.savedAt,
  });
  final String q;
  final List<SearchGroup> groups;
  final bool isCached;
  final DateTime? savedAt;
}

class TrendCard {
  const TrendCard({
    required this.slug,
    required this.name,
    required this.price,
    required this.change,
    required this.percent,
    required this.unit,
    required this.timeFa,
    required this.hits,
  });
  final String slug;
  final String name;
  final double price;
  final double change;
  final double percent;
  final String unit;
  final String timeFa;
  final int? hits;

  factory TrendCard.fromJson(Map<String, dynamic> j) => TrendCard(
        slug: jStr(j['slug']),
        name: jStr(j['name']),
        price: jNum(j['price']),
        change: jNum(j['change']),
        percent: jNum(j['percent']),
        unit: jStr(j['unit']),
        timeFa: jStr(j['time_fa']),
        hits: j['hits'] == null ? null : jInt(j['hits']),
      );
}

class TrendTerm {
  const TrendTerm({required this.t, required this.h});
  final String t;
  final int h;
}

class TrendResult {
  const TrendResult({
    required this.d,
    required this.cards,
    required this.terms,
    required this.fallback,
    required this.isCached,
    required this.savedAt,
  });
  final int d;
  final List<TrendCard> cards;
  final List<TrendTerm> terms;
  final bool fallback;
  final bool isCached;
  final DateTime? savedAt;
}

class SearchRepository {
  SearchRepository(this._client);
  final ApiClient _client;

  Box<dynamic>? get _box => Hive.isBoxOpen(ApiConstants.cacheBox)
      ? Hive.box<dynamic>(ApiConstants.cacheBox)
      : null;

  Future<void> _save(String key, Map<String, dynamic> json) async {
    try {
      await _box?.put(key, {
        'json': json,
        'savedAt': DateTime.now().toIso8601String(),
      });
    } catch (_) {}
  }

  Map<String, dynamic>? _read(String key, void Function(DateTime?) onTime) {
    try {
      final v = _box?.get(key);
      if (v is! Map) return null;
      onTime(DateTime.tryParse('${v['savedAt'] ?? ''}'));
      return jMap(v['json']);
    } catch (_) {
      return null;
    }
  }

  SearchResult _parseSearch(String q, Map<String, dynamic> j,
      {required bool cached, DateTime? savedAt}) {
    final groups = jList(j['groups'])
        .whereType<Map>()
        .map((e) => SearchGroup.fromJson(Map<String, dynamic>.from(e)))
        .where((g) => g.items.isNotEmpty)
        .toList();
    return SearchResult(q: q, groups: groups, isCached: cached, savedAt: savedAt);
  }

  Future<SearchResult> fetchSearch(String q) async {
    final query = q.trim();
    final key = 'search_${query.toLowerCase()}';
    try {
      final json = await _client.getJson('/search',
          query: {'q': query, 'limit': 24});
      await _save(key, json);
      return _parseSearch(query, json, cached: false, savedAt: DateTime.now());
    } catch (e) {
      DateTime? at;
      final cached = _read(key, (t) => at = t);
      if (cached != null) {
        return _parseSearch(query, cached, cached: true, savedAt: at);
      }
      throw ApiException.from(e);
    }
  }

  TrendResult _parseTrend(int d, Map<String, dynamic> j,
      {required bool cached, DateTime? savedAt}) {
    return TrendResult(
      d: d,
      cards: jList(j['cards'])
          .whereType<Map>()
          .map((e) => TrendCard.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      terms: jList(j['terms'])
          .whereType<Map>()
          .map((e) => TrendTerm(t: jStr(e['t']), h: jInt(e['h'])))
          .toList(),
      fallback: j['fallback'] == true,
      isCached: cached,
      savedAt: savedAt,
    );
  }

  Future<TrendResult> fetchTrending(int d) async {
    final days = (d == 1 || d == 7 || d == 30) ? d : 7;
    final key = 'trending_$days';
    try {
      final json = await _client.getJson('/trending', query: {'d': days});
      await _save(key, json);
      return _parseTrend(days, json, cached: false, savedAt: DateTime.now());
    } catch (e) {
      DateTime? at;
      final cached = _read(key, (t) => at = t);
      if (cached != null) {
        return _parseTrend(days, cached, cached: true, savedAt: at);
      }
      throw ApiException.from(e);
    }
  }
}

final searchRepositoryProvider = Provider<SearchRepository>(
  (ref) => SearchRepository(ref.watch(apiClientProvider)),
);
