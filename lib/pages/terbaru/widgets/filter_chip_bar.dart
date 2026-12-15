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
        padding: const EdgeInsets.symmetric(horizontal: AppSizes.pagePadding),
        children: [
          GestureDetector(
            onTap: onOpenFilterSheet,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                color: filter.isActive ? AppColors.primary : AppColors.surfaceAlt,
                borderRadius: BorderRadius.circular(AppSizes.radiusPill),
                border: Border.all(
                  color: filter.isActive ? AppColors.primary : AppColors.border,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.tune_rounded,
                    size: 15,
                    color: filter.isActive
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    filter.activeCount > 0
                        ? 'Filter (${filter.activeCount})'
                        : 'Filter',
                    style: TextStyle(
                      color: filter.isActive
                          ? AppColors.textPrimary
                          : AppColors.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),

          ...ComicTypeFilter.values.map((type) {
            final isSelected = filter.type == type;
            final label = switch (type) {
              ComicTypeFilter.all => 'Semua',
              ComicTypeFilter.manga => 'Manga',
              ComicTypeFilter.manhwa => 'Manhwa',
              ComicTypeFilter.manhua => 'Manhua',
            };

            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(label),
                selected: isSelected,
                showCheckmark: false,
                selectedColor: AppColors.primary,
                backgroundColor: AppColors.surfaceAlt,
                visualDensity: VisualDensity.compact,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSizes.radiusPill),
                ),
                labelStyle: TextStyle(
                  color: isSelected
                      ? AppColors.textPrimary
                      : AppColors.textSecondary,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  fontSize: 12,
                ),
                side: BorderSide(
                  color: isSelected ? AppColors.primary : AppColors.border,
                ),
                onSelected: (selected) {
                  onFilterChanged(filter.copyWith(type: type));
                },
              ),
            );
          }),

          if (filter.genre != null)
            _ActiveFilterPill(
              label: filter.genre!,
              onRemove: () => onFilterChanged(filter.copyWith(genre: () => null)),
            ),

          if (filter.sort != ComicSortFilter.latest)
            _ActiveFilterPill(
              label: filter.sort.label,
              onRemove: () => onFilterChanged(
                filter.copyWith(sort: ComicSortFilter.latest),
              ),
            ),

          if (filter.status != ComicStatusFilter.all)
            _ActiveFilterPill(
              label: filter.status.label,
              onRemove: () => onFilterChanged(
                filter.copyWith(status: ComicStatusFilter.all),
              ),
            ),
        ],
      ),
    );
  }
}

class _ActiveFilterPill extends StatelessWidget {
  final String label;
  final VoidCallback onRemove;

  const _ActiveFilterPill({required this.label, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Chip(
        label: Text(label),
        backgroundColor: AppColors.primarySoft,
        deleteIconColor: AppColors.primary,
        visualDensity: VisualDensity.compact,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusPill),
        ),
        labelStyle: const TextStyle(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
        side: BorderSide(color: AppColors.primary.withValues(alpha: 0.65)),
        onDeleted: onRemove,
      ),
    );
  }
}
