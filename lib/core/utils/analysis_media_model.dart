/// رسانه‌ی تحلیل (تصویر یا ویدیو) از API.
class AnalysisMediaItem {
  const AnalysisMediaItem({
    required this.id,
    required this.isVideo,
    required this.url,
    required this.thumb,
    required this.locked,
  });

  final int id;
  final bool isVideo;
  final String? url;
  final String? thumb;
  final bool locked;

  static String? _u(dynamic v) =>
      v is String && v.startsWith('http') ? v : null;

  static List<AnalysisMediaItem> listFrom(dynamic raw) {
    if (raw is! List) return const <AnalysisMediaItem>[];
    final out = <AnalysisMediaItem>[];
    for (final e in raw) {
      if (e is! Map) continue;
      final id = e['id'] is num ? (e['id'] as num).toInt() : int.tryParse('${e['id']}') ?? 0;
      out.add(AnalysisMediaItem(
        id: id,
        isVideo: e['kind'] == 'video',
        url: _u(e['url']),
        thumb: _u(e['thumb']) ?? _u(e['url']),
        locked: e['locked'] == true,
      ));
    }
    return out;
  }

  /// تصویر کاور لیست: اولین تصویر (اگر نبود null).
  static String? coverOf(List<AnalysisMediaItem> m) {
    for (final x in m) {
      if (!x.isVideo && x.thumb != null) return x.thumb;
    }
    return null;
  }

  static bool hasVideo(List<AnalysisMediaItem> m) => m.any((x) => x.isVideo);
}
