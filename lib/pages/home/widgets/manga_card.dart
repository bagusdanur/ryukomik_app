import 'package:flutter/material.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_cached_image.dart';
import '../../../core/widgets/manga_origin_badge.dart';
import '../../../models/manga_model.dart';
import '../../detail/detail_page.dart';

class MangaCard extends StatelessWidget {
  final MangaModel manga;
  final double? width;

  const MangaCard({super.key, required this.manga, this.width});

  @override
  Widget build(BuildContext context) {
    final spacing = AppSizes.paddingS + 2;
    final cardWidth = width ?? _cardWidthFor(context, spacing);

    return RepaintBoundary(
      child: GestureDetector(
        onTap: () {
          if (manga.slug.isEmpty) return;

          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) =>
                  DetailPage(slug: manga.slug, source: manga.source),
            ),
          );
        },
        behavior: HitTestBehavior.opaque,
        child: Container(
          width: cardWidth,
          margin: EdgeInsets.only(right: spacing),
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
                        borderRadius: BorderRadius.circular(AppSizes.radiusM),
                        memCacheWidth: 320,
                      ),
                    ),

                    Positioned(
                      top: AppSizes.paddingS,
                      left: AppSizes.paddingS,
                      child: MangaOriginBadge(
                        origin: manga.origin,
                        genre: manga.genre,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: AppSizes.paddingS),

              SizedBox(
                height: 34,
                child: Text(
                  manga.title.isNotEmpty ? manga.title : '-',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    height: 1.2,
                  ),
                ),
              ),

              const SizedBox(height: 4),

              Text(
                manga.chapter.isNotEmpty ? manga.chapter : '-',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),

              const SizedBox(height: 3),

              Text(
                manga.waktu.isNotEmpty ? manga.waktu : '',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  double _cardWidthFor(BuildContext context, double spacing) {
    final availableWidth =
        MediaQuery.sizeOf(context).width -
        (AppSizes.paddingL * 2) -
        (spacing * 2);
    return availableWidth / 2.65;
  }
}
