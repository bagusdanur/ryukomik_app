import 'package:flutter/material.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../models/manga_model.dart';

import 'terbaru_card.dart';

class TerbaruGrid extends StatelessWidget {
  final List<MangaModel> mangaList;

  const TerbaruGrid({super.key, required this.mangaList});

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.paddingL),

      sliver: SliverGrid(
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            return TerbaruCard(manga: mangaList[index]);
          },
          childCount: mangaList.length,
          addAutomaticKeepAlives: false,
        ),

        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,

          crossAxisSpacing: AppSizes.paddingS + 2,
          mainAxisSpacing: AppSizes.paddingM + 2,

          childAspectRatio: 0.42,
        ),
      ),
    );
  }
}
