import 'manga_source.dart';

class ApiEndpoints {
  static const String _base = 'https://api.ryukomik.web.id';

  static String home(MangaSource source) => '$_base/${source.path}/home';

  static String search(MangaSource source, String query) {
    return '$_base/${source.path}/search?q=${Uri.encodeQueryComponent(query)}';
  }

  static String detail(MangaSource source, String slug) {
    return '$_base/${source.path}/detail/$slug';
  }

  static String chapter(MangaSource source, String slug) {
    return '$_base/${source.path}/chapter/$slug';
  }

  static String pustaka(MangaSource source, int page) {
    return '$_base/${source.path}/pustaka?page=$page';
  }

  static String komikuFilters() => '$_base/komiku/filters';

  static String komikuPustakaFilter({
    int page = 1,
    String? orderby,
    String? tipe,
    String? genre,
    String? status,
  }) {
    final params = <String, String>{'page': '$page'};
    if (orderby != null && orderby.isNotEmpty) params['orderby'] = orderby;
    if (tipe != null && tipe.isNotEmpty) params['tipe'] = tipe;
    if (genre != null && genre.isNotEmpty) params['genre'] = genre;
    if (status != null && status.isNotEmpty) params['status'] = status;
    final query = Uri(queryParameters: params).query;
    return '$_base/komiku/pustaka-filter?$query';
  }
}
