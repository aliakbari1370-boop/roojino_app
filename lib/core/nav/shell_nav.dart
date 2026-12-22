import 'package:flutter_riverpod/flutter_riverpod.dart';

/// اندیس تب فعال BottomNav (۰ خانه، ۱ بازارها، ۲ جامعه، ۳ دستیار، ۴ خودرو، ۵ من).
final shellIndexProvider = StateProvider<int>((ref) => 0);
