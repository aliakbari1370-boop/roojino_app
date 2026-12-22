import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../archive/data/archive_repository.dart';

/// آخرین ۳۰ روز آرشیو برای تب «آرشیو» صفحه‌ی جزئیات (همان repository موجود).
final detailArchiveProvider =
    FutureProvider.family<ArchiveResult, String>((ref, slug) {
  return ref.watch(archiveRepositoryProvider).fetchArchive(slug, 30, 1);
});
