import 'package:dio/dio.dart';
import 'package:hive/hive.dart';

import 'api_client.dart';
import 'api_constants.dart';

/// فراخوانی امن: همیشه Map برمی‌گرداند یا ApiException فارسی پرتاب می‌کند.
Future<Map<String, dynamic>> apiCall(
  ApiClient client,
  String method,
  String path, {
  Object? data,
  Map<String, dynamic>? query,
}) async {
  try {
    final res = await client.dio.request<dynamic>(
      path,
      data: data,
      queryParameters: query,
      options: Options(method: method),
    );
    final d = res.data;
    if (d is Map) return Map<String, dynamic>.from(d);
    return <String, dynamic>{};
  } catch (e) {
    throw ApiException.from(e);
  }
}

String? readToken() {
  try {
    if (!Hive.isBoxOpen(ApiConstants.cacheBox)) return null;
    final t = Hive.box<dynamic>(ApiConstants.cacheBox).get(ApiConstants.tokenKey);
    return (t is String && t.isNotEmpty) ? t : null;
  } catch (_) {
    return null;
  }
}

/// ارقام فارسی/عربی را به انگلیسی تبدیل و فاصله‌ها را حذف می‌کند.
String normalizeDigits(String s) {
  const fa = '۰۱۲۳۴۵۶۷۸۹';
  const ar = '٠١٢٣٤٥٦٧٨٩';
  final b = StringBuffer();
  for (final ch in s.split('')) {
    var i = fa.indexOf(ch);
    if (i < 0) i = ar.indexOf(ch);
    if (ch == '٫' || ch == '،') {
      b.write('.');
    } else if (ch == '٬' || ch == ',') {
      continue;
    } else {
      b.write(i >= 0 ? '$i' : ch);
    }
  }
  return b.toString().replaceAll(RegExp(r'\s+'), '');
}
