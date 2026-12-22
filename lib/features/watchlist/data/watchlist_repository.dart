import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../../core/network/api_call.dart';
import '../../../core/network/api_client.dart';

class WatchlistRepository {
  WatchlistRepository(this._client);
  final ApiClient _client;

  Future<Box<dynamic>> _box() => Hive.openBox<dynamic>('watch_local');

  Future<List<String>> getLocalSlugs() async {
    try {
      final b = await _box();
      return b.keys.map((e) => '$e').toList();
    } catch (_) {
      return <String>[];
    }
  }

  /// true یعنی بعد از تغییر در دیده‌بان است.
  Future<bool> toggleLocal(String slug) async {
    final b = await _box();
    if (b.containsKey(slug)) {
      await b.delete(slug);
      return false;
    }
    await b.put(slug, DateTime.now().toIso8601String());
    return true;
  }

  Future<void> setLocal(String slug) async {
    final b = await _box();
    if (!b.containsKey(slug)) await b.put(slug, DateTime.now().toIso8601String());
  }

  /// بدون توکن null برمی‌گرداند؛ وگرنه لیست slug های سرور.
  Future<List<String>?> fetchServer() async {
    if (readToken() == null) return null;
    final r = await apiCall(_client, 'GET', '/watchlist');
    final d = r['data'];
    if (d is! List) return <String>[];
    return d
        .whereType<Map>()
        .map((e) => '${e['slug'] ?? ''}')
        .where((s) => s.isNotEmpty)
        .toList();
  }

  Future<void> addServer(String slug) async {
    if (readToken() == null) return;
    await apiCall(_client, 'POST', '/watchlist', data: {'slug': slug});
  }

  Future<void> removeServer(String slug) async {
    if (readToken() == null) return;
    await apiCall(_client, 'DELETE', '/watchlist/$slug');
  }
}

final watchlistRepositoryProvider = Provider<WatchlistRepository>(
    (ref) => WatchlistRepository(ref.watch(apiClientProvider)));
