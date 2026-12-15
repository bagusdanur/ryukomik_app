import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/services/app_image_cache.dart';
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
  bool _useFallbackProxy = false;

  @override
  void didUpdateWidget(covariant ChapterImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.image != widget.image) {
      _retryAttempt = 0;
      _useFallbackProxy = false;
    }
  }

  String _shortErrorLabel(Object error) {
    final text = error.toString();
    if (text.contains('TimeoutException') || text.contains('timed out')) {
      return 'Koneksi timeout';
    }
    final statusMatch = RegExp(r'\b(4\d\d|5\d\d)\b').firstMatch(text);
    if (statusMatch != null) {
      return 'Server HTTP ${statusMatch.group(1)}';
    }
    if (text.contains('SocketException') ||
        text.contains('Failed host lookup')) {
      return 'Host tidak dapat dijangkau';
    }
    return 'Periksa koneksi lalu coba lagi';
  }

  Future<void> _retry(String currentUrl) async {
    try {
      await CachedNetworkImage.evictFromCache(
        currentUrl,
        cacheManager: AppImageCache.chapterManager,
      );
    } catch (_) {
      // Ignore cache eviction errors before retrying.
    }
    if (!mounted) return;
    setState(() {
      _retryAttempt++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final primaryUrl = ApiEndpoints.normalizeImageUrl(widget.image);
    final fallbackUrl = ApiEndpoints.fallbackProxyImageUrl(primaryUrl);
    final activeUrl = _useFallbackProxy && fallbackUrl != null
        ? fallbackUrl
        : primaryUrl;
    final headers = ApiEndpoints.imageHeadersFor(activeUrl);

    if (activeUrl.isEmpty) {
      return _buildErrorCard(
        activeUrl: activeUrl,
        detail: 'URL gambar kosong',
      );
    }

    return RepaintBoundary(
      child: CachedNetworkImage(
        key: ValueKey('${activeUrl}_$_retryAttempt'),
        imageUrl: activeUrl,
        cacheManager: AppImageCache.chapterManager,
        httpHeaders: headers.isEmpty ? null : headers,
        fit: BoxFit.fitWidth,
        width: double.infinity,
        filterQuality: FilterQuality.low,
        fadeInDuration: const Duration(milliseconds: 100),
        memCacheWidth: widget.highQuality ? null : 900,
        progressIndicatorBuilder: (context, url, progress) {
          return _buildLoadingCard(progress.progress);
        },
        errorWidget: (context, url, error) {
          if (!_useFallbackProxy && fallbackUrl != null) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted || _useFallbackProxy) return;
              setState(() {
                _useFallbackProxy = true;
              });
            });
            return _buildLoadingCard(null);
          }

          return _buildErrorCard(
            activeUrl: activeUrl,
            detail: _shortErrorLabel(error),
          );
        },
      ),
    );
  }

  Widget _buildLoadingCard(double? progress) {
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
              value: progress,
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
  }

  Widget _buildErrorCard({required String activeUrl, required String detail}) {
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
          const SizedBox(height: 4),
          Text(
            detail,
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: activeUrl.isEmpty
                ? null
                : () => unawaited(_retry(activeUrl)),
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
  }
}
