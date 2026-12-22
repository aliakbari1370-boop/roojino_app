import '../../../core/utils/analysis_media_model.dart';
import '../../../core/utils/json_utils.dart';
import '../../analysis_chart/data/analysis_chart_model.dart';

class SocialReview {
  const SocialReview({
    required this.id,
    required this.rating,
    required this.body,
    required this.user,
    required this.mine,
  });

  final int id;
  final int rating;
  final String body;
  final String user;
  final bool mine;

  factory SocialReview.fromJson(Map<String, dynamic> j) => SocialReview(
        id: jInt(j['id']),
        rating: jInt(j['rating']),
        body: jStr(j['body']),
        user: jStr(j['user']),
        mine: j['mine'] == true,
      );
}

class SocialDetail {
  const SocialDetail({
    required this.id,
    required this.title,
    required this.slug,
    required this.visibility,
    required this.price,
    required this.teaser,
    required this.body,
    required this.level,
    required this.likes,
    required this.liked,
    required this.bookmarked,
    required this.rcount,
    required this.ravg,
    required this.myRating,
    required this.myReviewBody,
    required this.reviews,
    required this.isMine,
    required this.followers,
    required this.following,
    required this.authorName,
    required this.authorHandle,
    required this.updatedAtIso,
    required this.siteUrl,
    this.media = const <AnalysisMediaItem>[],
    this.chart,
  });

  final List<AnalysisMediaItem> media;

  /// نمودار تحلیل (ابزارها و اندیکاتورها) اگر تحلیل روی نمودار ساخته شده باشد.
  final AcSpec? chart;
  final int id;
  final String title;
  final String slug;
  final String visibility;
  final int price;
  final String teaser;
  final String? body;
  final String level; // full | login | buy
  final int likes;
  final bool liked;
  final bool bookmarked;
  final int rcount;
  final double ravg;
  final int myRating; // 0 = ندارد
  final String myReviewBody;
  final List<SocialReview> reviews;
  final bool isMine;
  final int followers;
  final bool following;
  final String authorName;
  final String authorHandle;
  final String updatedAtIso;
  final String siteUrl;

  bool get isFull => level == 'full';

  factory SocialDetail.fromJson(Map<String, dynamic> j) {
    final author = jMap(j['author']);
    final my = j['myReview'] is Map ? jMap(j['myReview']) : null;
    return SocialDetail(
      id: jInt(j['id']),
      title: jStr(j['title']),
      slug: jStr(j['slug']),
      visibility: jStr(j['visibility']),
      price: jInt(j['price']),
      teaser: jStr(j['teaser']),
      body: j['body'] == null ? null : jStr(j['body']),
      level: jStr(j['level']).isEmpty ? 'login' : jStr(j['level']),
      likes: jInt(j['likes']),
      liked: j['liked'] == true,
      bookmarked: j['bookmarked'] == true,
      rcount: jInt(j['rcount']),
      ravg: jNum(j['ravg']),
      myRating: my == null ? 0 : jInt(my['rating']),
      myReviewBody: my == null ? '' : jStr(my['body']),
      reviews: [
        for (final r in jList(j['reviews']))
          if (r is Map) SocialReview.fromJson(Map<String, dynamic>.from(r))
      ],
      isMine: j['is_mine'] == true,
      followers: jInt(j['followers']),
      following: j['following'] == true,
      authorName: jStr(author['name']),
      authorHandle: jStr(author['handle']),
      updatedAtIso: jStr(j['updated_at_iso']),
      siteUrl: jStr(j['site_url']),
      media: AnalysisMediaItem.listFrom(j['media']),
      chart: AcSpec.fromJson(j['chart']),
    );
  }
}

class SocialComment {
  const SocialComment({
    required this.id,
    required this.body,
    required this.likes,
    required this.dislikes,
    required this.my,
    required this.parentId,
    required this.user,
    required this.mine,
    required this.createdAt,
  });

  final int id;
  final String body;
  final int likes;
  final int dislikes;
  final int my; // 1 | 0 | -1
  final int? parentId;
  final String user;
  final bool mine;
  final String createdAt;

  SocialComment copyWith({int? likes, int? dislikes, int? my}) => SocialComment(
        id: id,
        body: body,
        likes: likes ?? this.likes,
        dislikes: dislikes ?? this.dislikes,
        my: my ?? this.my,
        parentId: parentId,
        user: user,
        mine: mine,
        createdAt: createdAt,
      );

  factory SocialComment.fromJson(Map<String, dynamic> j) => SocialComment(
        id: jInt(j['id']),
        body: jStr(j['body']),
        likes: jInt(j['likes']),
        dislikes: jInt(j['dislikes']),
        my: jInt(j['my']),
        parentId: j['parent_id'] == null ? null : jInt(j['parent_id']),
        user: jStr(j['user']),
        mine: j['mine'] == true,
        createdAt: jStr(j['created_at']),
      );
}

/// نتیجه‌ی خرید: already=true یعنی قبلاً خریده بود. siteUrl فقط وقتی موجودی کم است.
class BuyResult {
  const BuyResult({required this.ok, this.already = false, this.message = '', this.siteUrl = ''});
  final bool ok;
  final bool already;
  final String message;
  final String siteUrl;
}
