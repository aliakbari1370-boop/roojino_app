import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_constants.dart';
import '../../../core/utils/json_utils.dart';

class ArchiveRow {
  const ArchiveRow({
    required this.day,
    required this.dayFa,
    required this.open,
    required this.high,
    required this.low,
    required this.close,
  });
  final String day;
  final String dayFa;
  final double open;
  final double high;
  final double low;
  final double close;

  factory ArchiveRow.fromJson(Map<String, dynamic> j) => ArchiveRow(
        day: jStr(j['day']),
        dayFa: jStr(j['day_fa']),
        open: jNum(j['open']),
        high: jNum(j['high']),
        low: jNum(j['low']),
        close: jNum(j['close']),
      );
}

class ArchiveResult {
  const ArchiveResult({
    required this.slug,
    required this.faName,
    required this.days,
    required this.page,
    required this.lastPage,
    required this.total,
    required this.rows,
    required this.isCached,
    required this.savedAt,
  });
  final String slug;
  final String faName;
  final int days;
  final int page;
  final int lastPage;
  final int total;
  final List<ArchiveRow> rows;
  final bool isCached;
  final DateTime? savedAt;
}

class ArchiveRepository {
  ArchiveRepository(this._client);
  final ApiClient _client;

  Box<dynamic>? get _box => Hive.isBoxOpen(ApiConstants.cacheBox)
      ? Hive.box<dynamic>(ApiConstants.cacheBox)
      : null;

  ArchiveResult _parse(Map<String, dynamic> j,
      {required bool cached, DateTime? savedAt}) {
    return ArchiveResult(
      slug: jStr(j['slug']),
      faName: jStr(j['fa_name']),
      days: jInt(j['days']),
      page: jInt(j['page']) < 1 ? 1 : jInt(j['page']),
      lastPage: jInt(j['last_page']) < 1 ? 1 : jInt(j['last_page']),
      total: jInt(j['total']),
      rows: jList(j['data'])
          .whereType<Map>()
          .map((e) => ArchiveRow.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      isCached: cached,
      savedAt: savedAt,
    );
  }

  Future<ArchiveResult> fetchArchive(String slug, int days, int page) async {
    final d = const [0, 30, 90, 180, 365].contains(days) ? days : 0;
    final p = page < 1 ? 1 : page;
    final key = 'archive_${slug}_${d}_$p';
    try {
      final json = await _client.getJson('/archive/$slug',
          query: {'days': d, 'page': p});
      try {
        await _box?.put(key, {
          'json': json,
          'savedAt': DateTime.now().toIso8601String(),
        });
      } catch (_) {}
      return _parse(json, cached: false, savedAt: DateTime.now());
    } catch (e) {
      try {
        final v = _box?.get(key);
        if (v is Map) {
          return _parse(jMap(v['json']),
              cached: true, savedAt: DateTime.tryParse('${v['savedAt'] ?? ''}'));
        }
      } catch (_) {}
      throw ApiException.from(e);
    }
  }
}

final archiveRepositoryProvider = Provider<ArchiveRepository>(
  (ref) => ArchiveRepository(ref.watch(apiClientProvider)),
);
