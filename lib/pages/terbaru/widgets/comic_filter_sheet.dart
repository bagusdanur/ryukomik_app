import 'package:flutter/material.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/theme/app_colors.dart';

enum ComicTypeFilter {
  all('Semua', null, ''),
  manga('Manga', 'JP', 'manga'),
  manhwa('Manhwa', 'KR', 'manhwa'),
  manhua('Manhua', 'CN', 'manhua');

  final String label;
  final String? code;
  final String apiValue;
  const ComicTypeFilter(this.label, this.code, this.apiValue);
}

enum ComicSortFilter {
  latest('Terbaru', 'modified'),
  popular('Populer', 'meta_value_num'),
  titleAz('Judul A-Z', 'title'),
  titleZa('Judul Z-A', 'title');

  final String label;
  final String apiValue;
  const ComicSortFilter(this.label, this.apiValue);
}

enum ComicStatusFilter {
  all('Semua', ''),
  ongoing('Ongoing', 'ongoing'),
  completed('Tamat', 'end');

  final String label;
  final String apiValue;
  const ComicStatusFilter(this.label, this.apiValue);
}

class ComicFilterData {
  final ComicTypeFilter type;
  final ComicSortFilter sort;
  final ComicStatusFilter status;
  final String? genre;

  const ComicFilterData({
    this.type = ComicTypeFilter.all,
    this.sort = ComicSortFilter.latest,
    this.status = ComicStatusFilter.all,
    this.genre,
  });

  bool get isActive =>
      type != ComicTypeFilter.all ||
      sort != ComicSortFilter.latest ||
      status != ComicStatusFilter.all ||
      genre != null;

  int get activeCount {
    int count = 0;
    if (type != ComicTypeFilter.all) count++;
    if (sort != ComicSortFilter.latest) count++;
    if (status != ComicStatusFilter.all) count++;
    if (genre != null) count++;
    return count;
  }

  ComicFilterData copyWith({
    ComicTypeFilter? type,
    ComicSortFilter? sort,
    ComicStatusFilter? status,
    String? Function()? genre,
  }) {
    return ComicFilterData(
      type: type ?? this.type,
      sort: sort ?? this.sort,
      status: status ?? this.status,
      genre: genre != null ? genre() : this.genre,
    );
  }
}

class ComicFilterSheet extends StatefulWidget {
  final ComicFilterData initialFilter;
  final List<String> availableGenres;
  final ValueChanged<ComicFilterData> onApply;

  const ComicFilterSheet({
    super.key,
    required this.initialFilter,
    required this.availableGenres,
    required this.onApply,
  });

  @override
  State<ComicFilterSheet> createState() => _ComicFilterSheetState();
}

class _ComicFilterSheetState extends State<ComicFilterSheet> {
  late ComicTypeFilter selectedType;
  late ComicSortFilter selectedSort;
  late ComicStatusFilter selectedStatus;
  String? selectedGenre;

  static const List<String> popularGenres = [
    'Action',
    'Adventure',
    'Comedy',
    'Drama',
    'Fantasy',
    'Isekai',
    'Romance',
    'Sci-Fi',
    'Slice of Life',
    'Shounen',
    'Supernatural',
    'Mystery',
    'School Life',
  ];

  @override
  void initState() {
    super.initState();
    selectedType = widget.initialFilter.type;
    selectedSort = widget.initialFilter.sort;
    selectedStatus = widget.initialFilter.status;
    selectedGenre = widget.initialFilter.genre;
  }

  @override
  Widget build(BuildContext context) {
    final genresToDisplay = <String>{
      ...popularGenres,
      ...widget.availableGenres,
    }.toList();

    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.paddingOf(context).bottom + AppSizes.paddingL,
        top: AppSizes.paddingM,
        left: AppSizes.paddingL,
        right: AppSizes.paddingL,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Drag handle
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: AppSizes.paddingM),

            // Header
            Row(
              children: [
                const Icon(
                  Icons.tune_rounded,
                  color: AppColors.primary,
                  size: 22,
                ),
                const SizedBox(width: 8),
                const Text(
                  'Filter Komik',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                if (selectedType != ComicTypeFilter.all ||
                    selectedSort != ComicSortFilter.latest ||
                    selectedStatus != ComicStatusFilter.all ||
                    selectedGenre != null)
                  TextButton(
                    onPressed: () {
                      setState(() {
                        selectedType = ComicTypeFilter.all;
                        selectedSort = ComicSortFilter.latest;
                        selectedStatus = ComicStatusFilter.all;
                        selectedGenre = null;
                      });
                    },
                    child: const Text(
                      'Reset',
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 13,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSizes.paddingM),

            // Section 1: Tipe Komik
            const Text(
              'Tipe Komik',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSizes.paddingS),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ComicTypeFilter.values.map((type) {
                final isSelected = selectedType == type;
                return ChoiceChip(
                  label: Text(
                    type == ComicTypeFilter.manga
                        ? '🇯🇵 ${type.label}'
                        : type == ComicTypeFilter.manhwa
                        ? '🇰🇷 ${type.label}'
                        : type == ComicTypeFilter.manhua
                        ? '🇨🇳 ${type.label}'
                        : type.label,
                  ),
                  selected: isSelected,
                  selectedColor: AppColors.primary,
                  backgroundColor: AppColors.surfaceAlt,
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.black : AppColors.textPrimary,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    fontSize: 13,
                  ),
                  side: BorderSide(
                    color: isSelected ? AppColors.primary : AppColors.border,
                  ),
                  onSelected: (_) {
                    setState(() {
                      selectedType = type;
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: AppSizes.paddingL),

            // Section 2: Urutan (Sort)
            const Text(
              'Urutan',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSizes.paddingS),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ComicSortFilter.values.map((sort) {
                final isSelected = selectedSort == sort;
                return ChoiceChip(
                  label: Text(sort.label),
                  selected: isSelected,
                  selectedColor: AppColors.primary,
                  backgroundColor: AppColors.surfaceAlt,
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.black : AppColors.textPrimary,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    fontSize: 13,
                  ),
                  side: BorderSide(
                    color: isSelected ? AppColors.primary : AppColors.border,
                  ),
                  onSelected: (_) {
                    setState(() {
                      selectedSort = sort;
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: AppSizes.paddingL),

            // Section 3: Status Komik
            const Text(
              'Status Komik',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSizes.paddingS),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ComicStatusFilter.values.map((status) {
                final isSelected = selectedStatus == status;
                return ChoiceChip(
                  label: Text(status.label),
                  selected: isSelected,
                  selectedColor: AppColors.primary,
                  backgroundColor: AppColors.surfaceAlt,
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.black : AppColors.textPrimary,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    fontSize: 13,
                  ),
                  side: BorderSide(
                    color: isSelected ? AppColors.primary : AppColors.border,
                  ),
                  onSelected: (_) {
                    setState(() {
                      selectedStatus = status;
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: AppSizes.paddingL),

            // Section 4: Genre
            const Text(
              'Genre',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSizes.paddingS),
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: genresToDisplay.length + 1,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  if (index == 0) {
                    final isSelected = selectedGenre == null;
                    return ChoiceChip(
                      label: const Text('Semua Genre'),
                      selected: isSelected,
                      selectedColor: AppColors.primary,
                      backgroundColor: AppColors.surfaceAlt,
                      labelStyle: TextStyle(
                        color: isSelected ? Colors.black : AppColors.textPrimary,
                        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                        fontSize: 12,
                      ),
                      side: BorderSide(
                        color: isSelected ? AppColors.primary : AppColors.border,
                      ),
                      onSelected: (_) {
                        setState(() {
                          selectedGenre = null;
                        });
                      },
                    );
                  }

                  final genre = genresToDisplay[index - 1];
                  final isSelected =
                      selectedGenre?.toLowerCase() == genre.toLowerCase();

                  return ChoiceChip(
                    label: Text(genre),
                    selected: isSelected,
                    selectedColor: AppColors.primary,
                    backgroundColor: AppColors.surfaceAlt,
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.black : AppColors.textPrimary,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                      fontSize: 12,
                    ),
                    side: BorderSide(
                      color: isSelected ? AppColors.primary : AppColors.border,
                    ),
                    onSelected: (selected) {
                      setState(() {
                        selectedGenre = selected ? genre : null;
                      });
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: AppSizes.paddingXL),

            // Submit button
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                ),
                onPressed: () {
                  final result = ComicFilterData(
                    type: selectedType,
                    sort: selectedSort,
                    status: selectedStatus,
                    genre: selectedGenre,
                  );
                  widget.onApply(result);
                  Navigator.pop(context);
                },
                child: const Text(
                  'Terapkan Filter',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
