import 'dart:io' show Platform;
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

import '../update/update_checker.dart' show kAppBuild;
import 'api_constants.dart';

/// خطای فارسی قابل نمایش به کاربر.
class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;

  static ApiException from(Object e) {
    if (e is ApiException) return e;
    if (e is DioException) {
      final inner = e.error;
      if (inner is ApiException) return inner;
      return _fromDio(e);
    }
    return ApiException('خطای ناشناخته رخ داد. دوباره تلاش کنید.');
  }

  static ApiException _fromDio(DioException e) {
    final code = e.response?.statusCode;
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return ApiException('سرور دیر پاسخ داد. چند لحظه بعد دوباره امتحان کنید.');
      case DioExceptionType.connectionError:
        return ApiException(
            'ارتباط با سرور برقرار نشد. اینترنت یا فیلتر شبکه را بررسی کنید و دوباره تلاش کنید.');
      case DioExceptionType.badCertificate:
        return ApiException('گواهی امنیتی سرور معتبر نیست.');
      case DioExceptionType.cancel:
        return ApiException('درخواست لغو شد.');
      default:
        break;
    }
    final data = e.response?.data;
    if (data is Map && data['message'] is String) {
      return ApiException(data['message'] as String, statusCode: code);
    }
    if (code == 401) {
      return ApiException('نشست شما منقضی شده است.', statusCode: code);
    }
    if (code == 404) return ApiException('مورد یافت نشد.', statusCode: code);
    if (code == 429) {
      return ApiException('درخواست‌ها زیاد است. کمی بعد تلاش کنید.',
          statusCode: code);
    }
    if (code != null && code >= 500) {
      return ApiException('سرور در دسترس نیست. بعداً تلاش کنید.',
          statusCode: code);
    }
    return ApiException('پاسخ نامعتبر از سرور. دوباره تلاش کنید.', statusCode: code);
  }
}

String _deviceId(Box<dynamic> box) {
  final v = box.get('device_id');
  if (v is String && v.length >= 8) return v;
  final r = Random.secure();
  final id = List<String>.generate(24, (_) => r.nextInt(16).toRadixString(16)).join();
  box.put('device_id', id);
  return id;
}

class _AuthAndErrorInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    try {
      if (Hive.isBoxOpen(ApiConstants.cacheBox)) {
        final box = Hive.box<dynamic>(ApiConstants.cacheBox);
        // شناسهٔ ناشناس نصب برای آمار بازدیدکنندهٔ یکتا (بدون اطلاعات شخصی)
        options.headers['X-Rj-Device'] = _deviceId(box);
        options.headers['X-Rj-Ver'] = kAppBuild.toString();
        options.headers['X-Rj-Platform'] = Platform.operatingSystem;
        final token = box.get(ApiConstants.tokenKey);
        if (token is String && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
      }
    } catch (_) {
      // بدون توکن ادامه می‌دهیم
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    handler.next(
      DioException(
        requestOptions: err.requestOptions,
        response: err.response,
        type: err.type,
        error: ApiException.from(err),
      ),
    );
  }
}

class ApiClient {
  ApiClient()
      : dio = Dio(
          BaseOptions(
            baseUrl: ApiConstants.apiBase,
            connectTimeout: ApiConstants.timeout,
            sendTimeout: ApiConstants.timeout,
            receiveTimeout: ApiConstants.timeout,
            headers: {
              'Accept': 'application/json',
              'User-Agent': 'RoojinoApp/1.0',
            },
          ),
        ) {
    dio.interceptors.add(_AuthAndErrorInterceptor());
  }

  final Dio dio;

  /// GET امن: همیشه Map برمی‌گرداند یا ApiException فارسی پرتاب می‌کند.
  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, dynamic>? query,
  }) async {
    try {
      Response<dynamic> res;
      try {
        res = await dio.get<dynamic>(path, queryParameters: query);
      } on DioException catch (e) {
        // یک بار تلاش مجدد خودکار برای قطعی‌های لحظه‌ای و کندی شبکه
        // فقط وقتی اتصال اصلاً برقرار نشده؛ اگر سرور کند است دوباره فشار نمی‌آوریم
        final retry = e.type == DioExceptionType.connectionTimeout ||
            e.type == DioExceptionType.connectionError;
        if (!retry) rethrow;
        await Future<void>.delayed(const Duration(milliseconds: 600));
        res = await dio.get<dynamic>(path, queryParameters: query);
      }
      final data = res.data;
      if (data is Map<String, dynamic>) return data;
      throw ApiException('پاسخ سرور نامعتبر است.');
    } catch (e) {
      throw ApiException.from(e);
    }
  }
}

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient());
