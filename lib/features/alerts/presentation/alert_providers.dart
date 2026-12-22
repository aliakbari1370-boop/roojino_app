import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/presentation/auth_providers.dart';
import '../data/alert_repository.dart';

final alertsProvider = FutureProvider<List<AlertItem>>((ref) {
  final token = ref.watch(tokenProvider);
  if (token == null) return <AlertItem>[];
  return ref.read(alertRepositoryProvider).fetchAlerts();
});
