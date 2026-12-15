import 'manga_source.dart';

class ApiEndpoints {
  // Sementara memakai tunnel Instabox karena api.ryukomik.com sedang down.
  // Saat api.ryukomik.com pulih, kembalikan _base ke 'https://api.ryukomik.com'
  // dan kosongkan _tempToken.
  static const String _base =
      'https://3012-agq7gtbvzxdbbmev26nbscgtla.instabox.tech';
  static const String _tempToken =
      'ibp_zzPczyg6TPCtM77rVBp4m3P4LeYixSNKCpSSVxu4Nqk';

  static String _url(String path, [Map<String, String>? query]) {
    final params = <String, String>{
      if (query != null) ...query,
      if (_tempToken.isNotEmpty) '_token': _tempToken,
    };
    return Uri.parse(
      '$_base$path',
    ).replace(queryParameters: params.isEmpty ? null : params).toString();
  }

  static String home(MangaSource source) => _url('/${source.path}/home');

  static String search(MangaSource source, String query) {
    return _url('/${source.path}/search', {'q': query});
  }

  static String detail(MangaSource source, String slug) {
    return _url('/${source.path}/detail/$slug');
  }

  static String chapter(MangaSource source, String slug) {
    return _url('/${source.path}/chapter/$slug');
  }

  static String pustaka(MangaSource source, int page) {
    return _url('/${source.path}/pustaka', {'page': '$page'});
  }

  static String komikuFilters() => _url('/komiku/filters');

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
    return _url('/komiku/pustaka-filter', params);
  }
}
