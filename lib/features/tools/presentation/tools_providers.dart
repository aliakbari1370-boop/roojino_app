import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../compare/presentation/compare_providers.dart';
import '../../market/data/market_model.dart';

/// قیمت‌های زنده؛ مخزن بازار در قطعی خودش آخرین کش را برمی‌گرداند.
final toolsMarketsProvider = Provider<AsyncValue<List<Market>>>(
    (ref) => ref.watch(allMarketsProvider));

final toolsPricesProvider = Provider<Map<String, Market>>((ref) {
  final list = ref.watch(toolsMarketsProvider).valueOrNull ?? const <Market>[];
  return {for (final m in list) m.slug: m};
});

double toolsPrice(Map<String, Market> m, String slug) => m[slug]?.price ?? 0;

/// قیمت گرم ۲۴؛ اگر نبود از گرم ۱۸ × ۲۴/۱۸
double toolsGram24(Map<String, Market> m) {
  final g = toolsPrice(m, 'geram24');
  if (g > 0) return g;
  return toolsPrice(m, 'geram18') * 24 / 18;
}

/// قیمت گرم ۲۴ بر پایهٔ انس جهانی × دلار آمریکا ÷ ۳۱٫۱۰۳۵ (مبنای ارزش ذاتی سکه)؛ در نبود آن قیمت ثبت‌شده.
double toolsWorldGram24(Map<String, Market> m) {
  final oz = toolsPrice(m, 'gold-ounce');
  final usd = toolsPrice(m, 'usdollar');
  if (oz > 0 && usd > 0) return oz * usd / 31.1035;
  return toolsGram24(m);
}
