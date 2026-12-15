import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_cached_image.dart';
import '../../../core/widgets/manga_origin_badge.dart';
import '../../../models/manga_model.dart';
import '../../detail/detail_page.dart';

class TerbaruCard extends StatelessWidget {
  final MangaModel manga;

  const TerbaruCard({super.key, required this.manga});

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) =>
                  DetailPage(slug: manga.slug, source: manga.source),
            ),
          );
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            AspectRatio(
              aspectRatio: 0.68,

              child: Stack(
                children: [
                  Positioned.fill(
                    child: AppCachedImage(
                      imageUrl: manga.image,
                      width: double.infinity,
                      height: double.infinity,
                      fit: BoxFit.cover,
                      borderRadius: BorderRadius.circular(12),
                      memCacheWidth: 360,
                      httpHeaders: const {},
                    ),
                  ),

                  Positioned(
                    top: 8,
                    left: 8,
                    child: MangaOriginBadge(
                      origin: manga.origin,
                      genre: manga.genre,
                      showBackground: false,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 8),

            SizedBox(
              height: 32,
              child: Text(
                manga.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                ),
              ),
            ),

            const SizedBox(height: 4),

            Text(
              manga.chapter,

              maxLines: 1,
              overflow: TextOverflow.ellipsis,

              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),

            const SizedBox(height: 3),

            SizedBox(
              height: 12,
              child: Text(
                manga.waktu,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 10,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
