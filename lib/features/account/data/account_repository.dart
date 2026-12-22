import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_constants.dart';
import '../../../core/utils/json_utils.dart';
import 'account_models.dart';

class AccountResult<T> {
  const AccountResult(this.data, {this.cached = false, this.savedAt});
  final T data;
  final bool cached;
  final DateTime? savedAt;
}

class AccountRepository {
  AccountRepository(this._client);
  final ApiClient _client;

  Box<dynamic>? get _box => Hive.isBoxOpen(ApiConstants.cacheBox)
      ? Hive.box<dynamic>(ApiConstants.cacheBox)
      : null;

  ApiException _fail(Object e) {
    final ex = ApiException.from(e);
    if (ex.statusCode == 401) {
      return ApiException('اول وارد شوید', statusCode: 401);
    }
    return ex;
  }

  Future<AccountResult<T>> _cachedGet<T>(
      String path, String key, T Function(Map<String, dynamic>) parse) async {
    try {
      final res = await _client.dio.get<dynamic>(path);
      final d = res.data;
      if (d is! Map) throw ApiException('پاسخ سرور نامعتبر است.');
      final j = Map<String, dynamic>.from(d);
      try {
        await _box?.put(key, {'json': j, 'savedAt': DateTime.now().toIso8601String()});
      } catch (_) {}
      return AccountResult(parse(j));
    } catch (e) {
      final ex = _fail(e);
      if (ex.statusCode != 401) {
        try {
          final v = _box?.get(key);
          if (v is Map && v['json'] is Map) {
            return AccountResult(parse(Map<String, dynamic>.from(v['json'] as Map)),
                cached: true, savedAt: DateTime.tryParse('${v['savedAt']}'));
          }
        } catch (_) {}
      }
      throw ex;
    }
  }

  Future<AccountResult<WalletData>> wallet() =>
      _cachedGet('/wallet', 'account_wallet', WalletData.fromJson);

  Future<AccountResult<MyAnalysesData>> myAnalyses() =>
      _cachedGet('/my-analyses', 'account_my_analyses', MyAnalysesData.fromJson);

  Future<SaveResult> _save(String path, Map<String, dynamic> body) async {
    try {
      final res = await _client.dio.post<dynamic>(path, data: body);
      final d = res.data;
      if (d is! Map) throw ApiException('پاسخ سرور نامعتبر است.');
      return SaveResult(
        id: jInt(d['id']),
        approval: jStr(d['approval']),
        siteUrl: jStr(d['site_url']),
      );
    } catch (e) {
      throw _fail(e);
    }
  }

  Future<SaveResult> create(AnalysisDraft d) => _save('/my-analyses', d.toJson());

  Future<SaveResult> update(int id, AnalysisDraft d) => _save('/my-analyses/$id', d.toJson());

  Future<void> delete(int id) async {
    try {
      await _client.dio.delete<dynamic>('/my-analyses/$id');
    } catch (e) {
      throw _fail(e);
    }
  }
}

final accountRepositoryProvider =
    Provider<AccountRepository>((ref) => AccountRepository(ref.watch(apiClientProvider)));
