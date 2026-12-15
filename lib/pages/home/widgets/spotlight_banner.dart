import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_cached_image.dart';
import '../../../models/manga_model.dart';
import '../../detail/detail_page.dart';

class SpotlightBanner extends StatefulWidget {
  final List<MangaModel> items;
  final bool autoPlay;

  const SpotlightBanner({super.key, required this.items, this.autoPlay = true});

  @override
  State<SpotlightBanner> createState() => _SpotlightBannerState();
}

class _SpotlightBannerState extends State<SpotlightBanner> {
  final PageController controller = PageController();
  Timer? timer;
  int activeIndex = 0;
  late List<MangaModel> limitedItems;

  List<MangaModel> get items => limitedItems;

  @override
  void initState() {
    super.initState();
    limitedItems = widget.items.take(6).toList(growable: false);
    if (widget.autoPlay) {
      _startTimer();
    }
  }

  @override
  void didUpdateWidget(covariant SpotlightBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(widget.items, oldWidget.items)) {
      limitedItems = widget.items.take(6).toList(growable: false);
      if (activeIndex >= limitedItems.length && limitedItems.isNotEmpty) {
        activeIndex = 0;
      }
    }
    if (widget.autoPlay == oldWidget.autoPlay) return;

    if (widget.autoPlay) {
      _startTimer();
    } else {
      _stopTimer();
    }
  }

  void _startTimer() {
    _stopTimer();
    timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || !controller.hasClients || items.length < 2) return;
      final next = (activeIndex + 1) % items.length;
      controller.animateToPage(
        next,
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
      );
    });
  }

  void _stopTimer() {
    timer?.cancel();
    timer = null;
  }

  @override
  void dispose() {
    _stopTimer();
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    return Column(
      children: [
        SizedBox(
          height: 316,
          child: PageView.builder(
            controller: controller,
            itemCount: items.length,
            onPageChanged: (index) {
              setState(() {
                activeIndex = index;
              });
            },
            itemBuilder: (context, index) {
              final manga = items[index];

              return Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSizes.pagePadding,
                ),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    if (manga.slug.isEmpty) return;

                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => DetailPage(
                          slug: manga.slug,
                          source: manga.source,
                        ),
                      ),
                    );
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(AppSizes.radiusL + 4),
                      border: Border.all(
                        color: AppColors.textPrimary.withValues(alpha: 0.08),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.readerBlack.withValues(alpha: 0.45),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppSizes.radiusL + 4),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          AppCachedImage(
                            imageUrl: manga.image,
                            fit: BoxFit.cover,
                            memCacheWidth: 900,
                          ),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                stops: const [0.0, 0.35, 0.7, 1.0],
                                colors: [
                                  AppColors.readerBlack.withValues(alpha: 0.42),
                                  Colors.transparent,
                                  AppColors.background.withValues(alpha: 0.72),
                                  AppColors.background.withValues(alpha: 0.96),
                                ],
                              ),
                            ),
                          ),
                          Positioned(
                            top: 14,
                            left: 14,
                            right: 14,
                            child: Row(
                              children: [
                                _SpotlightPill(
                                  text: manga.origin.isNotEmpty
                                      ? manga.origin.toUpperCase()
                                      : 'SOROTAN',
                                  accent: true,
                                ),
                                if (manga.waktu.isNotEmpty) ...[
                                  const SizedBox(width: 8),
                                  _SpotlightPill(text: manga.waktu),
                                ],
                              ],
                            ),
                          ),
                          Positioned(
                            left: 16,
                            right: 16,
                            bottom: 16,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  manga.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                    height: 1.15,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Row(
                                        children: [
                                          const Icon(
                                            Icons.auto_stories_rounded,
                                            size: 16,
                                            color: AppColors.primary,
                                          ),
                                          const SizedBox(width: 6),
                                          Expanded(
                                            child: Text(
                                              manga.chapter.isNotEmpty
                                                  ? manga.chapter
                                                  : 'Chapter terbaru',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                color: AppColors.textSecondary,
                                                fontSize: 13,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          colors: [
                                            AppColors.primary,
                                            AppColors.primaryDark,
                                          ],
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          AppSizes.radiusPill,
                                        ),
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            'Baca',
                                            style: TextStyle(
                                              color: AppColors.textPrimary,
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                          SizedBox(width: 4),
                                          Icon(
                                            Icons.arrow_forward_rounded,
                                            color: AppColors.textPrimary,
                                            size: 14,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        if (items.length > 1) ...[
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              items.length,
              (index) => AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                width: activeIndex == index ? 20 : 6,
                height: 6,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                decoration: BoxDecoration(
                  color: activeIndex == index
                      ? AppColors.primary
                      : AppColors.borderStrong,
                  borderRadius: BorderRadius.circular(AppSizes.radiusPill),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _SpotlightPill extends StatelessWidget {
  final String text;
  final bool accent;

  const _SpotlightPill({required this.text, this.accent = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: accent
            ? AppColors.primary.withValues(alpha: 0.92)
            : AppColors.readerBlack.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(AppSizes.radiusPill),
        border: accent
            ? null
            : Border.all(
                color: AppColors.textPrimary.withValues(alpha: 0.14),
              ),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.3,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }
}
