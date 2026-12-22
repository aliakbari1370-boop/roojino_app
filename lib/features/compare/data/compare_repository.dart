import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_constants.dart';
import '../../../core/utils/json_utils.dart';

const List<String> kCompareRanges = ['1m', '3m', '6m', '1y', '2y', 'all'];

class CompareSeries {
  const CompareSeries({
    required this.name,
    required this.unit,
    required this.dec,
    required this.v,
    required this.first,
    required this.last,
    required this.chg,
    required this.vol,
    required this.dd,
    required this.n,
  });

  final String name;
  final String unit;
  final int dec;
  final List<double?> v;
  final double first;
  final double last;
  final double chg;
  final double vol;
  final double dd;
  final int n;

  factory CompareSeries.fromJson(Map<String, dynamic> j) => CompareSeries(
        name: jStr(j['name']),
        unit: jStr(j['unit']),
        dec: jInt(j['dec']),
        v: jList(j['v']).map(jNumOrNull).toList(),
        first: jNum(j['first']),
        last: jNum(j['last']),
        chg: jNum(j['chg']),
        vol: jNum(j['vol']),
        dd: jNum(j['dd']),
        n: jInt(j['n']),
      );
}

class CompareData {
  const CompareData({
    required this.labels,
    required this.fa,
    required this.series,
    required this.corr,
    required this.range,
    required this.isCached,
    required this.savedAt,
  });

  final List<String> labels;
  final List<String> fa;
  final Map<String, CompareSeries> series;
  final Map<String, Map<String, double?>> corr;
  final String range;
  final bool isCached;
  final DateTime? savedAt;
}

class CompareRepository {
  CompareRepository(this._client);
  final ApiClient _client;

  Box<dynamic>? get _box => Hive.isBoxOpen(ApiConstants.cacheBox)
      ? Hive.box<dynamic>(ApiConstants.cacheBox)
      : null;

  String normRange(String r) => kCompareRanges.contains(r) ? r : '1y';

  String _key(List<String> slugs, String r) => 'compare_${slugs.join('+')}_$r';

  CompareData _parse(Map<String, dynamic> j, String range,
      {required bool cached, DateTime? savedAt}) {
    final series = <String, CompareSeries>{};
    jMap(j['series']).forEach((k, v) {
      series[k] = CompareSeries.fromJson(jMap(v));
    });
    final corr = <String, Map<String, double?>>{};
    jMap(j['corr']).forEach((a, row) {
      final m = <String, double?>{};
      jMap(row).forEach((b, v) => m[b] = jNumOrNull(v));
      corr[a] = m;
    });
    return CompareData(
      labels: jList(j['labels']).map(jStr).toList(),
      fa: jList(j['fa']).map(jStr).toList(),
      series: series,
      corr: corr,
      range: range,
      isCached: cached,
      savedAt: savedAt,
    );
  }

  Future<CompareData> fetchCompare(List<String> slugs, String range) async {
    final s = slugs.take(6).toList();
    final r = normRange(range);
    if (s.isEmpty) {
      throw ApiException('حداقل یک نماد انتخاب کنید.');
    }
    final key = _key(s, r);
    try {
      final json = await _client.getJson('/compare-data',
          query: {'s': s.join(','), 'r': r});
      try {
        await _box?.put(key, {
          'json': json,
          'savedAt': DateTime.now().toIso8601String(),
        });
      } catch (_) {}
      return _parse(json, r, cached: false, savedAt: DateTime.now());
    } catch (e) {
      try {
        final v = _box?.get(key);
        if (v is Map) {
          return _parse(jMap(v['json']), r,
              cached: true, savedAt: DateTime.tryParse('${v['savedAt'] ?? ''}'));
        }
      } catch (_) {}
      throw ApiException.from(e);
    }
  }
}

final compareRepositoryProvider = Provider<CompareRepository>(
  (ref) => CompareRepository(ref.watch(apiClientProvider)),
);
