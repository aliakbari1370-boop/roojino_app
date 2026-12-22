import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/auth_repository.dart';

final tokenProvider = StateProvider<String?>(
    (ref) => ref.read(authRepositoryProvider).getToken());

final userProvider = StateProvider<Map<String, dynamic>?>(
    (ref) => ref.read(authRepositoryProvider).getUser());

/// بررسی اعتبار توکن با /me ؛ بدون توکن null.
final authStateProvider = FutureProvider<Map<String, dynamic>?>((ref) async {
  final token = ref.watch(tokenProvider);
  if (token == null) return null;
  try {
    return await ref.read(authRepositoryProvider).me();
  } catch (_) {
    return ref.read(userProvider);
  }
});

Future<void> doLogout(WidgetRef ref) async {
  await ref.read(authRepositoryProvider).logout();
  ref.read(tokenProvider.notifier).state = null;
  ref.read(userProvider.notifier).state = null;
}
