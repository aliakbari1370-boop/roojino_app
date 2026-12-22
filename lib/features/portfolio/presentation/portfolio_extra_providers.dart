import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/presentation/auth_providers.dart';
import '../data/portfolio_extra_models.dart';
import '../data/portfolio_extra_repository.dart';

final pfGoalsProvider = FutureProvider.autoDispose.family<PfGoalsResult, int>((ref, id) {
  ref.watch(tokenProvider);
  return ref.read(portfolioExtraRepositoryProvider).goals(id);
});

/// کلید: (شناسه سبد، بازه 1m|3m|1y|all)
final pfReportProvider =
    FutureProvider.autoDispose.family<PfReportResult, (int, String)>((ref, k) {
  ref.watch(tokenProvider);
  return ref.read(portfolioExtraRepositoryProvider).report(k.$1, k.$2);
});
