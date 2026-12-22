import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/services.dart';
import 'package:flutter_poolakey/flutter_poolakey.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';

class BillingProduct {
  BillingProduct(this.id, this.kind, this.value, this.title);

  final String id;
  final String kind; // wallet | premium
  final int value;
  final String title;

  factory BillingProduct.fromJson(Map<String, dynamic> j) => BillingProduct(
        (j['id'] ?? '').toString(),
        (j['kind'] ?? '').toString(),
        j['value'] is num ? (j['value'] as num).toInt() : 0,
        (j['title'] ?? '').toString(),
      );
}

class BillingCatalog {
  BillingCatalog(this.ready, this.payload, this.products);

  final bool ready;
  final String payload;
  final List<BillingProduct> products;
}

class BillingResult {
  BillingResult(this.ok, this.message);

  final bool ok;
  final String message;
}

/// پرداخت درون‌برنامه‌ای کافه‌بازار (Poolakey). تأیید خرید و اعتبار دادن فقط سمت سرور انجام می‌شود.
class BillingService {
  BillingService(this._client);

  final ApiClient _client;
  bool _connected = false;

  bool get supported => Platform.isAndroid;

  Future<BillingCatalog> catalog() async {
    try {
      final res = await _client.dio.get<dynamic>('/billing/products');
      final d = res.data;
      if (d is! Map) throw ApiException('پاسخ سرور نامعتبر است.');
      final list = d['products'] is List ? d['products'] as List : const [];
      return BillingCatalog(
        d['ready'] == true,
        (d['payload'] ?? '').toString(),
        [
          for (final e in list)
            if (e is Map) BillingProduct.fromJson(Map<String, dynamic>.from(e))
        ],
      );
    } catch (e) {
      throw ApiException(ApiException.from(e).message);
    }
  }

  Future<bool> _connect() async {
    if (_connected) return true;
    final c = Completer<bool>();
    try {
      await FlutterPoolakey.connect(
        null,
        onSucceed: () {
          _connected = true;
          if (!c.isCompleted) c.complete(true);
        },
        onFailed: () {
          _connected = false;
          if (!c.isCompleted) c.complete(false);
        },
        onDisconnected: () {
          _connected = false;
        },
      );
    } catch (_) {
      return false;
    }
    return c.future.timeout(const Duration(seconds: 12), onTimeout: () => false);
  }

  Future<Map<String, dynamic>> _verify(String productId, String token) async {
    try {
      final res = await _client.dio.post<dynamic>('/billing/verify',
          data: {'product_id': productId, 'purchase_token': token});
      final d = res.data;
      if (d is! Map) throw ApiException('پاسخ سرور نامعتبر است.');
      return Map<String, dynamic>.from(d);
    } catch (e) {
      throw ApiException(ApiException.from(e).message);
    }
  }

  /// خرید یک محصول با بازار و ثبت آن روی سرور.
  Future<BillingResult> buy(BillingProduct p, String payload) async {
    if (!supported) return BillingResult(false, 'پرداخت فقط روی اندروید با برنامهٔ بازار ممکن است.');
    if (!await _connect()) {
      return BillingResult(false, 'اتصال به بازار برقرار نشد. برنامهٔ کافه‌بازار نصب و به‌روز باشد و وارد حساب خود شده باشید.');
    }
    try {
      final info = await FlutterPoolakey.purchase(p.id, payload: payload);
      try {
        await _verify(p.id, info.purchaseToken);
      } catch (e) {
        return BillingResult(false,
            '${ApiException.from(e).message}\nپرداخت شما در بازار انجام شده است. با باز کردن همین صفحه، ثبت آن دوباره تلاش می‌شود.');
      }
      return BillingResult(true, p.kind == 'wallet' ? 'کیف پول شارژ شد.' : 'اشتراک ویژه فعال شد.');
    } on PlatformException catch (e) {
      final m = '${e.code} ${e.message}'.toLowerCase();
      if (m.contains('cancel')) return BillingResult(false, 'پرداخت لغو شد.');
      return BillingResult(false, 'پرداخت انجام نشد. دوباره تلاش کنید.');
    } catch (_) {
      return BillingResult(false, 'پرداخت انجام نشد. دوباره تلاش کنید.');
    }
  }

  /// خریدهایی که در بازار انجام شده ولی ثبتشان روی سرور ناتمام مانده است را دوباره ثبت می‌کند.
  Future<int> recover(List<BillingProduct> products) async {
    if (!supported || products.isEmpty) return 0;
    if (!await _connect()) return 0;
    var n = 0;
    try {
      final list = await FlutterPoolakey.getAllPurchasedProducts();
      final ids = {for (final p in products) p.id};
      for (final i in list) {
        if (!ids.contains(i.productId)) continue;
        try {
          await _verify(i.productId, i.purchaseToken);
          n++;
        } catch (_) {}
      }
    } catch (_) {}
    return n;
  }
}

final billingServiceProvider =
    Provider<BillingService>((ref) => BillingService(ref.watch(apiClientProvider)));

final billingCatalogProvider = FutureProvider.autoDispose<BillingCatalog>(
    (ref) => ref.watch(billingServiceProvider).catalog());
