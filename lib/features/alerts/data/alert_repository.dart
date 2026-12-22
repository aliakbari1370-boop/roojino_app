import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_call.dart';
import '../../../core/network/api_client.dart';

class AlertItem {
  const AlertItem({
    required this.id,
    required this.slug,
    required this.faName,
    required this.direction,
    required this.target,
    required this.kind,
    required this.hit,
  });
  final int id;
  final String slug;
  final String faName;
  final String direction;
  final double target;
  final String kind;
  final bool hit;

  factory AlertItem.fromJson(Map<String, dynamic> j) => AlertItem(
        id: j['id'] is num ? (j['id'] as num).toInt() : 0,
        slug: '${j['instrument_slug'] ?? ''}',
        faName: '${j['fa_name'] ?? j['instrument_slug'] ?? ''}',
        direction: '${j['direction'] ?? 'above'}',
        target: j['target'] is num
            ? (j['target'] as num).toDouble()
            : double.tryParse('${j['target'] ?? ''}') ?? 0,
        kind: '${j['kind'] ?? 'price'}',
        hit: j['hit'] == true || j['triggered_at_iso'] != null,
      );
}

class AlertRepository {
  AlertRepository(this._client);
  final ApiClient _client;

  void _needLogin() {
    if (readToken() == null) throw ApiException('اول وارد شو');
  }

  Future<List<AlertItem>> fetchAlerts() async {
    _needLogin();
    final r = await apiCall(_client, 'GET', '/alerts');
    final d = r['data'];
    if (d is! List) return <AlertItem>[];
    return d
        .whereType<Map>()
        .map((e) => AlertItem.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<void> createAlert({
    required String instrumentSlug,
    required String direction,
    required String target,
    required String kind,
  }) async {
    _needLogin();
    final t = double.tryParse(normalizeDigits(target));
    if (t == null || t < 0) throw ApiException('مقدار هدف نامعتبر است.');
    if (kind == 'percent' && (t <= 0 || t > 100)) {
      throw ApiException('درصد باید بین ۰ و ۱۰۰ باشد');
    }
    await apiCall(_client, 'POST', '/alerts', data: {
      'instrument_slug': instrumentSlug,
      'direction': direction,
      'target': t,
      'kind': kind,
      'is_repeat': false,
      'cool_hours': 6,
    });
  }

  Future<void> deleteAlert(int id) async {
    _needLogin();
    await apiCall(_client, 'DELETE', '/alerts/$id');
  }

  Future<void> rearm(int id) async {
    _needLogin();
    await apiCall(_client, 'POST', '/alerts/$id/rearm');
  }
}

final alertRepositoryProvider = Provider<AlertRepository>(
    (ref) => AlertRepository(ref.watch(apiClientProvider)));
