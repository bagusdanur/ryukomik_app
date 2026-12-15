import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../constants/api_endpoints.dart';
import '../constants/app_assets.dart';
import '../services/app_image_cache.dart';
import '../theme/app_colors.dart';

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

  Widget _buildErrorBox() {
    return Container(
      width: width,
      height: height,
      color: AppColors.surface,
      alignment: Alignment.center,
      child:
          errorIcon ??
          const Icon(Icons.broken_image_rounded, color: AppColors.textMuted),
    );
  }

  @override
  Widget build(BuildContext context) {
    final normalized = ApiEndpoints.normalizeImageUrl(imageUrl);
    final resolvedUrl = normalized.isEmpty
        ? AppAssets.placeholderImage
        : normalized;
    final autoHeaders = ApiEndpoints.imageHeadersFor(resolvedUrl);
    final mergedHeaders = {
      ...autoHeaders,
      if (httpHeaders != null) ...httpHeaders!,
    };
    final fallbackUrl = normalized.isEmpty
        ? null
        : ApiEndpoints.fallbackProxyImageUrl(resolvedUrl);

    final child = CachedNetworkImage(
      imageUrl: resolvedUrl,
      cacheManager: AppImageCache.coverManager,
      width: width,
      height: height,
      fit: fit,
      filterQuality: FilterQuality.low,
      fadeInDuration: const Duration(milliseconds: 120),
      fadeOutDuration: const Duration(milliseconds: 80),
      memCacheWidth: memCacheWidth,
      httpHeaders: mergedHeaders.isEmpty ? null : mergedHeaders,
      useOldImageOnUrlChange: true,
      placeholder: (context, url) =>
          _ImagePlaceholder(width: width, height: height),
      errorWidget: (context, url, error) {
        if (fallbackUrl == null) return _buildErrorBox();
        final fallbackHeaders = ApiEndpoints.imageHeadersFor(fallbackUrl);
        return CachedNetworkImage(
          imageUrl: fallbackUrl,
          cacheManager: AppImageCache.coverManager,
          width: width,
          height: height,
          fit: fit,
          filterQuality: FilterQuality.low,
          fadeInDuration: const Duration(milliseconds: 120),
          fadeOutDuration: const Duration(milliseconds: 80),
          memCacheWidth: memCacheWidth,
          httpHeaders: fallbackHeaders.isEmpty ? null : fallbackHeaders,
          placeholder: (context, url) =>
              _ImagePlaceholder(width: width, height: height),
          errorWidget: (context, url, error) => _buildErrorBox(),
        );
      },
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
