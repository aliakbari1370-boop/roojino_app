import '../../../core/utils/json_utils.dart';

String? _s(dynamic v) {
  if (v == null) return null;
  final s = '$v';
  return s.isEmpty ? null : s;
}

int? _i(dynamic v) => v is num ? v.toInt() : int.tryParse('${v ?? ''}');

/// نویسنده / کاربر عمومی. فیلدهای اضافه (رتبه، دنبال‌کردن) فقط در لیست‌های مربوطه پر می‌شوند.
class CommunityAuthor {
  const CommunityAuthor({
    required this.id,
    required this.name,
    required this.handle,
    this.username,
    this.avatarUrl,
    this.verified = false,
    this.bio,
    this.followers,
    this.isFollowing = false,
    this.me = false,
    this.n,
    this.f,
    this.l,
    this.s,
    this.score,
  });

  final int id;
  final String name;
  final String handle;
  final String? username;
  final String? avatarUrl;
  final bool verified;
  final String? bio;
  final int? followers;
  final bool isFollowing;
  final bool me;
  final int? n;
  final int? f;
  final int? l;
  final int? s;
  final double? score;

  String get initial {
    final t = name.replaceAll('@', '').trim();
    return t.isEmpty ? '؟' : String.fromCharCode(t.runes.first);
  }

  factory CommunityAuthor.fromJson(Map<String, dynamic> j) {
    final id = jInt(j['id']);
    return CommunityAuthor(
      id: id,
      name: jStr(j['name']).isEmpty ? 'کاربر' : jStr(j['name']),
      handle: jStr(j['handle']).isEmpty ? 'u$id' : jStr(j['handle']),
      username: _s(j['username']),
      avatarUrl: _s(j['avatar_url']),
      verified: j['verified'] == true,
      bio: _s(j['bio']),
      followers: _i(j['followers']),
      isFollowing: j['isFollowing'] == true,
      me: j['me'] == true,
      n: _i(j['n']),
      f: _i(j['f']),
      l: _i(j['l']),
      s: _i(j['s']),
      score: jNumOrNull(j['score']),
    );
  }
}

/// یک تایل تحلیل (اکسپلورر، پروفایل، فید، ذخیره‌شده‌ها).
class CommunityItem {
  const CommunityItem({
    required this.id,
    required this.title,
    required this.slug,
    required this.visibility,
    required this.price,
    required this.views,
    required this.likesCount,
    required this.teaser,
    required this.level,
    required this.locked,
    required this.bookmarked,
    required this.hasVideo,
    required this.mediaCount,
    this.cover,
    this.updatedAt,
    this.author,
  });

  final int id;
  final String title;
  final String slug;
  final String visibility;
  final int price;
  final int views;
  final int likesCount;
  final String teaser;
  final String level;
  final bool locked;
  final bool bookmarked;
  final bool hasVideo;
  final int mediaCount;
  final String? cover;
  final String? updatedAt;
  final CommunityAuthor? author;

  factory CommunityItem.fromJson(Map<String, dynamic> j) => CommunityItem(
        id: jInt(j['id']),
        title: jStr(j['title']),
        slug: jStr(j['slug']),
        visibility: jStr(j['visibility']),
        price: jInt(j['price']),
        views: jInt(j['views']),
        likesCount: jInt(j['likes_count']),
        teaser: jStr(j['teaser']),
        level: jStr(j['level']),
        locked: j['locked'] == true,
        bookmarked: j['bookmarked'] == true,
        hasVideo: j['has_video'] == true,
        mediaCount: jInt(j['media_count']),
        cover: _s(j['cover']),
        updatedAt: _s(j['updated_at']),
        author: j['author'] is Map ? CommunityAuthor.fromJson(jMap(j['author'])) : null,
      );
}

class CommunityProfile {
  const CommunityProfile({
    required this.author,
    required this.mine,
    required this.count,
    required this.countPublic,
    required this.countMembers,
    required this.countPaid,
    required this.followers,
    required this.following,
    required this.isFollowing,
    required this.likes,
    required this.profileUrl,
  });

  final CommunityAuthor author;
  final bool mine;
  final int count;
  final int countPublic;
  final int countMembers;
  final int countPaid;
  final int followers;
  final int following;
  final bool isFollowing;
  final int likes;
  final String profileUrl;

  CommunityProfile copyWith({bool? isFollowing, int? followers}) => CommunityProfile(
        author: author,
        mine: mine,
        count: count,
        countPublic: countPublic,
        countMembers: countMembers,
        countPaid: countPaid,
        followers: followers ?? this.followers,
        following: following,
        isFollowing: isFollowing ?? this.isFollowing,
        likes: likes,
        profileUrl: profileUrl,
      );

  factory CommunityProfile.fromJson(Map<String, dynamic> j) {
    final c = jMap(j['counts']);
    return CommunityProfile(
      author: CommunityAuthor.fromJson(j),
      mine: j['mine'] == true,
      count: jInt(j['count']),
      countPublic: jInt(c['public']),
      countMembers: jInt(c['members']),
      countPaid: jInt(c['paid']),
      followers: jInt(j['followers']),
      following: jInt(j['following']),
      isFollowing: j['isFollowing'] == true,
      likes: jInt(j['likes']),
      profileUrl: jStr(j['profile_url']),
    );
  }
}

/// یک صفحه از فید (explore / following / saved / profile).
class CommunityPage {
  const CommunityPage({
    required this.items,
    required this.hasMore,
    this.nextPage,
    this.topAuthors = const [],
    this.empty,
    this.profile,
  });

  final List<CommunityItem> items;
  final bool hasMore;
  final int? nextPage;
  final List<CommunityAuthor> topAuthors;
  final String? empty;
  final CommunityProfile? profile;

  factory CommunityPage.fromJson(Map<String, dynamic> j, {bool withProfile = false}) =>
      CommunityPage(
        items: jList(j['data'])
            .whereType<Map>()
            .map((e) => CommunityItem.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        hasMore: j['has_more'] == true,
        nextPage: _i(j['next_page']),
        topAuthors: jList(j['top_authors'])
            .whereType<Map>()
            .map((e) => CommunityAuthor.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        empty: _s(j['empty']),
        profile: withProfile ? CommunityProfile.fromJson(j) : null,
      );
}

class AnalystsResult {
  const AnalystsResult({required this.rows, required this.groups});
  final List<CommunityAuthor> rows;
  final List<String> groups;

  factory AnalystsResult.fromJson(Map<String, dynamic> j) => AnalystsResult(
        rows: jList(j['data'])
            .whereType<Map>()
            .map((e) => CommunityAuthor.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        groups: jList(j['groups']).map((e) => '$e').toList(),
      );
}

class MyProfile {
  const MyProfile({
    required this.id,
    required this.name,
    required this.profileUrl,
    this.username,
    this.bio,
    this.avatarUrl,
    this.notifySms = false,
  });

  final int id;
  final String name;
  final String? username;
  final String? bio;
  final String? avatarUrl;
  final bool notifySms;
  final String profileUrl;

  String get handle => (username == null || username!.isEmpty) ? 'u$id' : username!;

  factory MyProfile.fromJson(Map<String, dynamic> j) => MyProfile(
        id: jInt(j['id']),
        name: jStr(j['name']),
        username: _s(j['username']),
        bio: _s(j['bio']),
        avatarUrl: _s(j['avatar_url']),
        notifySms: j['notify_sms'] == true,
        profileUrl: jStr(j['profile_url']),
      );
}
