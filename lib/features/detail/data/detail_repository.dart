import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_constants.dart';
import '../../market/data/market_model.dart';
import 'candle_model.dart';

const List<String> kRanges = ['1d', '1w', '1m', '3m', '6m', '1y', '2y', '5y', 'all'];

class DetailResult {
  const DetailResult(this.market, this.isCached, this.savedAt);
  final Market market;
  final bool isCached;
  final DateTime? savedAt;
}

class ChartResult {
  const ChartResult(this.candles, this.isCached, this.savedAt);
  final List<Candle> candles;
  final bool isCached;
  final DateTime? savedAt;
}

class DetailRepository {
  DetailRepository(this._client);
  final ApiClient _client;

  Box<dynamic>? get _box => Hive.isBoxOpen(ApiConstants.cacheBox)
      ? Hive.box<dynamic>(ApiConstants.cacheBox)
      : null;

  Future<DetailResult> fetchDetail(String slug) async {
    final key = 'detail_$slug';
    try {
      final json = await _client.getJson('/market/$slug');
      final data = json['data'];
      if (data is! Map) throw ApiException('پاسخ سرور نامعتبر است.');
      final m = Market.fromJson(Map<String, dynamic>.from(data));
      final now = DateTime.now();
      try {
        await _box?.put(key, {
          'item': Map<String, dynamic>.from(data),
          'savedAt': now.toIso8601String(),
        });
      } catch (_) {}
      return DetailResult(m, false, now);
    } catch (e) {
      try {
        final v = _box?.get(key);
        if (v is Map && v['item'] is Map) {
          return DetailResult(
            Market.fromJson(Map<String, dynamic>.from(v['item'] as Map)),
            true,
            DateTime.tryParse('${v['savedAt'] ?? ''}'),
          );
        }
      } catch (_) {}
      throw ApiException.from(e);
    }
  }

  Future<ChartResult> fetchChart(String slug, String range) async {
    final r = kRanges.contains(range) ? range : '1m';
    final key = 'chart_${slug}_$r';
    try {
      final json =
          await _client.getJson('/chart/$slug', query: {'range': r});
      final raw = json['candles'];
      final list = (raw is List ? raw : const [])
          .whereType<Map>()
          .map((e) => Candle.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      final now = DateTime.now();
      try {
        await _box?.put(key, {
          'list': list.map((e) => e.toJson()).toList(),
          'savedAt': now.toIso8601String(),
        });
      } catch (_) {}
      return ChartResult(list, false, now);
    } catch (e) {
      try {
        final v = _box?.get(key);
        if (v is Map && v['list'] is List) {
          final list = (v['list'] as List)
              .whereType<Map>()
              .map((x) => Candle.fromJson(Map<String, dynamic>.from(x)))
              .toList();
          return ChartResult(
              list, true, DateTime.tryParse('${v['savedAt'] ?? ''}'));
        }
      } catch (_) {}
      throw ApiException.from(e);
    }
  }
}

final detailRepositoryProvider = Provider<DetailRepository>(
  (ref) => DetailRepository(ref.watch(apiClientProvider)),
);
