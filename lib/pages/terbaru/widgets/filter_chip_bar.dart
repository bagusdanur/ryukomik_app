import 'package:flutter/material.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/theme/app_colors.dart';
import 'comic_filter_sheet.dart';

class FilterChipBar extends StatelessWidget {
  final ComicFilterData filter;
  final ValueChanged<ComicFilterData> onFilterChanged;
  final VoidCallback onOpenFilterSheet;

  const FilterChipBar({
    super.key,
    required this.filter,
    required this.onFilterChanged,
    required this.onOpenFilterSheet,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSizes.paddingXL - 4),
        children: [
          // Filter button (opens sheet)
          GestureDetector(
            onTap: onOpenFilterSheet,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                color: filter.isActive ? AppColors.primary : AppColors.surface,
                borderRadius: BorderRadius.circular(AppSizes.radiusM),
                border: Border.all(
                  color: filter.isActive ? AppColors.primary : AppColors.border,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.tune_rounded,
                    size: 16,
                    color: filter.isActive ? Colors.black : AppColors.textPrimary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    filter.activeCount > 0 ? '${filter.activeCount}' : 'Filter',
                    style: TextStyle(
                      color: filter.isActive
                          ? Colors.black
                          : AppColors.textPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Fast Type Chips
          ...ComicTypeFilter.values.map((type) {
            final isSelected = filter.type == type;
            final label = switch (type) {
              ComicTypeFilter.all => 'Semua',
              ComicTypeFilter.manga => '🇯🇵 Manga',
              ComicTypeFilter.manhwa => '🇰🇷 Manhwa',
              ComicTypeFilter.manhua => '🇨🇳 Manhua',
            };

            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(label),
                selected: isSelected,
                selectedColor: AppColors.primary,
                backgroundColor: AppColors.surface,
                visualDensity: VisualDensity.compact,
                labelStyle: TextStyle(
                  color: isSelected ? Colors.black : AppColors.textPrimary,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  fontSize: 12,
                ),
                side: BorderSide(
                  color: isSelected ? AppColors.primary : AppColors.border,
                ),
                onSelected: (selected) {
                  onFilterChanged(
                    filter.copyWith(type: type),
                  );
                },
              ),
            );
          }),

          // Active Genre Chip (if selected)
          if (filter.genre != null)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Chip(
                label: Text(filter.genre!),
                backgroundColor: AppColors.primarySoft,
                deleteIconColor: AppColors.primary,
                visualDensity: VisualDensity.compact,
                labelStyle: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
                side: const BorderSide(color: AppColors.primary),
                onDeleted: () {
                  onFilterChanged(
                    filter.copyWith(genre: () => null),
                  );
                },
              ),
            ),

          // Active Sort Chip (if not default)
          if (filter.sort != ComicSortFilter.latest)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Chip(
                label: Text(filter.sort.label),
                backgroundColor: AppColors.primarySoft,
                deleteIconColor: AppColors.primary,
                visualDensity: VisualDensity.compact,
                labelStyle: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
                side: const BorderSide(color: AppColors.primary),
                onDeleted: () {
                  onFilterChanged(
                    filter.copyWith(sort: ComicSortFilter.latest),
                  );
                },
              ),
            ),

          // Active Status Chip (if not default)
          if (filter.status != ComicStatusFilter.all)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Chip(
                label: Text(filter.status.label),
                backgroundColor: AppColors.primarySoft,
                deleteIconColor: AppColors.primary,
                visualDensity: VisualDensity.compact,
                labelStyle: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
                side: const BorderSide(color: AppColors.primary),
                onDeleted: () {
                  onFilterChanged(
                    filter.copyWith(status: ComicStatusFilter.all),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
