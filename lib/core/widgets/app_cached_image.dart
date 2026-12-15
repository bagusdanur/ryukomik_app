import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../constants/app_assets.dart';
import '../services/demo_preview_data.dart';
import '../theme/app_colors.dart';
import 'preview_artwork.dart';

class AppCachedImage extends StatelessWidget {
  final String imageUrl;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;
  final Widget? errorIcon;
  final int? memCacheWidth;
  final Map<String, String>? httpHeaders;

  const AppCachedImage({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.errorIcon,
    this.memCacheWidth,
    this.httpHeaders,
  });

  @override
  Widget build(BuildContext context) {
    final Widget child = DemoPreviewData.isPreviewImage(imageUrl)
        ? PreviewArtwork(uri: imageUrl, width: width, height: height)
        : CachedNetworkImage(
      imageUrl: imageUrl.isEmpty ? AppAssets.placeholderImage : imageUrl,
      width: width,
      height: height,
      fit: fit,
      filterQuality: FilterQuality.low,
      fadeInDuration: const Duration(milliseconds: 120),
      fadeOutDuration: const Duration(milliseconds: 80),
      memCacheWidth: memCacheWidth,
      httpHeaders: httpHeaders,
      useOldImageOnUrlChange: true,
      placeholder: (context, url) =>
          _ImagePlaceholder(width: width, height: height),
      errorWidget: (context, url, error) => Container(
        width: width,
        height: height,
        color: AppColors.surface,
        alignment: Alignment.center,
        child:
            errorIcon ??
            const Icon(Icons.broken_image_rounded, color: AppColors.textMuted),
      ),
    );

    if (borderRadius == null) return child;

    return ClipRRect(borderRadius: borderRadius!, child: child);
  }
}

class _ImagePlaceholder extends StatelessWidget {
  final double? width;
  final double? height;

  const _ImagePlaceholder({this.width, this.height});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      color: AppColors.surface,
      alignment: Alignment.center,
      child: const Icon(
        Icons.image_outlined,
        color: AppColors.textMuted,
        size: 22,
      ),
    );
  }
}
