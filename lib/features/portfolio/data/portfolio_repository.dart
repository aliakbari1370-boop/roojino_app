import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_constants.dart';
import 'portfolio_models.dart';

/// دفتر شخصی سبد. هدر Bearer را interceptor می‌گذارد؛ 401 → «اول وارد شوید».
/// کش آخرین پاسخ در Hive (کلیدهای pf_list و pf_detail_{id}) و مخصوص همان کاربر است.
class PortfolioRepository {
  PortfolioRepository(this._client);
  final ApiClient _client;

  Box<dynamic>? get _box =>
      Hive.isBoxOpen(ApiConstants.cacheBox) ? Hive.box<dynamic>(ApiConstants.cacheBox) : null;

  /// شناسه‌ی کاربر فعلی برای جلوگیری از نمایش کش کاربر دیگر.
  String get _who {
    try {
      final t = _box?.get(ApiConstants.tokenKey);
      return t is String && t.isNotEmpty ? '${t.hashCode}' : '';
    } catch (_) {
      return '';
    }
  }

  ApiException _wrap(Object e) {
    final ex = ApiException.from(e);
    if (ex.statusCode == 401) return ApiException('اول وارد شوید', statusCode: 401);
    return ex;
  }

  Map<String, dynamic> _map(dynamic d) {
    if (d is Map) return Map<String, dynamic>.from(d);
    throw ApiException('پاسخ سرور نامعتبر است.');
  }

  Future<void> _save(String key, Map<String, dynamic> json) async {
    try {
      await _box?.put(key, jsonEncode({
        'u': _who,
        'json': json,
        'savedAt': DateTime.now().toIso8601String(),
      }));
    } catch (_) {}
  }

  ({Map<String, dynamic> json, DateTime? at})? _read(String key) {
    try {
      final raw = _box?.get(key);
      if (raw is! String) return null;
      final m = jsonDecode(raw);
      if (m is! Map || m['u'] != _who || m['json'] is! Map) return null;
      return (json: Map<String, dynamic>.from(m['json'] as Map), at: DateTime.tryParse('${m['savedAt']}'));
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>> _getOrCache(String path, String key) async {
    try {
      final res = await _client.dio.get<dynamic>(path);
      final json = _map(res.data);
      await _save(key, json);
      return json;
    } catch (e) {
      final ex = _wrap(e);
      if (ex.statusCode == 401) throw ex;
      final c = _read(key);
      if (c != null) {
        return {...c.json, '__cached': true, '__at': c.at?.toIso8601String()};
      }
      throw ex;
    }
  }

  Future<PfListResult> list() async {
    final j = await _getOrCache('/portfolios', 'pf_list');
    final raw = j['data'];
    final items = raw is List
        ? [
            for (final e in raw)
              if (e is Map) PortfolioSummary.fromJson(Map<String, dynamic>.from(e))
          ]
        : <PortfolioSummary>[];
    return PfListResult(items,
        isCached: j['__cached'] == true,
        savedAt: DateTime.tryParse('${j['__at'] ?? ''}') ?? DateTime.now());
  }

  Future<PfDetailResult> detail(int id) async {
    final j = await _getOrCache('/portfolios/$id', 'pf_detail_$id');
    return PfDetailResult(PortfolioDetail.fromJson(j),
        isCached: j['__cached'] == true,
        savedAt: DateTime.tryParse('${j['__at'] ?? ''}') ?? DateTime.now());
  }

  Future<int> create(String name, String note) async {
    try {
      final res = await _client.dio.post<dynamic>('/portfolios', data: {
        'name': name,
        if (note.trim().isNotEmpty) 'note': note.trim(),
      });
      final j = _map(res.data);
      return j['id'] is num ? (j['id'] as num).toInt() : 0;
    } catch (e) {
      throw _wrap(e);
    }
  }

  Future<void> update(int id, String name, String note) async {
    try {
      await _client.dio.put<dynamic>('/portfolios/$id', data: {'name': name, 'note': note.trim()});
    } catch (e) {
      throw _wrap(e);
    }
  }

  Future<void> delete(int id) async {
    try {
      await _client.dio.delete<dynamic>('/portfolios/$id');
      try {
        await _box?.delete('pf_detail_$id');
      } catch (_) {}
    } catch (e) {
      throw _wrap(e);
    }
  }

  Future<void> addTx(int id, Map<String, dynamic> body) async {
    try {
      await _client.dio.post<dynamic>('/portfolios/$id/tx', data: body);
    } catch (e) {
      throw _wrap(e);
    }
  }

  Future<void> delTx(int id, int txId) async {
    try {
      await _client.dio.delete<dynamic>('/portfolios/$id/tx/$txId');
    } catch (e) {
      throw _wrap(e);
    }
  }
}

final portfolioRepositoryProvider =
    Provider<PortfolioRepository>((ref) => PortfolioRepository(ref.watch(apiClientProvider)));
