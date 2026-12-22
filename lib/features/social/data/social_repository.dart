import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_constants.dart';
import '../../../core/utils/json_utils.dart';
import 'social_models.dart';

class SocialDetailResult {
  const SocialDetailResult(this.detail, {this.cached = false, this.savedAt});
  final SocialDetail detail;
  final bool cached;
  final DateTime? savedAt;
}

/// تعامل‌های اجتماعی تحلیل‌ها. هدر Bearer را interceptor خودکار می‌گذارد.
/// همه‌ی خطاها ApiException فارسی هستند؛ 401 همیشه «اول وارد شوید».
class SocialRepository {
  SocialRepository(this._client);
  final ApiClient _client;

  Box<dynamic>? get _box => Hive.isBoxOpen(ApiConstants.cacheBox)
      ? Hive.box<dynamic>(ApiConstants.cacheBox)
      : null;

  Future<dynamic> _req(String method, String path, {Object? data}) async {
    try {
      final res = await _client.dio.request<dynamic>(
        path,
        data: data,
        options: Options(method: method),
      );
      return res.data;
    } catch (e) {
      final ex = ApiException.from(e);
      if (ex.statusCode == 401) {
        throw ApiException('اول وارد شوید', statusCode: 401);
      }
      throw ex;
    }
  }

  Map<String, dynamic> _map(dynamic d) {
    if (d is Map) return Map<String, dynamic>.from(d);
    throw ApiException('پاسخ سرور نامعتبر است.');
  }

  Future<SocialDetailResult> detail(int id) async {
    final key = 'social_detail_$id';
    try {
      final j = _map(await _req('GET', '/analysis/$id'));
      try {
        await _box?.put(key, {'json': j, 'savedAt': DateTime.now().toIso8601String()});
      } catch (_) {}
      return SocialDetailResult(SocialDetail.fromJson(j));
    } catch (e) {
      final ex = ApiException.from(e);
      if (ex.statusCode == null || ex.statusCode! >= 500) {
        try {
          final v = _box?.get(key);
          if (v is Map && v['json'] is Map) {
            return SocialDetailResult(
              SocialDetail.fromJson(Map<String, dynamic>.from(v['json'] as Map)),
              cached: true,
              savedAt: DateTime.tryParse('${v['savedAt']}'),
            );
          }
        } catch (_) {}
      }
      throw ex;
    }
  }

  /// {on, count}
  Future<({bool on, int count})> like(int id) async {
    final j = _map(await _req('POST', '/analysis/$id/like'));
    return (on: j['on'] == true, count: jInt(j['count']));
  }

  Future<bool> bookmark(int id) async {
    final j = _map(await _req('POST', '/analysis/$id/bookmark'));
    return j['on'] == true;
  }

  /// {rcount, ravg}
  Future<({int rcount, double ravg})> reviewSet(int id, int rating, String body) async {
    final j = _map(await _req('POST', '/analysis/$id/review',
        data: {'rating': rating, 'body': body}));
    return (rcount: jInt(j['rcount']), ravg: jNum(j['ravg']));
  }

  Future<({int rcount, double ravg})> reviewDelete(int id) async {
    final j = _map(await _req('DELETE', '/analysis/$id/review'));
    return (rcount: jInt(j['rcount']), ravg: jNum(j['ravg']));
  }

  Future<List<SocialComment>> comments(int id) async {
    final d = await _req('GET', '/analysis/$id/comments');
    return [
      for (final c in jList(d))
        if (c is Map) SocialComment.fromJson(Map<String, dynamic>.from(c))
    ];
  }

  /// true یعنی نظر در انتظار تأیید مدیر است.
  Future<bool> commentPost(int id, String body, {int? parentId}) async {
    final j = _map(await _req('POST', '/analysis/$id/comments', data: {
      'body': body,
      if (parentId != null) 'parent_id': parentId,
    }));
    return j['pending'] == true;
  }

  Future<SocialComment?> vote(SocialComment c, bool like) async {
    final j = _map(await _req('POST', '/comments/${c.id}/vote/${like ? 'like' : 'dislike'}'));
    return c.copyWith(likes: jInt(j['likes']), dislikes: jInt(j['dislikes']), my: jInt(j['my']));
  }

  Future<void> commentDelete(int id) async {
    await _req('DELETE', '/comments/$id');
  }

  Future<BuyResult> buy(int id) async {
    try {
      final res = await _client.dio.post<dynamic>('/analysis/$id/buy');
      final d = res.data;
      return BuyResult(ok: true, already: d is Map && d['already'] == true);
    } catch (e) {
      final ex = ApiException.from(e);
      if (ex.statusCode == 401) {
        throw ApiException('اول وارد شوید', statusCode: 401);
      }
      if (ex.statusCode == 422) {
        var site = '';
        if (e is DioException) {
          final data = e.response?.data;
          if (data is Map) site = jStr(data['site_url']);
        }
        return BuyResult(ok: false, message: ex.message, siteUrl: site);
      }
      throw ex;
    }
  }

  Future<void> report(int id, String reason) async {
    await _req('POST', '/analysis/$id/report', data: {'reason': reason});
  }

  /// {on, count}
  Future<({bool on, int count})> follow(String handle) async {
    final j = _map(await _req('POST', '/u/${Uri.encodeComponent(handle)}/follow'));
    return (on: j['on'] == true, count: jInt(j['count']));
  }
}

final socialRepositoryProvider =
    Provider<SocialRepository>((ref) => SocialRepository(ref.watch(apiClientProvider)));
