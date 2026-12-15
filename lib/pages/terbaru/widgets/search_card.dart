import 'package:flutter/material.dart';

import '../../../core/constants/app_sizes.dart';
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
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppSizes.comicCardRadius),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    AppCachedImage(
                      imageUrl: manga.image,
                      width: double.infinity,
                      height: double.infinity,
                      fit: BoxFit.cover,
                      memCacheWidth: 360,
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: const [0.6, 1.0],
                          colors: [
                            Colors.transparent,
                            AppColors.readerBlack.withValues(alpha: 0.72),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 34,
              child: Text(
                manga.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  height: 1.25,
                ),
              ),
            ),
            if (manga.update.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                manga.update,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
