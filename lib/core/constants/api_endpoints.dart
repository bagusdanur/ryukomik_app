import 'manga_source.dart';

class ApiEndpoints {
  // Sementara memakai tunnel Instabox karena api.ryukomik.com sedang down.
  // Saat api.ryukomik.com pulih, kembalikan _base ke 'https://api.ryukomik.com'
  // dan kosongkan _tempBearerToken.
  static const String _base =
      'https://3012-agq7gtbvzxdbbmev26nbscgtla.instabox.tech';
  static const String _tempBearerToken =
      'ibp_zzPczyg6TPCtM77rVBp4m3P4LeYixSNKCpSSVxu4Nqk';

  static Map<String, String> get defaultHeaders => {
    'Accept': 'application/json',
    if (_tempBearerToken.isNotEmpty)
      'Authorization': 'Bearer $_tempBearerToken',
  };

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
