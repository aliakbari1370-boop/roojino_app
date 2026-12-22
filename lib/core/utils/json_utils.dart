/// کمک‌تابع‌های امن برای خواندن JSON (بدون کرش روی null یا نوع نامنتظره).
Map<String, dynamic> jMap(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

List<dynamic> jList(dynamic v) => v is List ? v : const <dynamic>[];

String jStr(dynamic v) => v == null ? '' : '$v';

double jNum(dynamic v) =>
    v is num ? v.toDouble() : double.tryParse('${v ?? ''}') ?? 0.0;

double? jNumOrNull(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toDouble();
  return double.tryParse('$v');
}

int jInt(dynamic v) =>
    v is num ? v.toInt() : int.tryParse('${v ?? ''}') ?? 0;
