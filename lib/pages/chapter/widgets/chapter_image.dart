import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_loading.dart';

class ChapterImage extends StatelessWidget {
  final String image;
  final bool highQuality;

  const ChapterImage({
    super.key,
    required this.image,
    required this.highQuality,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedUrl = ApiEndpoints.normalizeImageUrl(image);
    final headers = ApiEndpoints.imageHeadersFor(resolvedUrl);

    return RepaintBoundary(
      child: CachedNetworkImage(
        imageUrl: resolvedUrl,
        httpHeaders: headers.isEmpty ? null : headers,
        fit: BoxFit.fitWidth,
        width: double.infinity,
        filterQuality: FilterQuality.low,
        fadeInDuration: const Duration(milliseconds: 80),
        memCacheWidth: highQuality ? null : 900,
        placeholder: (context, url) {
          return Container(
            height: 400,
            color: AppColors.readerBlack,
            child: const AppLoading(size: 24),
          );
        },
        errorWidget: (context, url, error) {
          return Container(
            height: 400,
            color: AppColors.readerBlack,
            child: const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.broken_image_outlined,
                    color: AppColors.textMuted,
                    size: 30,
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Gambar gagal dimuat.',
                    style: TextStyle(color: AppColors.textMuted),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
