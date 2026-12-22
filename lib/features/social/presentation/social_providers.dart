import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/presentation/auth_providers.dart';
import '../data/social_models.dart';
import '../data/social_repository.dart';

/// جزئیات تحلیل؛ با تغییر توکن (ورود/خروج) دوباره خوانده می‌شود.
final socialDetailProvider =
    FutureProvider.autoDispose.family<SocialDetailResult, int>((ref, id) {
  ref.watch(tokenProvider);
  return ref.read(socialRepositoryProvider).detail(id);
});

final socialCommentsProvider =
    FutureProvider.autoDispose.family<List<SocialComment>, int>((ref, id) {
  ref.watch(tokenProvider);
  return ref.read(socialRepositoryProvider).comments(id);
});
