import '../../../core/utils/json_utils.dart';

class AsstCard {
  const AsstCard({
    required this.t,
    required this.u,
    required this.i,
    required this.s,
    this.p,
    this.c,
    this.d,
  });

  final String t;
  final String u;
  final String i;
  final String s;
  final String? p;
  final String? c;
  final String? d;

  factory AsstCard.fromJson(Map<String, dynamic> j) => AsstCard(
        t: jStr(j['t']),
        u: jStr(j['u']),
        i: jStr(j['i']),
        s: jStr(j['s']),
        p: j['p'] == null ? null : jStr(j['p']),
        c: j['c'] == null ? null : jStr(j['c']),
        d: j['d'] == null ? null : jStr(j['d']),
      );
}

class AsstResponse {
  const AsstResponse({
    required this.answer,
    required this.cards,
    required this.chips,
    this.ctx,
    this.offline = false,
    this.failed = false,
  });

  final String answer;
  final List<AsstCard> cards;
  final List<String> chips;
  final String? ctx;
  final bool offline;
  final bool failed;

  factory AsstResponse.fromJson(Map<String, dynamic> j,
          {bool offline = false}) =>
      AsstResponse(
        answer: jStr(j['answer']),
        cards: jList(j['cards'])
            .whereType<Map>()
            .map((e) => AsstCard.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        chips: jList(j['chips']).map((e) => jStr(e)).where((e) => e.isNotEmpty).toList(),
        ctx: j['ctx'] == null ? null : jStr(j['ctx']),
        offline: offline,
      );
}
