import 'package:flutter/material.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../models/search_model.dart';

import 'search_card.dart';

class SearchGrid extends StatelessWidget {
  final List<SearchModel> results;

  const SearchGrid({super.key, required this.results});

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.paddingL),

      sliver: SliverGrid(
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            return SearchCard(manga: results[index]);
          },
          childCount: results.length,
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
