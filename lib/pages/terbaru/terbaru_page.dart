import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../core/constants/api_endpoints.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/constants/manga_source.dart';
import '../../core/services/api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_empty_state.dart';
import '../../core/widgets/app_loading.dart';
import '../../core/widgets/app_navbar.dart';
import '../../models/search_model.dart';
import '../../models/manga_model.dart';

import 'widgets/comic_filter_sheet.dart';
import 'widgets/filter_chip_bar.dart';
import 'widgets/terbaru_grid.dart';
import 'widgets/terbaru_loading_grid.dart';
import 'widgets/search_grid.dart';

class TerbaruPage extends StatefulWidget {
  final ValueChanged<int>? onSelectTab;
  final MangaSource source;
  final VoidCallback? onOpenSourcePicker;

  const TerbaruPage({
    super.key,
    this.onSelectTab,
    this.source = MangaSource.defaultSource,
    this.onOpenSourcePicker,
  });

  @override
  State<TerbaruPage> createState() => _TerbaruPageState();
}

class _TerbaruPageState extends State<TerbaruPage> {
  List<MangaModel> mangaList = [];
  List<SearchModel> searchResults = [];

  bool searching = false;

  Timer? debounce;

  final TextEditingController searchController = TextEditingController();
  final FocusNode searchFocusNode = FocusNode();

  bool loading = true;
  bool loadingMore = false;
  bool searchLoading = false;
  String? errorMessage;
  String? searchErrorMessage;

  int page = 1;
  bool hasMore = true;
  int activeSearchRequestId = 0;
  ComicFilterData filter = const ComicFilterData();
  List<String> komikuBackendGenres = [];

  final ScrollController scrollController = ScrollController();

  @override
  void initState() {
    super.initState();

    fetchData();
    _loadKomikuBackendFilters();

    scrollController.addListener(_onScroll);
  }

  Future<void> _loadKomikuBackendFilters() async {
    final filters = await ApiService.fetchKomikuFilters();
    final genreList = filters['genre'] ?? [];
    if (genreList.isNotEmpty && mounted) {
      setState(() {
        komikuBackendGenres = genreList
            .map((e) => e['label'] ?? '')
            .where((l) => l.isNotEmpty && !l.startsWith('Genre'))
            .toList();
      });
    }
  }

  @override
  void didUpdateWidget(covariant TerbaruPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.source == oldWidget.source) return;

    activeSearchRequestId++;
    debounce?.cancel();
    if (searchController.text.trim().isEmpty) {
      fetchData();
    } else {
      searchManga(searchController.text);
    }
  }

  void _onScroll() {
    if (!scrollController.hasClients || loading || loadingMore || searching) {
      return;
    }

    final position = scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 320) {
      loadMore();
    }
  }

  Future<void> fetchData() async {
    final source = widget.source;

    setState(() {
      page = 1;
      loading = true;
      hasMore = true;
      errorMessage = null;
    });

    try {
      final List<MangaModel> data;
      if (source == MangaSource.komiku && filter.isActive) {
        data = await ApiService.fetchKomikuFiltered(
          page: page,
          orderby: filter.sort.apiValue,
          tipe: filter.type.apiValue,
          genre: filter.genre?.toLowerCase(),
          status: filter.status.apiValue,
        );
      } else {
        data = await ApiService.fetchTerbaru(page, source: source);
      }

      if (!mounted || widget.source != source) return;
      setState(() {
        mangaList = data;
        hasMore = data.isNotEmpty;
        loading = false;
        errorMessage = null;
      });
      _precacheMangaImages(data.take(9));
    } catch (_) {
      if (!mounted || widget.source != source) return;
      setState(() {
        errorMessage = 'Gagal memuat daftar komik.';
        loading = false;
      });
    }
  }

  Future<void> loadMore() async {
    if (loadingMore || loading || searching || !hasMore) return;

    final source = widget.source;

    setState(() {
      loadingMore = true;
    });

    page++;

    try {
      final List<MangaModel> data;
      if (source == MangaSource.komiku && filter.isActive) {
        data = await ApiService.fetchKomikuFiltered(
          page: page,
          orderby: filter.sort.apiValue,
          tipe: filter.type.apiValue,
          genre: filter.genre?.toLowerCase(),
          status: filter.status.apiValue,
        );
      } else {
        data = await ApiService.fetchTerbaru(page, source: source);
      }

      if (!mounted || widget.source != source) return;
      if (data.isEmpty) {
        setState(() {
          hasMore = false;
        });
        return;
      }

      setState(() {
        mangaList.addAll(data);
      });
      _precacheMangaImages(data.take(6));
    } catch (_) {
      if (widget.source == source) {
        page--;
      }
    } finally {
      if (mounted) {
        setState(() {
          loadingMore = false;
        });
      }
    }
  }

  Future<void> searchManga(String query) async {
    final keyword = query.trim();
    final requestId = ++activeSearchRequestId;

    if (keyword.isEmpty) {
      setState(() {
        searching = false;
        searchResults = [];
        searchErrorMessage = null;
        searchLoading = false;
        loading = false;
      });

      return;
    }

    setState(() {
      searching = true;
      searchLoading = true;
      searchErrorMessage = null;
    });

    try {
      final data = await ApiService.searchManga(keyword, source: widget.source);

      if (!mounted || requestId != activeSearchRequestId) return;
      setState(() {
        searchResults = data;
        searchLoading = false;
        searchErrorMessage = null;
      });
      _precacheSearchImages(data.take(9));
    } catch (_) {
      if (!mounted || requestId != activeSearchRequestId) return;
      setState(() {
        searchErrorMessage = 'Pencarian gagal dimuat.';
        searchLoading = false;
      });
    }
  }

  @override
  void dispose() {
    debounce?.cancel();
    searchController.dispose();
    searchFocusNode.dispose();
    scrollController.removeListener(_onScroll);
    scrollController.dispose();
    super.dispose();
  }

  List<String> get _availableGenres {
    final set = <String>{...komikuBackendGenres};
    for (final item in mangaList) {
      if (item.genre.isNotEmpty) {
        final parts = item.genre.split(RegExp(r'[,/•]'));
        for (final part in parts) {
          final clean = part.trim();
          if (clean.isNotEmpty && clean.length > 1) {
            set.add(clean);
          }
        }
      }
    }
    return set.toList();
  }

  void _onFilterChanged(ComicFilterData newFilter) {
    setState(() {
      filter = newFilter;
    });
    if (widget.source == MangaSource.komiku) {
      fetchData();
    }
  }

  List<MangaModel> get _filteredMangaList {
    if (widget.source == MangaSource.komiku && filter.isActive) {
      return mangaList;
    }

    var list = mangaList;

    if (filter.type != ComicTypeFilter.all) {
      list = list.where((item) {
        final val = '${item.origin} ${item.genre}'.toLowerCase();
        return switch (filter.type) {
          ComicTypeFilter.manga =>
            val.contains('manga') ||
            val.contains('japan') ||
            val.contains('jepang'),
          ComicTypeFilter.manhwa =>
            val.contains('manhwa') || val.contains('korea'),
          ComicTypeFilter.manhua =>
            val.contains('manhua') ||
            val.contains('china') ||
            val.contains('cina'),
          ComicTypeFilter.all => true,
        };
      }).toList();
    }

    if (filter.genre != null && filter.genre!.isNotEmpty) {
      final g = filter.genre!.toLowerCase();
      list = list.where((item) => item.genre.toLowerCase().contains(g)).toList();
    }

    if (filter.sort == ComicSortFilter.titleAz) {
      list = List.of(list)
        ..sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    } else if (filter.sort == ComicSortFilter.titleZa) {
      list = List.of(list)
        ..sort((a, b) => b.title.toLowerCase().compareTo(a.title.toLowerCase()));
    }

    return list;
  }

  List<SearchModel> get _filteredSearchResults {
    var list = searchResults;

    if (filter.type != ComicTypeFilter.all) {
      list = list.where((item) {
        final val = '${item.title} ${item.update} ${item.detailLink}'.toLowerCase();
        return switch (filter.type) {
          ComicTypeFilter.manga =>
            val.contains('manga') ||
            val.contains('japan') ||
            val.contains('jepang'),
          ComicTypeFilter.manhwa =>
            val.contains('manhwa') || val.contains('korea'),
          ComicTypeFilter.manhua =>
            val.contains('manhua') ||
            val.contains('china') ||
            val.contains('cina'),
          ComicTypeFilter.all => true,
        };
      }).toList();
    }

    if (filter.sort == ComicSortFilter.titleAz) {
      list = List.of(list)
        ..sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    } else if (filter.sort == ComicSortFilter.titleZa) {
      list = List.of(list)
        ..sort((a, b) => b.title.toLowerCase().compareTo(a.title.toLowerCase()));
    }

    return list;
  }

  void _openFilterSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => ComicFilterSheet(
        initialFilter: filter,
        availableGenres: _availableGenres,
        onApply: _onFilterChanged,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,

      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          backgroundColor: AppColors.surface,
          onRefresh: fetchData,
          child: CustomScrollView(
            controller: scrollController,
            cacheExtent: 1100,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: AppNavbar(
                  activeSource: widget.source,
                  onOpenSourcePicker: widget.onOpenSourcePicker,
                  searchController: searchController,
                  searchFocusNode: searchFocusNode,
                  onSearchChanged: _onSearchChanged,
                  onClearSearch: _clearSearch,
                  onSearch: () => searchFocusNode.requestFocus(),
                  onFilter: _openFilterSheet,
                  hasActiveFilter: filter.isActive,
                  onAccount: _openProfile,
                ),
              ),

              SliverToBoxAdapter(
                child: FilterChipBar(
                  filter: filter,
                  onFilterChanged: _onFilterChanged,
                  onOpenFilterSheet: _openFilterSheet,
                ),
              ),

              const SliverToBoxAdapter(
                child: SizedBox(height: AppSizes.paddingS),
              ),

              _buildContent(),

              if (searchLoading || loadingMore)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: AppSizes.paddingL),
                    child: AppLoading(size: 22),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (loading && !searching) {
      return const TerbaruLoadingGrid();
    }

    if (searching) {
      if (searchErrorMessage != null) {
        return SliverFillRemaining(
          hasScrollBody: false,
          child: AppEmptyState(
            title: searchErrorMessage!,
            icon: Icons.search_off_rounded,
            onRetry: () => searchManga(searchController.text),
          ),
        );
      }

      final displayResults = _filteredSearchResults;

      if (displayResults.isEmpty) {
        if (searchLoading) {
          return const TerbaruLoadingGrid();
        }

        if (filter.isActive) {
          return SliverFillRemaining(
            hasScrollBody: false,
            child: AppEmptyState(
              title: 'Tidak ada hasil yang cocok dengan filter.',
              message: 'Coba ubah atau reset pilihan filter.',
              icon: Icons.filter_alt_off_rounded,
              retryLabel: 'Reset Filter',
              onRetry: () => _onFilterChanged(const ComicFilterData()),
            ),
          );
        }

        return const SliverFillRemaining(
          hasScrollBody: false,
          child: AppEmptyState(
            title: 'Komik tidak ditemukan.',
            message: 'Coba kata kunci lain.',
            icon: Icons.search_off_rounded,
          ),
        );
      }

      return SearchGrid(results: displayResults);
    }

    if (errorMessage != null) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: AppEmptyState(
          title: errorMessage!,
          icon: Icons.cloud_off_outlined,
          onRetry: fetchData,
        ),
      );
    }

    final displayList = _filteredMangaList;

    if (displayList.isEmpty) {
      if (filter.isActive) {
        return SliverFillRemaining(
          hasScrollBody: false,
          child: AppEmptyState(
            title: 'Tidak ada komik yang cocok dengan filter.',
            message: 'Coba ubah atau reset pilihan filter.',
            icon: Icons.filter_alt_off_rounded,
            retryLabel: 'Reset Filter',
            onRetry: () => _onFilterChanged(const ComicFilterData()),
          ),
        );
      }

      return const SliverFillRemaining(
        hasScrollBody: false,
        child: AppEmptyState(
          title: 'Belum ada update komik.',
          icon: Icons.local_library_outlined,
        ),
      );
    }

    return TerbaruGrid(mangaList: displayList);
  }

  void _openProfile() {
    widget.onSelectTab?.call(4);
  }

  void _onSearchChanged(String value) {
    if (debounce?.isActive ?? false) {
      debounce!.cancel();
    }

    debounce = Timer(const Duration(milliseconds: 350), () {
      searchManga(value);
    });
  }

  void _clearSearch() {
    searchController.clear();
    searchManga('');
  }

  void _precacheMangaImages(Iterable<MangaModel> items) {
    _precacheImageUrls(items.map((item) => item.image));
  }

  void _precacheSearchImages(Iterable<SearchModel> items) {
    _precacheImageUrls(items.map((item) => item.image));
  }

  void _precacheImageUrls(Iterable<String> imageUrls) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final urls = imageUrls
          .where((url) => url.trim().isNotEmpty)
          .toSet()
          .toList(growable: false);

      Future<void>.delayed(const Duration(milliseconds: 120), () {
        if (!mounted) return;
        for (final rawUrl in urls) {
          final url = ApiEndpoints.normalizeImageUrl(rawUrl);
          if (url.isEmpty) continue;
          final headers = ApiEndpoints.imageHeadersFor(url);
          unawaited(
            precacheImage(
              CachedNetworkImageProvider(
                url,
                maxWidth: 360,
                headers: headers.isEmpty ? null : headers,
              ),
              context,
            ).catchError((_) {}),
          );
        }
      });
    });
  }
}
