import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api_client.dart';

class StatusData {
  const StatusData({
    required this.ok,
    required this.version,
    required this.timeFa,
    required this.dateFa,
    required this.instruments,
    required this.news,
    required this.analyses,
  });

  final bool ok;
  final String version;
  final String timeFa;
  final String dateFa;
  final int instruments;
  final int news;
  final int analyses;

  factory StatusData.fromJson(Map<String, dynamic> j) {
    final counts = j['counts'] is Map ? j['counts'] as Map : const {};
    int n(dynamic v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;
    return StatusData(
      ok: j['ok'] == true,
      version: '${j['version'] ?? ''}',
      timeFa: '${j['time_fa'] ?? ''}',
      dateFa: '${j['date_fa'] ?? ''}',
      instruments: n(counts['instruments']),
      news: n(counts['news']),
      analyses: n(counts['analyses']),
    );
  }
}

final statusProvider = FutureProvider.autoDispose<StatusData>((ref) async {
  final json = await ref.watch(apiClientProvider).getJson('/status');
  return StatusData.fromJson(json);
});
