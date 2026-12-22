import 'dart:convert';

import 'package:hive/hive.dart';

import 'api_client.dart';
import 'api_constants.dart';

/// نتیجه‌ی دریافت با کش آفلاین.
class CachedResult {
  const CachedResult(this.json, {this.isCached = false, this.savedAt});
  final Map<String, dynamic> json;
  final bool isCached;
  final DateTime? savedAt;
}

Box<dynamic>? _box() => Hive.isBoxOpen(ApiConstants.cacheBox)
    ? Hive.box<dynamic>(ApiConstants.cacheBox)
    : null;

/// اول سرور؛ در صورت خطا آخرین کش؛ اگر کش هم نبود خطای فارسی.
Future<CachedResult> fetchCached(
  ApiClient client,
  String path,
  String cacheKey, {
  Map<String, dynamic>? query,
}) async {
  try {
    final json = await client.getJson(path, query: query);
    try {
      await _box()?.put(cacheKey, jsonEncode({
        'json': json,
        'savedAt': DateTime.now().toIso8601String(),
      }));
    } catch (_) {}
    return CachedResult(json, savedAt: DateTime.now());
  } catch (e) {
    final c = readCache(cacheKey);
    if (c != null) return c;
    throw ApiException.from(e);
  }
}

CachedResult? readCache(String key) {
  try {
    final raw = _box()?.get(key);
    if (raw is! String) return null;
    final m = jsonDecode(raw);
    if (m is! Map || m['json'] is! Map) return null;
    return CachedResult(
      Map<String, dynamic>.from(m['json'] as Map),
      isCached: true,
      savedAt: DateTime.tryParse('${m['savedAt']}'),
    );
  } catch (_) {
    return null;
  }
}
