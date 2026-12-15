import 'package:flutter/material.dart';

import '../../../core/constants/app_sizes.dart';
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
                      httpHeaders: const {},
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: const [0.55, 1.0],
                          colors: [
                            Colors.transparent,
                            AppColors.readerBlack.withValues(alpha: 0.84),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      top: 7,
                      left: 7,
                      child: MangaOriginBadge(
                        origin: manga.origin,
                        genre: manga.genre,
                      ),
                    ),
                    if (manga.chapter.isNotEmpty)
                      Positioned(
                        left: 7,
                        right: 7,
                        bottom: 7,
                        child: Align(
                          alignment: Alignment.bottomLeft,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.readerBlack.withValues(
                                alpha: 0.72,
                              ),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: AppColors.primary.withValues(
                                  alpha: 0.45,
                                ),
                                width: 0.8,
                              ),
                            ),
                            child: Text(
                              manga.chapter,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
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
            if (manga.waktu.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                manga.waktu,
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
