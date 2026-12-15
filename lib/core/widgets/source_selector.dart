import 'package:flutter/material.dart';

import '../constants/app_sizes.dart';
import '../constants/manga_source.dart';
import '../theme/app_colors.dart';

class SourceSelector extends StatelessWidget {
  final MangaSource value;
  final ValueChanged<MangaSource> onChanged;

  const SourceSelector({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 42,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: AppSizes.paddingL),
        scrollDirection: Axis.horizontal,
        itemCount: MangaSource.values.length,
        separatorBuilder: (context, index) {
          return const SizedBox(width: AppSizes.paddingS);
        },
        itemBuilder: (context, index) {
          final source = MangaSource.values[index];
          final selected = source == value;

          return ChoiceChip(
            selected: selected,
            label: Text(source.label),
            onSelected: (_) => onChanged(source),
            showCheckmark: false,
            visualDensity: VisualDensity.compact,
            selectedColor: AppColors.primarySoft,
            backgroundColor: AppColors.surface,
            side: BorderSide(
              color: selected ? AppColors.primary : AppColors.border,
            ),
            labelStyle: TextStyle(
              color: selected ? AppColors.primary : AppColors.textSecondary,
              fontWeight: FontWeight.w800,
              fontSize: 12,
            ),
          );
        },
      ),
    );
  }
}
