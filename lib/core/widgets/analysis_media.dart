import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme/app_theme.dart';
import '../utils/analysis_media_model.dart';
import 'news_cards.dart';

Future<void> _openExternal(BuildContext context, String url) async {
  var ok = false;
  try {
    ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  } catch (_) {}
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('باز کردن فایل ممکن نشد.')));
  }
}

/// کاور تحلیل در لیست: تصویر بالای کارت، دقیقاً مثل خبر (با نشان ویدیو).
class AnalysisCover extends StatelessWidget {
  const AnalysisCover({super.key, required this.media, this.height = 160});
  final List<AnalysisMediaItem> media;
  final double height;

  @override
  Widget build(BuildContext context) {
    final cover = AnalysisMediaItem.coverOf(media);
    final video = AnalysisMediaItem.hasVideo(media);
    if (cover == null && !video) return const SizedBox.shrink();
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: Stack(fit: StackFit.expand, children: [
          NewsCover(image: cover, icon: Icons.insights),
          if (video)
            Center(
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.55),
                    shape: BoxShape.circle),
                child: const Icon(Icons.play_arrow_rounded,
                    color: Colors.white, size: 32),
              ),
            ),
          if (media.length > 1)
            Positioned(
              left: 8,
              bottom: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.55),
                    borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.collections_outlined,
                    color: Colors.white, size: 16),
              ),
            ),
        ]),
      ),
    );
  }
}

/// گالری صفحه‌ی تحلیل: اسلاید تصاویر و ویدیو بالای متن.
class AnalysisGallery extends StatefulWidget {
  const AnalysisGallery({super.key, required this.media});
  final List<AnalysisMediaItem> media;

  @override
  State<AnalysisGallery> createState() => _AnalysisGalleryState();
}

class _AnalysisGalleryState extends State<AnalysisGallery> {
  int _i = 0;

  Widget _slide(AnalysisMediaItem m) {
    if (m.isVideo) {
      return InkWell(
        onTap: m.url == null ? null : () => _openExternal(context, m.url!),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [AppColors.brandDeep, AppColors.brandMid],
            ),
          ),
          child: Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(m.locked ? Icons.lock_outline : Icons.play_circle_fill_rounded,
                  color: Colors.white, size: 58),
              const SizedBox(height: 6),
              Text(m.locked ? 'ویدیو برای دسترسی کامل' : 'پخش ویدیو',
                  style: const TextStyle(color: Colors.white, fontSize: 13)),
            ]),
          ),
        ),
      );
    }
    return GestureDetector(
      onTap: (m.locked || m.url == null)
          ? null
          : () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => _FullImage(url: m.url!))),
      child: NewsCover(image: m.url, icon: Icons.insights),
    );
  }

  @override
  Widget build(BuildContext context) {
    final list = widget.media;
    if (list.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: AspectRatio(
          aspectRatio: 16 / 10,
          child: Stack(children: [
            PageView.builder(
              itemCount: list.length,
              onPageChanged: (v) => setState(() => _i = v),
              itemBuilder: (_, i) => _slide(list[i]),
            ),
            if (list.length > 1)
              Positioned(
                bottom: 8,
                left: 0,
                right: 0,
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  for (var k = 0; k < list.length; k++)
                    Container(
                      width: k == _i ? 18 : 7,
                      height: 7,
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(
                        color: k == _i ? AppColors.gold : Colors.white70,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                ]),
              ),
            if (list.any((x) => x.locked && !x.isVideo))
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.55),
                      borderRadius: BorderRadius.circular(12)),
                  child: const Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.lock_outline, color: AppColors.gold, size: 14),
                    SizedBox(width: 4),
                    Text('پیش‌نمایش', style: TextStyle(color: Colors.white, fontSize: 11)),
                  ]),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

class _FullImage extends StatelessWidget {
  const _FullImage({required this.url});
  final String url;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(backgroundColor: Colors.black, foregroundColor: Colors.white),
      body: Center(
        child: InteractiveViewer(
          child: Image.network(url,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const Icon(Icons.broken_image_outlined,
                  color: Colors.white54, size: 48)),
        ),
      ),
    );
  }
}
