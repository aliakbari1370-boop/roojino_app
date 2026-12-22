import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/cached_fetch.dart';

double? _d(dynamic v) =>
    v is num ? v.toDouble() : (v == null ? null : double.tryParse('$v'));

class BubbleRow {
  const BubbleRow({
    required this.label,
    required this.globalSlug,
    required this.unionSlug,
    this.globalPrice,
    this.unionPrice,
    this.diff,
    this.pct,
    required this.timeFa,
  });
  final String label;
  final String globalSlug;
  final String unionSlug;
  final double? globalPrice;
  final double? unionPrice;
  final double? diff;
  final double? pct;
  final String timeFa;

  /// قیمت هر دو طرف موجود باشد.
  bool get ok => globalPrice != null && unionPrice != null && pct != null;

  factory BubbleRow.fromJson(Map<String, dynamic> j) => BubbleRow(
        label: '${j['label'] ?? ''}',
        globalSlug: '${j['global_slug'] ?? ''}',
        unionSlug: '${j['union_slug'] ?? ''}',
        globalPrice: _d(j['global_price']),
        unionPrice: _d(j['union_price']),
        diff: _d(j['diff']),
        pct: _d(j['pct']),
        timeFa: '${j['time_fa'] ?? ''}',
      );
}

class BubbleResult {
  const BubbleResult(this.rows, this.isCached, this.savedAt);
  final List<BubbleRow> rows;
  final bool isCached;
  final DateTime? savedAt;
}

class BubbleRepository {
  BubbleRepository(this._client);
  final ApiClient _client;

  /// اعداد از سرور گرد شده‌اند؛ اینجا گرد نمی‌شوند.
  Future<BubbleResult> fetchBubble() async {
    final r = await fetchCached(_client, '/bubble', 'bubble_cache');
    final d = r.json['data'];
    final rows = d is List
        ? d
            .whereType<Map>()
            .map((e) => BubbleRow.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : <BubbleRow>[];
    return BubbleResult(rows, r.isCached, r.savedAt);
  }
}

final bubbleRepositoryProvider = Provider<BubbleRepository>(
    (ref) => BubbleRepository(ref.watch(apiClientProvider)));
