import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

import '../../../core/network/api_call.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_constants.dart';

class AuthRepository {
  AuthRepository(this._client);
  final ApiClient _client;

  Box<dynamic>? get _box => Hive.isBoxOpen(ApiConstants.cacheBox)
      ? Hive.box<dynamic>(ApiConstants.cacheBox)
      : null;

  static String normalizePhone(String p) => normalizeDigits(p);

  String? getToken() => readToken();

  Map<String, dynamic>? getUser() {
    final u = _box?.get('auth_user');
    return u is Map ? Map<String, dynamic>.from(u) : null;
  }

  /// کد تستی (debug_code) را در صورت وجود برمی‌گرداند.
  Future<String?> sendOtp(String phone) async {
    final r = await apiCall(_client, 'POST', '/auth/otp/send',
        data: {'phone': normalizePhone(phone)});
    final c = r['debug_code'];
    return c == null ? null : '$c';
  }

  Future<Map<String, dynamic>> verifyOtp(String phone, String code) async {
    final r = await apiCall(_client, 'POST', '/auth/otp/verify', data: {
      'phone': normalizePhone(phone),
      'code': normalizeDigits(code),
    });
    final token = r['token'];
    if (token is! String || token.isEmpty) {
      throw ApiException('ورود انجام نشد. دوباره تلاش کنید.');
    }
    final user = r['user'] is Map
        ? Map<String, dynamic>.from(r['user'] as Map)
        : <String, dynamic>{};
    await _box?.put(ApiConstants.tokenKey, token);
    await _box?.put('auth_token', token);
    await _box?.put('auth_user', user);
    return user;
  }

  Future<Map<String, dynamic>> me() async {
    if (getToken() == null) throw ApiException('اول وارد شو');
    final r = await apiCall(_client, 'GET', '/me');
    final u = r['user'];
    if (u is! Map) throw ApiException('پاسخ سرور نامعتبر است.');
    return Map<String, dynamic>.from(u);
  }

  Future<void> logout() async {
    try {
      if (getToken() != null) await apiCall(_client, 'POST', '/logout');
    } catch (_) {}
    await _box?.delete(ApiConstants.tokenKey);
    await _box?.delete('auth_token');
    await _box?.delete('auth_user');
  }
}

final authRepositoryProvider = Provider<AuthRepository>(
    (ref) => AuthRepository(ref.watch(apiClientProvider)));
