import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_constants.dart';
import '../../../core/widget/home_widget_service.dart';
import 'market_model.dart';

class MarketResult {
  const MarketResult({
    required this.list,
    required this.isCached,
    required this.savedAt,
    required this.timeFa,
  });

  final List<Market> list;
  final bool isCached;
  final DateTime? savedAt;
  final String timeFa;
}

class MarketRepository {
  MarketRepository(this._client);

  final ApiClient _client;

  String _key(String? group) => 'markets_${group ?? 'all'}';

  Box<dynamic>? get _box =>
      Hive.isBoxOpen(ApiConstants.cacheBox)
          ? Hive.box<dynamic>(ApiConstants.cacheBox)
          : null;

  Future<MarketResult> fetchMarkets({String? group}) async {
    try {
      final json = await _client.getJson(
        '/markets',
        query: group == null ? null : {'group': group},
      );
      final raw = json['data'];
      final rows = raw is List ? raw : const [];
      final list = rows
          .whereType<Map>()
          .map((e) => Market.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      final now = DateTime.now();
      final timeFa = '${json['time'] ?? ''}';
      try {
        await _box?.put(_key(group), {
          'list': list.map((e) => e.toJson()).toList(),
          'savedAt': now.toIso8601String(),
          'time': timeFa,
        });
      } catch (_) {}
      HomeWidgetService.updatePrices(list);
      return MarketResult(
        list: list,
        isCached: false,
        savedAt: now,
        timeFa: list.isNotEmpty ? list.first.timeFa : timeFa,
      );
    } catch (e) {
      final cached = readCache(group);
      if (cached != null) return cached;
      throw ApiException.from(e);
    }
  }

  MarketResult? readCache(String? group) {
    try {
      final v = _box?.get(_key(group));
      if (v is! Map) return null;
      final l = v['list'];
      if (l is! List || l.isEmpty) return null;
      final list = l
          .whereType<Map>()
          .map((e) => Market.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      return MarketResult(
        list: list,
        isCached: true,
        savedAt: DateTime.tryParse('${v['savedAt'] ?? ''}'),
        timeFa: list.first.timeFa,
      );
    } catch (_) {
      return null;
    }
  }
}

final marketRepositoryProvider = Provider<MarketRepository>(
  (ref) => MarketRepository(ref.watch(apiClientProvider)),
);
