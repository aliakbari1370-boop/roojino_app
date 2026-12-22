import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/cached_fetch.dart';

class CalEvent {
  const CalEvent({
    required this.day,
    required this.time,
    required this.fa,
    required this.en,
    required this.cc,
    required this.imp,
    required this.kind,
    required this.cat,
    required this.fc,
    required this.pv,
  });
  final String day;
  final String time;
  final String fa;
  final String en;
  final String cc;
  final int imp;
  final String kind;
  final String cat;
  final String fc;
  final String pv;

  factory CalEvent.fromJson(Map<String, dynamic> j) {
    String s(dynamic v) => v == null ? '' : '$v';
    return CalEvent(
      day: s(j['day']),
      time: s(j['time']),
      fa: s(j['fa']),
      en: s(j['en']),
      cc: s(j['cc']),
      imp: j['imp'] is num ? (j['imp'] as num).toInt() : int.tryParse(s(j['imp'])) ?? 1,
      kind: s(j['kind']),
      cat: s(j['cat']),
      fc: s(j['fc']),
      pv: s(j['pv']),
    );
  }
}

class CalendarResult {
  const CalendarResult(this.events, this.today, this.isCached, this.savedAt);
  final List<CalEvent> events;
  final String today;
  final bool isCached;
  final DateTime? savedAt;
}

class CalendarRepository {
  CalendarRepository(this._client);
  final ApiClient _client;

  Future<CalendarResult> fetchCalendar() async {
    final r = await fetchCached(_client, '/calendar', 'calendar_cache');
    final d = r.json['data'];
    final list = d is List
        ? d
            .whereType<Map>()
            .map((e) => CalEvent.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : <CalEvent>[];
    return CalendarResult(list, '${r.json['today'] ?? ''}', r.isCached, r.savedAt);
  }
}

final calendarRepositoryProvider = Provider<CalendarRepository>(
    (ref) => CalendarRepository(ref.watch(apiClientProvider)));
