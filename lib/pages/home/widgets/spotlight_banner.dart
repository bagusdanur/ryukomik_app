import 'dart:async';

import 'package:flutter/material.dart';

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
    timer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || !controller.hasClients || items.length < 2) return;
      final next = (activeIndex + 1) % items.length;
      controller.animateToPage(
        next,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOut,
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

    return SizedBox(
      height: 310,
      child: Stack(
        children: [
          PageView.builder(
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
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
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
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        AppCachedImage(
                          imageUrl: manga.image,
                          fit: BoxFit.cover,
                          memCacheWidth: 900,
                        ),

                        Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                AppColors.readerBlack.withValues(alpha: 0.08),
                                AppColors.background.withValues(alpha: 0.92),
                              ],
                            ),
                          ),
                        ),

                        Positioned(
                          left: 16,
                          right: 16,
                          bottom: 16,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  _Badge(
                                    text: manga.origin.isNotEmpty
                                        ? manga.origin
                                        : 'Update',
                                  ),
                                  const SizedBox(width: 8),
                                  _Badge(
                                    text: manga.waktu.isNotEmpty
                                        ? manga.waktu
                                        : 'Terbaru',
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(
                                manga.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 23,
                                  fontWeight: FontWeight.w900,
                                  height: 1.12,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.menu_book_rounded,
                                    size: 18,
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
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),

          Positioned(
            right: 34,
            bottom: 18,
            child: Row(
              children: List.generate(
                items.length,
                (index) => AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: activeIndex == index ? 18 : 6,
                  height: 6,
                  margin: const EdgeInsets.only(left: 5),
                  decoration: BoxDecoration(
                    color: activeIndex == index
                        ? AppColors.primary
                        : AppColors.textMuted,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String text;

  const _Badge({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }
}
