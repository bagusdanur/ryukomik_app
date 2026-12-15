import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/theme/app_colors.dart';

class ChapterImage extends StatefulWidget {
  final String image;
  final bool highQuality;
  final int? pageNumber;

  const ChapterImage({
    super.key,
    required this.image,
    required this.highQuality,
    this.pageNumber,
  });

  @override
  State<ChapterImage> createState() => _ChapterImageState();
}

class _ChapterImageState extends State<ChapterImage> {
  int _retryAttempt = 0;

  @override
  Widget build(BuildContext context) {
    final resolvedUrl = ApiEndpoints.normalizeImageUrl(widget.image);
    final headers = ApiEndpoints.imageHeadersFor(resolvedUrl);

    return RepaintBoundary(
      child: CachedNetworkImage(
        key: ValueKey('${resolvedUrl}_$_retryAttempt'),
        imageUrl: resolvedUrl,
        httpHeaders: headers.isEmpty ? null : headers,
        fit: BoxFit.fitWidth,
        width: double.infinity,
        filterQuality: FilterQuality.low,
        fadeInDuration: const Duration(milliseconds: 100),
        memCacheWidth: widget.highQuality ? null : 900,
        progressIndicatorBuilder: (context, url, progress) {
          return Container(
            height: 360,
            color: AppColors.readerBlack,
            alignment: Alignment.center,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 26,
                  height: 26,
                  child: CircularProgressIndicator(
                    value: progress.progress,
                    color: AppColors.primary,
                    backgroundColor: AppColors.surfaceAlt,
                    strokeWidth: 2.6,
                  ),
                ),
                if (widget.pageNumber != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    'Halaman ${widget.pageNumber}',
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
          );
        },
        errorWidget: (context, url, error) {
          return Container(
            height: 300,
            color: AppColors.readerBlack,
            alignment: Alignment.center,
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.broken_image_outlined,
                  color: AppColors.textMuted,
                  size: 30,
                ),
                const SizedBox(height: 8),
                Text(
                  widget.pageNumber != null
                      ? 'Halaman ${widget.pageNumber} gagal dimuat.'
                      : 'Gambar gagal dimuat.',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () {
                    setState(() {
                      _retryAttempt++;
                    });
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textPrimary,
                    backgroundColor: AppColors.surface,
                    side: const BorderSide(color: AppColors.borderStrong),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppSizes.radiusPill),
                    ),
                  ),
                  icon: const Icon(Icons.refresh_rounded, size: 16),
                  label: const Text(
                    'Muat Ulang',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
