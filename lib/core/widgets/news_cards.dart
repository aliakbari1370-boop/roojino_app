import 'package:flutter/material.dart';

import '../../features/news/data/news_repository.dart';
import '../../features/news/presentation/news_detail_page.dart';
import '../theme/app_text.dart';
import '../theme/app_theme.dart';
import '../utils/fa_date.dart';
import 'rcard.dart';

void openNews(BuildContext context, NewsItem n) {
  Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => NewsDetailPage(slug: n.slug, title: n.title)));
}

/// کاور خبر: عکس شبکه‌ای اگر بود، وگرنه گرادیان برند با آیکون (هیچ‌وقت خطا یا خالی نمی‌دهد).
class NewsCover extends StatelessWidget {
  const NewsCover({super.key, required this.image, this.icon = Icons.newspaper});
  final String? image;
  final IconData icon;

  Widget _fallback() => DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [AppColors.brandDeep, AppColors.brandMid, AppColors.brandLight],
          ),
        ),
        child: Center(
            child: Icon(icon, color: Colors.white.withOpacity(0.55), size: 34)),
      );

  @override
  Widget build(BuildContext context) {
    final u = image;
    if (u == null || !u.startsWith('http')) return _fallback();
    return Image.network(
      u,
      fit: BoxFit.cover,
      cacheWidth: 540,
      gaplessPlayback: true,
      errorBuilder: (_, __, ___) => _fallback(),
      loadingBuilder: (_, child, prog) => prog == null ? child : _fallback(),
    );
  }
}

class CategoryChip extends StatelessWidget {
  const CategoryChip(this.text, {super.key, this.onDark = false});
  final String text;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    if (text.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: onDark
            ? Colors.white.withOpacity(0.2)
            : AppColors.brand.withOpacity(0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(text,
          style: AppText.bold(AppText.caption,
              color: onDark ? Colors.white : AppColors.brand)),
    );
  }
}

/// کارت بزرگ خبر با عکس تمام‌عرض و گرادیان تیره زیر عنوان.
class NewsFeatureCard extends StatelessWidget {
  const NewsFeatureCard({
    super.key,
    required this.item,
    this.width,
    this.height = 190,
    this.margin,
  });
  final NewsItem item;
  final double? width;
  final double height;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final br = BorderRadius.circular(AppTheme.radius + 4);
    return Container(
      width: width,
      height: height,
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: br,
        boxShadow: p.isDark
            ? const []
            : const [
                BoxShadow(
                    color: Color(0x22111927), blurRadius: 14, offset: Offset(0, 6))
              ],
      ),
      child: ClipRRect(
        borderRadius: br,
        child: Stack(fit: StackFit.expand, children: [
          NewsCover(image: item.image),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x00000000), Color(0xCC03120B)],
                stops: [0.3, 1],
              ),
            ),
          ),
          Positioned(
            right: 12,
            left: 12,
            bottom: 12,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  CategoryChip(item.category, onDark: true),
                  const Spacer(),
                  Text(FaDate.fromIso(item.publishedAtIso),
                      style: AppText.style(AppText.caption,
                          color: Colors.white70)),
                ]),
                const SizedBox(height: 8),
                Text(item.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.bold(AppText.bodyL,
                        color: Colors.white, height: 1.6)),
              ],
            ),
          ),
          Positioned.fill(
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(onTap: () => openNews(context, item)),
            ),
          ),
        ]),
      ),
    );
  }
}

/// ردیف خبر با بندانگشتی مربعی.
class NewsListCard extends StatelessWidget {
  const NewsListCard({super.key, required this.item, this.margin});
  final NewsItem item;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return RCard(
      margin: margin ?? const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      padding: const EdgeInsets.all(10),
      onTap: () => openNews(context, item),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
              width: 84, height: 84, child: NewsCover(image: item.image)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                CategoryChip(item.category),
                const Spacer(),
                Text(FaDate.fromIso(item.publishedAtIso),
                    style: AppText.style(AppText.caption, color: p.subtext)),
              ]),
              const SizedBox(height: 6),
              Text(item.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.bold(AppText.body, color: p.text, height: 1.6)),
              if (item.excerpt.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(item.excerpt,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.style(AppText.small, color: p.subtext)),
              ],
            ],
          ),
        ),
      ]),
    );
  }
}
