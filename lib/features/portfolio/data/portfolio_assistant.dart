import '../../assistant/data/assistant_models.dart';

/// چیپ‌های پرسش درباره‌ی سبد (فقط برای کاربر واردشده نمایش داده می‌شوند).
List<String> buildPortfolioQuestions() => const [
      'ارزش سرمایه من؟',
      'سود سرمایه من؟',
      'به هدفم رسیدم؟',
    ];

/// سؤال آماده برای دکمه‌ی «از دستیار بپرس» در جزئیات سبد.
String portfolioQuestionFor(String name) => 'سود سبد $name چقدر است؟';

/// مقصد یک کارت دستیار که به سبد اشاره می‌کند.
class PortfolioCardTarget {
  const PortfolioCardTarget({this.id});

  /// null یعنی لیست سبدها (مثلاً کارت «ساخت سبد»).
  final int? id;
}

/// اگر آدرس کارت با /portfolios شروع شود مقصد را برمی‌گرداند، وگرنه null.
PortfolioCardTarget? parsePortfolioCard(AsstCard c) {
  final u = c.u.split('?').first;
  final parts = u.split('/').where((e) => e.isNotEmpty).toList();
  if (parts.isEmpty || parts[0] != 'portfolios') return null;
  if (parts.length >= 2) {
    final id = int.tryParse(parts[1]);
    if (id != null && id > 0) return PortfolioCardTarget(id: id);
  }
  return const PortfolioCardTarget();
}

/// فقط کارت‌های مربوط به سبد.
List<AsstCard> parsePortfolioCards(List<AsstCard> cards) =>
    [for (final c in cards) if (parsePortfolioCard(c) != null) c];
