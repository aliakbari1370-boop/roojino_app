import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_constants.dart';
import 'portfolio_extra_models.dart';

/// اهداف، گزارش و خروجی CSV سبد. 401 → «اول وارد شوید»؛ آفلاین → کش Hive.
class PortfolioExtraRepository {
  PortfolioExtraRepository(this._client);
  final ApiClient _client;

  Box<dynamic>? get _box =>
      Hive.isBoxOpen(ApiConstants.cacheBox) ? Hive.box<dynamic>(ApiConstants.cacheBox) : null;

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

  Map<String, dynamic>? _read(String key) {
    try {
      final raw = _box?.get(key);
      if (raw is! String) return null;
      final m = jsonDecode(raw);
      if (m is! Map || m['u'] != _who || m['json'] is! Map) return null;
      return {
        ...Map<String, dynamic>.from(m['json'] as Map),
        '__cached': true,
        '__at': '${m['savedAt']}',
      };
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>> _getOrCache(String path, String key,
      {Map<String, dynamic>? query}) async {
    try {
      final res = await _client.dio.get<dynamic>(path, queryParameters: query);
      final json = _map(res.data);
      await _save(key, json);
      return json;
    } catch (e) {
      final ex = _wrap(e);
      if (ex.statusCode == 401) throw ex;
      final c = _read(key);
      if (c != null) return c;
      throw ex;
    }
  }

  Future<PfGoalsResult> goals(int id) async {
    final j = await _getOrCache('/portfolios/$id/goals', 'pf_goals_$id');
    final raw = j['data'];
    final items = raw is List
        ? [
            for (final e in raw)
              if (e is Map) PfGoal.fromJson(Map<String, dynamic>.from(e))
          ]
        : <PfGoal>[];
    return PfGoalsResult(items,
        isCached: j['__cached'] == true,
        savedAt: DateTime.tryParse('${j['__at'] ?? ''}') ?? DateTime.now());
  }

  Future<PfReportResult> report(int id, String range) async {
    final j = await _getOrCache('/portfolios/$id/report', 'pf_report_${id}_$range',
        query: {'range': range});
    return PfReportResult(PfReport.fromJson(j),
        isCached: j['__cached'] == true,
        savedAt: DateTime.tryParse('${j['__at'] ?? ''}') ?? DateTime.now());
  }

  Future<int> createGoal(int id, String title, String amount, String? date) async {
    try {
      final res = await _client.dio.post<dynamic>('/portfolios/$id/goals', data: {
        'title': title,
        'target_amount': amount,
        if (date != null) 'target_at': date,
      });
      final j = _map(res.data);
      return j['id'] is num ? (j['id'] as num).toInt() : 0;
    } catch (e) {
      throw _wrap(e);
    }
  }

  Future<void> updateGoal(int id, int goalId, String title, String amount, String? date) async {
    try {
      await _client.dio.put<dynamic>('/portfolios/$id/goals/$goalId', data: {
        'title': title,
        'target_amount': amount,
        'target_at': date ?? '',
      });
    } catch (e) {
      throw _wrap(e);
    }
  }

  Future<void> deleteGoal(int id, int goalId) async {
    try {
      await _client.dio.delete<dynamic>('/portfolios/$id/goals/$goalId');
    } catch (e) {
      throw _wrap(e);
    }
  }

  /// متن CSV تراکنش‌ها (برای اشتراک‌گذاری).
  Future<String> exportCsv(int id) async {
    try {
      final res = await _client.dio.get<String>('/portfolios/$id/export.csv',
          options: Options(responseType: ResponseType.plain));
      return (res.data ?? '').replaceFirst('\uFEFF', '');
    } catch (e) {
      throw _wrap(e);
    }
  }
}

final portfolioExtraRepositoryProvider = Provider<PortfolioExtraRepository>(
    (ref) => PortfolioExtraRepository(ref.watch(apiClientProvider)));
