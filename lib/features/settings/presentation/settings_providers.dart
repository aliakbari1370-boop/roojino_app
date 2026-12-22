import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

import '../../../core/network/api_constants.dart';

Box<dynamic>? _box() => Hive.isBoxOpen(ApiConstants.cacheBox)
    ? Hive.box<dynamic>(ApiConstants.cacheBox)
    : null;

T _read<T>(String key, T fallback) {
  try {
    final v = _box()?.get(key);
    return v is T ? v : fallback;
  } catch (_) {
    return fallback;
  }
}

void _write(String key, dynamic value) {
  try {
    _box()?.put(key, value);
  } catch (_) {}
}

final themeModeProvider = StateProvider<ThemeMode>((ref) {
  return _read<String>('theme_mode', 'dark') == 'light'
      ? ThemeMode.light
      : ThemeMode.dark;
});

final fontScaleProvider = StateProvider<double>((ref) {
  final v = _read<double>('font_scale', 1.0);
  return v.clamp(0.85, 1.3).toDouble();
});

final defaultAssetProvider =
    StateProvider<String>((ref) => _read<String>('default_asset', 'usdollar'));

void saveThemeMode(WidgetRef ref, ThemeMode m) {
  ref.read(themeModeProvider.notifier).state = m;
  _write('theme_mode', m == ThemeMode.light ? 'light' : 'dark');
}

void saveFontScale(WidgetRef ref, double v) {
  ref.read(fontScaleProvider.notifier).state = v;
  _write('font_scale', v);
}

void saveDefaultAsset(WidgetRef ref, String slug) {
  ref.read(defaultAssetProvider.notifier).state = slug;
  _write('default_asset', slug);
}
