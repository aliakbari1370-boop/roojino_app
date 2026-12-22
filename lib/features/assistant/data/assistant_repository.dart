import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_constants.dart';
import '../../../core/utils/json_utils.dart';
import 'assistant_models.dart';

class AssistantRepository {
  AssistantRepository(this._client);
  final ApiClient _client;

  Box<dynamic>? get _box => Hive.isBoxOpen(ApiConstants.cacheBox)
      ? Hive.box<dynamic>(ApiConstants.cacheBox)
      : null;

  String? get _token {
    try {
      final t = _box?.get(ApiConstants.tokenKey);
      return t is String && t.isNotEmpty ? t : null;
    } catch (_) {
      return null;
    }
  }

  /// شناسه‌ی کاربر برای اینکه پاسخ شخصی (سبد) به کاربر دیگر نشان داده نشود.
  String get _who {
    final t = _token;
    return t == null ? '' : '${t.hashCode}';
  }

  /// هیچ‌وقت throw نمی‌کند؛ در قطعی از آخرین کش و پیام «آفلاین» استفاده می‌کند.
  Future<AsstResponse> ask(String q, String? ctx) async {
    try {
      final tk = _token;
      final res = await _client.dio.post<dynamic>(
        '/assistant',
        data: {
          'q': q,
          if (ctx != null) 'ctx': ctx,
        },
        options: tk == null
            ? null
            : Options(headers: {'Authorization': 'Bearer $tk'}),
      );
      final data = res.data;
      if (data is! Map) throw ApiException('پاسخ سرور نامعتبر است.');
      final json = Map<String, dynamic>.from(data);
      try {
        await _box?.put('assistant_last', {
          'json': json,
          'q': q,
          'u': _who,
          'savedAt': DateTime.now().toIso8601String(),
        });
      } catch (_) {}
      return AsstResponse.fromJson(json);
    } catch (e) {
      final msg = ApiException.from(e).message;
      try {
        final v = _box?.get('assistant_last');
        if (v is Map && '${v['u'] ?? ''}' == _who) {
          final last = AsstResponse.fromJson(jMap(v['json']), offline: true);
          return AsstResponse(
            answer:
                'آفلاین: ارتباط با سرور برقرار نشد. آخرین پاسخ ذخیره‌شده (درباره‌ی «${jStr(v['q'])}»):\n\n${last.answer}',
            cards: last.cards,
            chips: last.chips,
            ctx: null,
            offline: true,
          );
        }
      } catch (_) {}
      return AsstResponse(
          answer: 'آفلاین: $msg',
          cards: const [],
          chips: const [],
          offline: true,
          failed: true);
    }
  }
}

final assistantRepositoryProvider = Provider<AssistantRepository>(
    (ref) => AssistantRepository(ref.watch(apiClientProvider)));
