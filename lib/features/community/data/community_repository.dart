import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import 'community_models.dart';

/// خواندن و تعامل پروفایل/اکسپلورر. هدر Bearer را interceptor خودکار می‌گذارد.
/// همه‌ی خطاها ApiException فارسی‌اند؛ 401 همیشه «اول وارد شوید».
class CommunityRepository {
  CommunityRepository(this._client);
  final ApiClient _client;

  ApiException _wrap(Object e) {
    final ex = ApiException.from(e);
    if (ex.statusCode == 401) return ApiException('اول وارد شوید', statusCode: 401);
    return ex;
  }

  Map<String, dynamic> _map(dynamic d) {
    if (d is Map) return Map<String, dynamic>.from(d);
    throw ApiException('پاسخ سرور نامعتبر است.');
  }

  Future<Map<String, dynamic>> _get(String path, {Map<String, dynamic>? query}) async {
    try {
      final q = <String, dynamic>{};
      query?.forEach((k, v) {
        if (v != null && '$v'.isNotEmpty) q[k] = v;
      });
      final res = await _client.dio.get<dynamic>(path, queryParameters: q);
      return _map(res.data);
    } catch (e) {
      throw _wrap(e);
    }
  }

  Future<CommunityPage> explore({
    String? t,
    String o = 'new',
    String? s,
    String q = '',
    int page = 1,
  }) async =>
      CommunityPage.fromJson(await _get('/explore',
          query: {'t': t, 'o': o == 'new' ? null : o, 's': s, 'q': q, 'page': page}));

  Future<AnalystsResult> analysts(String g) async =>
      AnalystsResult.fromJson(await _get('/analysts-rank', query: {'g': g}));

  Future<CommunityPage> profile(String handle, {int page = 1, String? t}) async =>
      CommunityPage.fromJson(
          await _get('/u/${Uri.encodeComponent(handle)}', query: {'page': page, 't': t}),
          withProfile: true);

  Future<List<CommunityAuthor>> people(String handle, String kind) async {
    final j = await _get('/u/${Uri.encodeComponent(handle)}/$kind');
    final raw = j['data'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((e) => CommunityAuthor.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<CommunityPage> followingFeed(int page) async =>
      CommunityPage.fromJson(await _get('/following', query: {'page': page}));

  Future<CommunityPage> savedFeed(int page) async =>
      CommunityPage.fromJson(await _get('/saved', query: {'page': page}));

  Future<MyProfile> myProfile() async => MyProfile.fromJson(await _get('/profile'));

  /// ذخیره‌ی پروفایل. فقط فیلدهای غیر null فرستاده می‌شوند.
  Future<MyProfile> updateProfile({
    String? username,
    String? bio,
    String? avatarPath,
    bool removeAvatar = false,
  }) async {
    try {
      final form = FormData.fromMap({
        if (username != null) 'username': username,
        if (bio != null) 'bio': bio,
        if (removeAvatar) 'remove_avatar': '1',
        if (avatarPath != null && avatarPath.isNotEmpty)
          'avatar': await MultipartFile.fromFile(avatarPath),
      });
      final res = await _client.dio.post<dynamic>('/profile', data: form);
      _map(res.data);
    } catch (e) {
      throw _wrap(e);
    }
    return myProfile();
  }
}

final communityRepositoryProvider =
    Provider<CommunityRepository>((ref) => CommunityRepository(ref.watch(apiClientProvider)));
