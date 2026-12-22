import 'package:hive/hive.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_constants.dart';
import 'cars_models.dart';

class CarsResult<T> {
  CarsResult(this.data, {this.cached = false, this.savedAt});
  final T data;
  final bool cached;
  final String? savedAt;
}

class CarsRepository {
  CarsRepository(this._client);
  final ApiClient _client;

  Box<dynamic>? get _box =>
      Hive.isBoxOpen(ApiConstants.cacheBox) ? Hive.box<dynamic>(ApiConstants.cacheBox) : null;

  Future<CarsResult<T>> _go<T>(
    String path,
    Map<String, dynamic>? q,
    String? key,
    T Function(dynamic) parse,
  ) async {
    try {
      final res = await _client.dio.get<dynamic>(path, queryParameters: q);
      final d = res.data;
      if (d == null) throw ApiException('پاسخ سرور نامعتبر است.');
      final out = parse(d);
      if (key != null) {
        try {
          await _box?.put(key, {'json': d, 'savedAt': DateTime.now().toIso8601String()});
        } catch (_) {}
      }
      return CarsResult(out);
    } catch (e) {
      final msg = ApiException.from(e).message;
      if (key != null) {
        try {
          final v = _box?.get(key);
          if (v is Map) {
            return CarsResult(parse(v['json']), cached: true, savedAt: '${v['savedAt']}');
          }
        } catch (_) {}
      }
      throw ApiException(msg);
    }
  }

  List<CarItem> _list(dynamic d) =>
      [for (final c in (d as List)) if (c is Map) CarItem.fromJson(Map<String, dynamic>.from(c))];

  Future<CarsResult<List<CarItem>>> list({String brand = '', String q = '', String sort = ''}) =>
      _go('/cars', {'brand': brand, 'q': q, 'sort': sort},
          (brand.isEmpty && q.isEmpty && sort.isEmpty) ? 'cars_list' : null, _list);

  Future<CarsResult<CarsSummary>> summary() => _go('/cars/summary', null, 'cars_summary',
      (d) => CarsSummary.fromJson(Map<String, dynamic>.from(d as Map)));

  Future<CarsResult<CarItem>> detail(String slug) => _go('/cars/$slug', null, 'car_$slug',
      (d) => CarItem.fromJson(Map<String, dynamic>.from(d as Map)));

  Future<CarsResult<CarsCompare>> compare(List<String> slugs) =>
      _go('/cars/compare', {'c': slugs.join(',')}, 'cars_cmp_${slugs.join('_')}',
          (d) => CarsCompare.fromJson(Map<String, dynamic>.from(d as Map)));

  Future<Map<String, dynamic>> premium() async {
    try {
      final res = await _client.dio.get<dynamic>('/premium');
      final d = res.data;
      if (d is! Map) throw ApiException('پاسخ سرور نامعتبر است.');
      return Map<String, dynamic>.from(d);
    } catch (e) {
      throw ApiException(ApiException.from(e).message);
    }
  }
}
