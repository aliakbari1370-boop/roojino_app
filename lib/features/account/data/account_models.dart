import '../../../core/utils/json_utils.dart';

class WalletTx {
  const WalletTx({
    required this.id,
    required this.amount,
    required this.balanceAfter,
    required this.type,
    required this.note,
    required this.createdAt,
  });
  final int id;
  final int amount;
  final int balanceAfter;
  final String type;
  final String note;
  final String createdAt;

  factory WalletTx.fromJson(Map<String, dynamic> j) => WalletTx(
        id: jInt(j['id']),
        amount: jInt(j['amount']),
        balanceAfter: jInt(j['balance_after']),
        type: jStr(j['type']),
        note: jStr(j['note']),
        createdAt: jStr(j['created_at']),
      );
}

class WalletData {
  const WalletData({
    required this.balance,
    required this.withdrawable,
    required this.note,
    required this.tx,
    required this.bought,
    required this.siteUrl,
  });
  final int balance;
  final int withdrawable;
  final String note;
  final List<WalletTx> tx;
  final List<({int id, String title})> bought;
  final String siteUrl;

  factory WalletData.fromJson(Map<String, dynamic> j) => WalletData(
        balance: jInt(j['balance']),
        withdrawable: jInt(j['withdrawable']),
        note: jStr(j['note']),
        tx: [
          for (final t in jList(j['tx']))
            if (t is Map) WalletTx.fromJson(Map<String, dynamic>.from(t))
        ],
        bought: [
          for (final b in jList(j['bought']))
            if (b is Map) (id: jInt(b['id']), title: jStr(b['title']))
        ],
        siteUrl: jStr(j['site_url']).isEmpty
            ? 'https://roojino.com/account/wallet'
            : jStr(j['site_url']),
      );
}

class MyAnalysis {
  const MyAnalysis({
    required this.id,
    required this.title,
    required this.slug,
    required this.teaser,
    required this.visibility,
    required this.price,
    required this.approval,
    required this.rejectReason,
    required this.views,
    required this.sales,
    required this.updatedAtIso,
    required this.author,
  });
  final int id;
  final String title;
  final String slug;
  final String teaser;
  final String visibility;
  final int price;
  final String approval;
  final String rejectReason;
  final int views;
  final int sales;
  final String updatedAtIso;
  final String author;

  factory MyAnalysis.fromJson(Map<String, dynamic> j) => MyAnalysis(
        id: jInt(j['id']),
        title: jStr(j['title']),
        slug: jStr(j['slug']),
        teaser: jStr(j['teaser']),
        visibility: jStr(j['visibility']),
        price: jInt(j['price']),
        approval: jStr(j['approval']),
        rejectReason: jStr(j['reject_reason']),
        views: jInt(j['views']),
        sales: jInt(j['sales']),
        updatedAtIso: jStr(j['updated_at_iso']),
        author: jStr(j['author']),
      );
}

class MyAnalysesData {
  const MyAnalysesData({required this.mine, required this.saved, required this.bought});
  final List<MyAnalysis> mine;
  final List<MyAnalysis> saved;
  final List<MyAnalysis> bought;

  static List<MyAnalysis> _l(dynamic v) => [
        for (final x in jList(v))
          if (x is Map) MyAnalysis.fromJson(Map<String, dynamic>.from(x))
      ];

  factory MyAnalysesData.fromJson(Map<String, dynamic> j) => MyAnalysesData(
        mine: _l(j['mine']),
        saved: _l(j['saved']),
        bought: _l(j['bought']),
      );
}

/// فرم ساخت/ویرایش تحلیل.
class AnalysisDraft {
  const AnalysisDraft({
    required this.title,
    required this.slug,
    required this.teaser,
    required this.body,
    required this.visibility,
    required this.price,
  });
  final String title;
  final String slug;
  final String teaser;
  final String body;
  final String visibility;
  final int price;

  Map<String, dynamic> toJson() => {
        'title': title,
        'slug': slug,
        'teaser': teaser,
        'body': body,
        'visibility': visibility,
        'price': visibility == 'paid' ? price : 0,
      };
}

class SaveResult {
  const SaveResult({required this.id, required this.approval, required this.siteUrl});
  final int id;
  final String approval;
  final String siteUrl;
}
