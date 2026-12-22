import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/presentation/auth_providers.dart';
import '../data/account_models.dart';
import '../data/account_repository.dart';

final walletProvider = FutureProvider.autoDispose<AccountResult<WalletData>>((ref) {
  ref.watch(tokenProvider);
  return ref.read(accountRepositoryProvider).wallet();
});

final myAnalysesProvider =
    FutureProvider.autoDispose<AccountResult<MyAnalysesData>>((ref) {
  ref.watch(tokenProvider);
  return ref.read(accountRepositoryProvider).myAnalyses();
});
