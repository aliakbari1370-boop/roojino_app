import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/bubble_repository.dart';

/// هر ۳۰ ثانیه تازه می‌شود؛ با بستن صفحه تایمر لغو می‌شود.
final bubbleProvider = FutureProvider.autoDispose<BubbleResult>((ref) {
  final timer = Timer(const Duration(seconds: 30), ref.invalidateSelf);
  ref.onDispose(timer.cancel);
  return ref.read(bubbleRepositoryProvider).fetchBubble();
});
