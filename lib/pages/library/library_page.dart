import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../core/constants/app_sizes.dart';
import '../../core/constants/storage_boxes.dart';
import '../../core/storage/bookmark_storage.dart';
import '../../core/storage/history_storage.dart';
import '../../core/storage/reading_progress_storage.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_cached_image.dart';
import '../../core/widgets/app_empty_state.dart';
import '../../models/bookmark_model.dart';
import '../../models/reading_history_model.dart';
import '../chapter/chapter_page.dart';
import '../detail/detail_page.dart';

class LibraryPage extends StatefulWidget {
  const LibraryPage({super.key});

  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage>
    with SingleTickerProviderStateMixin {
  late final TabController tabController;
  final TextEditingController searchController = TextEditingController();
  final Set<String> selectedHistoryKeys = {};
  final Set<String> selectedBookmarkKeys = {};
  bool selecting = false;
  String searchQuery = '';

  @override
  void initState() {
    super.initState();
    tabController = TabController(length: 2, vsync: this);
    tabController.addListener(() {
      if (!tabController.indexIsChanging) {
        setState(() {
          selecting = false;
          selectedHistoryKeys.clear();
          selectedBookmarkKeys.clear();
        });
      }
    });
  }

  @override
  void dispose() {
    tabController.dispose();
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ValueListenableBuilder(
          valueListenable: Hive.box(StorageBoxes.readingHistory).listenable(),
          builder: (context, historyBox, _) {
            return ValueListenableBuilder(
              valueListenable: Hive.box(StorageBoxes.bookmarks).listenable(),
              builder: (context, bookmarkBox, _) {
                final rawHistory = HistoryStorage.getAll();
                final rawBookmarks = BookmarkStorage.getAll();
                final history = _filterHistory(rawHistory);
                final bookmarks = _filterBookmarks(rawBookmarks);
                final isHistoryTab = tabController.index == 0;
                final hasItems = isHistoryTab
                    ? history.isNotEmpty
                    : bookmarks.isNotEmpty;
                final selectedCount = isHistoryTab
                    ? selectedHistoryKeys.length
                    : selectedBookmarkKeys.length;

                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSizes.pagePadding,
                        AppSizes.paddingM,
                        AppSizes.pagePadding,
                        AppSizes.paddingM,
                      ),
                      child: _LibraryHeader(
                        hasItems: hasItems,
                        selecting: selecting,
                        selectedCount: selectedCount,
                        onStartSelect: () {
                          setState(() {
                            selecting = true;
                          });
                        },
                        onCancelSelect: _cancelSelection,
                        onDeleteSelected: () {
                          if (isHistoryTab) {
                            _deleteSelectedHistory(rawHistory);
                          } else {
                            _deleteSelectedBookmarks();
                          }
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSizes.pagePadding,
                        0,
                        AppSizes.pagePadding,
                        AppSizes.paddingM,
                      ),
                      child: _LibrarySearchField(
                        controller: searchController,
                        onChanged: (value) {
                          setState(() {
                            searchQuery = value;
                            selecting = false;
                            selectedHistoryKeys.clear();
                            selectedBookmarkKeys.clear();
                          });
                        },
                        onClear: () {
                          searchController.clear();
                          setState(() {
                            searchQuery = '';
                            selecting = false;
                            selectedHistoryKeys.clear();
                            selectedBookmarkKeys.clear();
                          });
                        },
                      ),
                    ),
                    Container(
                      margin: const EdgeInsets.symmetric(
                        horizontal: AppSizes.pagePadding,
                      ),
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(AppSizes.radiusM + 2),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: TabBar(
                        controller: tabController,
                        onTap: (_) => _cancelSelection(),
                        indicatorSize: TabBarIndicatorSize.tab,
                        dividerColor: Colors.transparent,
                        indicator: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(AppSizes.radiusM - 2),
                        ),
                        labelColor: AppColors.textPrimary,
                        unselectedLabelColor: AppColors.textMuted,
                        labelStyle: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                        ),
                        unselectedLabelStyle: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                        tabs: const [
                          Tab(height: 38, text: 'Riwayat'),
                          Tab(height: 38, text: 'Bookmark'),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSizes.paddingM),
                    Expanded(
                      child: TabBarView(
                        controller: tabController,
                        children: [
                          _HistoryList(
                            history: history,
                            searching: searchQuery.trim().isNotEmpty,
                            selecting: selecting,
                            selectedKeys: selectedHistoryKeys,
                            onToggle: _toggleHistory,
                          ),
                          _BookmarkList(
                            bookmarks: bookmarks,
                            searching: searchQuery.trim().isNotEmpty,
                            selecting: selecting,
                            selectedKeys: selectedBookmarkKeys,
                            onToggle: _toggleBookmark,
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }

  void _cancelSelection() {
    setState(() {
      selecting = false;
      selectedHistoryKeys.clear();
      selectedBookmarkKeys.clear();
    });
  }

  void _toggleHistory(String key) {
    setState(() {
      if (selectedHistoryKeys.contains(key)) {
        selectedHistoryKeys.remove(key);
      } else {
        selectedHistoryKeys.add(key);
      }
    });
  }

  void _toggleBookmark(String key) {
    setState(() {
      if (selectedBookmarkKeys.contains(key)) {
        selectedBookmarkKeys.remove(key);
      } else {
        selectedBookmarkKeys.add(key);
      }
    });
  }

  Future<void> _deleteSelectedHistory(List<ReadingHistoryModel> history) async {
    if (selectedHistoryKeys.isEmpty) return;

    for (final item in history) {
      if (selectedHistoryKeys.contains(_historyKey(item))) {
        await HistoryStorage.remove(item.chapterSlug, source: item.source);
      }
    }

    _cancelSelection();
  }

  Future<void> _deleteSelectedBookmarks() async {
    if (selectedBookmarkKeys.isEmpty) return;

    for (final item in BookmarkStorage.getAll()) {
      if (selectedBookmarkKeys.contains(_bookmarkKey(item))) {
        await BookmarkStorage.remove(item.slug, source: item.source);
      }
    }

    _cancelSelection();
  }

  List<ReadingHistoryModel> _filterHistory(List<ReadingHistoryModel> items) {
    final query = _normalize(searchQuery);
    if (query.isEmpty) return items;

    return items.where((item) {
      return _normalize(item.mangaTitle).contains(query) ||
          _normalize(item.chapterTitle).contains(query);
    }).toList();
  }

  List<BookmarkModel> _filterBookmarks(List<BookmarkModel> items) {
    final query = _normalize(searchQuery);
    if (query.isEmpty) return items;

    return items.where((item) {
      return _normalize(item.title).contains(query);
    }).toList();
  }
}

class _HistoryList extends StatelessWidget {
  final List<ReadingHistoryModel> history;
  final bool searching;
  final bool selecting;
  final Set<String> selectedKeys;
  final ValueChanged<String> onToggle;

  const _HistoryList({
    required this.history,
    required this.searching,
    required this.selecting,
    required this.selectedKeys,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    if (history.isEmpty) {
      return AppEmptyState(
        title: searching
            ? 'History tidak ditemukan.'
            : 'Belum ada riwayat baca.',
        message: searching
            ? 'Coba kata kunci komik atau chapter lain.'
            : 'Komik yang kamu buka akan muncul di sini.',
        icon: searching ? Icons.search_off_rounded : Icons.history_rounded,
      );
    }

    final groups = _groupHistory(history);

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.pagePadding,
        0,
        AppSizes.pagePadding,
        AppSizes.paddingXL,
      ),
      itemCount: groups.length,
      itemBuilder: (context, index) {
        final group = groups[index];

        return _HistoryGroupCard(
          group: group,
          selecting: selecting,
          selected: selectedKeys.contains(group.key),
          onToggle: () => onToggle(group.key),
        );
      },
    );
  }

  List<_HistoryGroup> _groupHistory(List<ReadingHistoryModel> items) {
    final map = <String, List<ReadingHistoryModel>>{};

    for (final item in items) {
      map.putIfAbsent(_historyKey(item), () => []).add(item);
    }

    final groups = map.entries.map((entry) {
      entry.value.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return _HistoryGroup(key: entry.key, chapters: entry.value);
    }).toList();

    groups.sort((a, b) => b.latest.updatedAt.compareTo(a.latest.updatedAt));
    return groups;
  }
}

class _BookmarkList extends StatelessWidget {
  final List<BookmarkModel> bookmarks;
  final bool searching;
  final bool selecting;
  final Set<String> selectedKeys;
  final ValueChanged<String> onToggle;

  const _BookmarkList({
    required this.bookmarks,
    required this.searching,
    required this.selecting,
    required this.selectedKeys,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    if (bookmarks.isEmpty) {
      return AppEmptyState(
        title: searching ? 'Bookmark tidak ditemukan.' : 'Belum ada bookmark.',
        message: searching
            ? 'Coba kata kunci komik lain.'
            : 'Simpan komik favorit dari halaman detail.',
        icon: searching
            ? Icons.search_off_rounded
            : Icons.bookmark_border_rounded,
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.pagePadding,
        0,
        AppSizes.pagePadding,
        AppSizes.paddingXL,
      ),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: AppSizes.paddingM,
        mainAxisSpacing: AppSizes.paddingL,
        childAspectRatio: 0.46,
      ),
      itemCount: bookmarks.length,
      itemBuilder: (context, index) {
        final item = bookmarks[index];
        final key = _bookmarkKey(item);

        return _BookmarkCard(
          item: item,
          selecting: selecting,
          selected: selectedKeys.contains(key),
          onToggle: () => onToggle(key),
        );
      },
    );
  }
}

class _LibrarySearchField extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  const _LibrarySearchField({
    required this.controller,
    required this.onChanged,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      style: const TextStyle(
        color: AppColors.textPrimary,
        fontWeight: FontWeight.w600,
      ),
      cursorColor: AppColors.primary,
      decoration: InputDecoration(
        hintText: 'Cari history atau bookmark',
        prefixIcon: const Icon(Icons.search_rounded),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Bersihkan pencarian',
                onPressed: onClear,
                icon: const Icon(Icons.close_rounded),
              ),
      ),
    );
  }
}

class _LibraryHeader extends StatelessWidget {
  final bool hasItems;
  final bool selecting;
  final int selectedCount;
  final VoidCallback onStartSelect;
  final VoidCallback onCancelSelect;
  final VoidCallback onDeleteSelected;

  const _LibraryHeader({
    required this.hasItems,
    required this.selecting,
    required this.selectedCount,
    required this.onStartSelect,
    required this.onCancelSelect,
    required this.onDeleteSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 4,
                    height: 22,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(AppSizes.radiusPill),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    selecting ? '$selectedCount dipilih' : 'Pustaka',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                selecting
                    ? 'Pilih item yang mau dihapus'
                    : 'Riwayat baca dan komik tersimpan',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
        if (selecting) ...[
          IconButton(
            tooltip: 'Batal',
            onPressed: onCancelSelect,
            icon: const Icon(Icons.close_rounded),
          ),
          IconButton(
            tooltip: 'Hapus pilihan',
            onPressed: selectedCount == 0 ? null : onDeleteSelected,
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ] else if (hasItems)
          IconButton(
            tooltip: 'Pilih untuk hapus',
            onPressed: onStartSelect,
            icon: const Icon(Icons.checklist_rounded),
          ),
      ],
    );
  }
}

class _HistoryGroup {
  final String key;
  final List<ReadingHistoryModel> chapters;

  const _HistoryGroup({required this.key, required this.chapters});

  ReadingHistoryModel get latest => chapters.first;
}

class _HistoryGroupCard extends StatelessWidget {
  final _HistoryGroup group;
  final bool selecting;
  final bool selected;
  final VoidCallback onToggle;

  const _HistoryGroupCard({
    required this.group,
    required this.selecting,
    required this.selected,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final latest = group.latest;
    final progress = _readingProgress(latest);
    final progressValue = progress?.progress.clamp(0.0, 1.0) ?? 0.0;
    final progressLabel = progress?.finished == true
        ? 'Selesai'
        : '${(progressValue * 100).round()}%';

    return Container(
      margin: const EdgeInsets.only(bottom: AppSizes.paddingM),
      decoration: BoxDecoration(
        color: selected ? AppColors.primarySoft : AppColors.surface,
        borderRadius: BorderRadius.circular(AppSizes.radiusM),
        border: Border.all(
          color: selected ? AppColors.primary : AppColors.border,
        ),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          enabled: !selecting,
          tilePadding: const EdgeInsets.fromLTRB(
            AppSizes.paddingM,
            AppSizes.paddingM,
            AppSizes.paddingS,
            AppSizes.paddingM,
          ),
          childrenPadding: const EdgeInsets.fromLTRB(
            AppSizes.paddingM,
            0,
            AppSizes.paddingM,
            AppSizes.paddingM,
          ),
          trailing: selecting
              ? Checkbox(
                  value: selected,
                  onChanged: (_) => onToggle(),
                  activeColor: AppColors.primary,
                )
              : null,
          iconColor: AppColors.primary,
          collapsedIconColor: AppColors.textMuted,
          title: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: selecting ? onToggle : null,
            child: Row(
              children: [
                GestureDetector(
                  onTap: selecting || latest.mangaSlug.isEmpty
                      ? null
                      : () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => DetailPage(
                                slug: latest.mangaSlug,
                                source: latest.source,
                              ),
                            ),
                          );
                        },
                  child: AppCachedImage(
                    imageUrl: latest.thumbnail,
                    width: 58,
                    height: 82,
                    borderRadius: BorderRadius.circular(AppSizes.radiusS),
                    memCacheWidth: 180,
                  ),
                ),
                const SizedBox(width: AppSizes.paddingM),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        latest.mangaTitle.isEmpty ? 'Komik' : latest.mangaTitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          height: 1.22,
                        ),
                      ),
                      const SizedBox(height: AppSizes.paddingXS),
                      Text(
                        _chapterLabel(latest.chapterTitle),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppSizes.paddingS),
                      Row(
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(99),
                              child: LinearProgressIndicator(
                                value: progressValue,
                                minHeight: 4,
                                backgroundColor: AppColors.surfaceAlt,
                                valueColor: const AlwaysStoppedAnimation(
                                  AppColors.primary,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSizes.paddingS),
                          Text(
                            progressLabel,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSizes.paddingXS),
                      Text(
                        group.chapters.length > 1
                            ? '${group.chapters.length} chapter di history'
                            : _timeLabel(latest.updatedAt),
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          children: [
            for (final item in group.chapters)
              _HistoryChapterRow(
                item: item,
                onOpen: () => _openChapter(context, item),
              ),
          ],
        ),
      ),
    );
  }

  void _openChapter(BuildContext context, ReadingHistoryModel item) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChapterPage(
          slug: item.chapterSlug,
          source: item.source,
          mangaTitle: item.mangaTitle,
          mangaSlug: item.mangaSlug,
          mangaThumbnail: item.thumbnail,
          chapterTitle: item.chapterTitle,
        ),
      ),
    );
  }
}

class _HistoryChapterRow extends StatelessWidget {
  final ReadingHistoryModel item;
  final VoidCallback onOpen;

  const _HistoryChapterRow({required this.item, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final progress = _readingProgress(item);
    final progressValue = progress?.progress.clamp(0.0, 1.0) ?? 0.0;
    final progressLabel = progress?.finished == true
        ? 'Selesai'
        : '${(progressValue * 100).round()}%';

    return InkWell(
      onTap: onOpen,
      borderRadius: BorderRadius.circular(AppSizes.radiusM),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSizes.paddingS),
        child: Row(
          children: [
            Container(
              width: 4,
              height: 52,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            const SizedBox(width: AppSizes.paddingS),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _chapterLabel(item.chapterTitle),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Text(
                        progressLabel,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSizes.paddingS),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: progressValue,
                      minHeight: 4,
                      backgroundColor: AppColors.surfaceAlt,
                      valueColor: const AlwaysStoppedAnimation(
                        AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSizes.paddingXS),
                  Text(
                    _timeLabel(item.updatedAt),
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BookmarkCard extends StatelessWidget {
  final BookmarkModel item;
  final bool selecting;
  final bool selected;
  final VoidCallback onToggle;

  const _BookmarkCard({
    required this.item,
    required this.selecting,
    required this.selected,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: selecting
          ? onToggle
          : () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      DetailPage(slug: item.slug, source: item.source),
                ),
              );
            },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 0.68,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppSizes.comicCardRadius),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  AppCachedImage(
                    imageUrl: item.thumbnail,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    memCacheWidth: 320,
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: const [0.6, 1.0],
                        colors: [
                          Colors.transparent,
                          AppColors.readerBlack.withValues(alpha: 0.72),
                        ],
                      ),
                    ),
                  ),
                  if (selecting)
                    Positioned(
                      top: 6,
                      right: 6,
                      child: Container(
                        width: 24,
                        height: 24,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.primary
                              : AppColors.readerBlack.withValues(alpha: 0.72),
                          borderRadius: BorderRadius.circular(7),
                          border: Border.all(
                            color: selected
                                ? AppColors.primary
                                : AppColors.textPrimary.withValues(alpha: 0.5),
                          ),
                        ),
                        child: selected
                            ? const Icon(
                                Icons.check_rounded,
                                size: 16,
                                color: AppColors.textPrimary,
                              )
                            : null,
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            item.title.isEmpty ? 'Komik' : item.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              height: 1.25,
            ),
          ),
          const SizedBox(height: AppSizes.paddingXS),
          Text(
            '${item.chapterCount} Chapter',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

String _historyKey(ReadingHistoryModel item) {
  final key = item.mangaSlug.isNotEmpty ? item.mangaSlug : item.mangaTitle;
  return '${item.source.path}:$key';
}

dynamic _readingProgress(ReadingHistoryModel item) {
  return ReadingProgressStorage.get(item.chapterSlug, source: item.source);
}

String _bookmarkKey(BookmarkModel item) {
  return BookmarkStorage.keyFor(item.slug, source: item.source);
}

String _timeLabel(DateTime value) {
  final now = DateTime.now();
  final difference = now.difference(value);

  if (difference.inMinutes < 1) return 'Baru saja';
  if (difference.inHours < 1) return '${difference.inMinutes} menit lalu';
  if (difference.inDays < 1) return '${difference.inHours} jam lalu';
  if (difference.inDays < 7) return '${difference.inDays} hari lalu';

  final day = value.day.toString().padLeft(2, '0');
  final month = value.month.toString().padLeft(2, '0');
  return '$day/$month/${value.year}';
}

String _chapterLabel(String value) {
  final trimmed = value.trim();
  if (trimmed.isEmpty) return 'Chapter terakhir';

  final match = RegExp(
    r'(?:chapter|chap|ch\.?)\s*([0-9]+(?:\.[0-9]+)?)',
    caseSensitive: false,
  ).firstMatch(trimmed);

  if (match != null) {
    return 'Chapter ${match.group(1)}';
  }

  return trimmed.length > 16 ? trimmed.substring(0, 16).trim() : trimmed;
}

String _normalize(String value) {
  return value.trim().toLowerCase();
}
