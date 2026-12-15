import 'package:flutter/material.dart';

import '../../../core/services/api_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_cached_image.dart';
import '../../../models/search_model.dart';
import '../../detail/detail_page.dart';

class SearchCard extends StatelessWidget {
  final SearchModel manga;

  const SearchCard({super.key, required this.manga});

  @override
  Widget build(BuildContext context) {
    void openDetail() {
      final slug = ApiService.slugFromLink(manga.detailLink);
      if (slug.isEmpty) return;

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => DetailPage(slug: slug, source: manga.source),
        ),
      );
    }

    return RepaintBoundary(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: openDetail,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            AspectRatio(
              aspectRatio: 0.68,

              child: AppCachedImage(
                imageUrl: manga.image,
                width: double.infinity,
                height: double.infinity,
                fit: BoxFit.cover,
                borderRadius: BorderRadius.circular(12),
                memCacheWidth: 360,
              ),
            ),

            const SizedBox(height: 6),

            SizedBox(
              height: 32,
              child: Text(
                manga.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  height: 1.2,
                ),
              ),
            ),

            const SizedBox(height: 2),

            SizedBox(
              height: 14,
              child: Text(
                manga.update,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 11,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
