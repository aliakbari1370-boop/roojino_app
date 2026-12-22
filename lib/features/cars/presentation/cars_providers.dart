import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../data/cars_models.dart';
import '../data/cars_repository.dart';

final carsRepositoryProvider =
    Provider<CarsRepository>((ref) => CarsRepository(ref.watch(apiClientProvider)));

class CarsQuery {
  const CarsQuery(this.brand, this.q, this.sort);
  final String brand, q, sort;

  @override
  bool operator ==(Object other) =>
      other is CarsQuery && other.brand == brand && other.q == q && other.sort == sort;

  @override
  int get hashCode => Object.hash(brand, q, sort);
}

final carsQueryProvider = StateProvider<CarsQuery>((ref) => const CarsQuery('', '', ''));

final carsListProvider = FutureProvider.family<CarsResult<List<CarItem>>, CarsQuery>(
    (ref, q) => ref.watch(carsRepositoryProvider).list(brand: q.brand, q: q.q, sort: q.sort));

final carsSummaryProvider = FutureProvider<CarsResult<CarsSummary>>(
    (ref) => ref.watch(carsRepositoryProvider).summary());

final carDetailProvider = FutureProvider.family<CarsResult<CarItem>, String>(
    (ref, s) => ref.watch(carsRepositoryProvider).detail(s));

/// آرگومان: slugها با کاما
final carsCompareProvider = FutureProvider.family<CarsResult<CarsCompare>, String>(
    (ref, s) => ref.watch(carsRepositoryProvider).compare(s.split(',')));

final premiumProvider = FutureProvider<Map<String, dynamic>>(
    (ref) => ref.watch(carsRepositoryProvider).premium());
