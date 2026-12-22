import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_constants.dart';

/// سری قیمت کوچک هر نماد برای نمودار روند (همان منبع ستون «روند» سایت).
class SparkRepository {
  SparkRepository(this._client);
  final ApiClient _client;

  Box<dynamic>? get _box => Hive.isBoxOpen(ApiConstants.cacheBox)
      ? Hive.box<dynamic>(ApiConstants.cacheBox)
      : null;

  static Map<String, List<double>> _parse(dynamic raw) {
    final out = <String, List<double>>{};
    if (raw is! Map) return out;
    raw.forEach((k, v) {
      if (v is List) {
        final l = [for (final x in v) if (x is num) x.toDouble()];
        if (l.length >= 2) out['$k'] = l;
      }
    });
    return out;
  }

  Future<Map<String, List<double>>> fetch(String group) async {
    final key = 'sparks_${group.isEmpty ? 'all' : group}';
    try {
      final json = await _client
          .getJson('/sparks', query: group.isEmpty ? null : {'group': group});
      final out = _parse(json['data']);
      try {
        await _box?.put(key, {for (final e in out.entries) e.key: e.value});
      } catch (_) {}
      return out;
    } catch (_) {
      try {
        return _parse(_box?.get(key));
      } catch (_) {
        return {};
      }
    }
  }
}

final sparkRepositoryProvider =
    Provider<SparkRepository>((ref) => SparkRepository(ref.watch(apiClientProvider)));

/// آرگومان خالی یعنی همهٔ بازارها
final sparksProvider = FutureProvider.autoDispose
    .family<Map<String, List<double>>, String>(
        (ref, group) => ref.watch(sparkRepositoryProvider).fetch(group));
