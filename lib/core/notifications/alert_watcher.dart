import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:hive/hive.dart';

import '../network/api_call.dart';
import '../network/api_client.dart';
import '../network/api_constants.dart';
import 'local_service.dart';

/// وقتی اپ باز است، هر ۲۰ ثانیه صندوق پیام را می‌خواند و برای هشدار جدید
/// نوتیف همراه با زنگ نشان می‌دهد. بدون Firebase و بدون پکیج جدید کار می‌کند.
/// هرگز استثنا پرتاب نمی‌کند.
class AlertWatcher with WidgetsBindingObserver {
  AlertWatcher._();
  static final AlertWatcher instance = AlertWatcher._();

  static const String _seenKey = 'alert_seen_id';
  static const Duration _every = Duration(seconds: 20);

  Timer? _timer;
  bool _busy = false;
  bool _started = false;

  static const MethodChannel _bg = MethodChannel('roojino/bg');
  bool _native = false;

  /// سرویس بومی اندروید (کار می‌کند حتی وقتی اپ بسته است).
  Future<bool> _startNative() async {
    try {
      if (defaultTargetPlatform != TargetPlatform.android) return false;
      final t = readToken();
      if (t == null || t.isEmpty) return false;
      final ok = await _bg.invokeMethod<bool>('start', {'token': t, 'base': ApiConstants.baseUrl});
      return ok == true;
    } catch (_) {
      return false;
    }
  }

  void start() {
    if (kIsWeb || _started) return;
    _started = true;
    unawaited(_startNative().then((ok) => _native = ok));
    try {
      WidgetsBinding.instance.addObserver(this);
    } catch (_) {}
    _schedule();
    unawaited(_poll());
  }

  void _schedule() {
    _timer?.cancel();
    _timer = Timer.periodic(_every, (_) => unawaited(_poll()));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _schedule();
      unawaited(_poll());
    } else if (state == AppLifecycleState.paused) {
      _timer?.cancel();
      _timer = null;
    }
  }

  int _int(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse('${v ?? ''}') ?? 0;
  }

  Future<void> _poll() async {
    if (_busy) return;
    if (readToken() == null) return;
    if (_native) return;
    if (!_native && defaultTargetPlatform == TargetPlatform.android) {
      if (await _startNative()) { _native = true; return; }
    }
    _busy = true;
    try {
      final res = await apiCall(ApiClient(), 'GET', '/inbox');
      final raw = res['data'];
      if (raw is! List) return;
      final box = Hive.box<dynamic>(ApiConstants.cacheBox);
      final seenRaw = box.get(_seenKey);
      final first = seenRaw == null;
      final seen = _int(seenRaw);

      var maxId = seen;
      final fresh = <Map<String, dynamic>>[];
      for (final e in raw) {
        if (e is! Map) continue;
        final id = _int(e['id']);
        if (id > maxId) maxId = id;
        final type = '${e['type'] ?? ''}';
        final unread = e['read_at_iso'] == null;
        if (id > seen && unread && (type == 'alert' || type == 'portfolio')) {
          fresh.add(Map<String, dynamic>.from(e));
        }
      }
      if (maxId != seen || first) await box.put(_seenKey, maxId);
      if (first) return; // اولین اجرا: هشدارهای قدیمی را اعلام نکن

      fresh.sort((a, b) => _int(a['id']).compareTo(_int(b['id'])));
      for (final m in fresh.take(3)) {
        await LocalService.showAlarm(
          m['type'] == 'portfolio' ? 'هدف سبد' : 'هشدار قیمت',
          '${m['text'] ?? ''}',
          id: _int(m['id']) % 2147483647,
        );
      }
      if (fresh.length > 3) {
        await LocalService.showAlarm('روژینو', '${fresh.length - 3} هشدار دیگر هم فعال شد.');
      }
    } catch (e) {
      debugPrint('AlertWatcher poll skipped: $e');
    } finally {
      _busy = false;
    }
  }
}
