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

  static String get baseUrl => _base;

  static String get backendHost => Uri.parse(_base).host.toLowerCase();

  static bool isBackendUrl(String url) {
    final uri = Uri.tryParse(url.trim());
    if (uri == null) return false;
    return uri.host.toLowerCase() == backendHost;
  }

  /// Normalizes backend image URLs across all sources:
  /// - Rewrites localhost/127.0.0.1 backend proxy URLs (e.g. komikid) to [_base]
  /// - Fixes migrated Komiku thumbnail hosts to thumbnail.komiku.to
  static String normalizeImageUrl(String rawUrl) {
    var value = rawUrl.trim();
    if (value.isEmpty) return '';

    final localMatch = RegExp(
      r'^https?://(?:127\.0\.0\.1|localhost)(?::\d+)?(/.*)$',
      caseSensitive: false,
    ).firstMatch(value);
    if (localMatch != null) {
      value = '$_base${localMatch.group(1)}';
    }

    value = value.replaceAll(
      RegExp(r'://thumbnail\.komiku\.(?:org|id|co\.id|to)/'),
      '://thumbnail.komiku.to/',
    );

    return value;
  }

  /// Returns required auth/referer headers for loading cover & chapter images.
  static Map<String, String> imageHeadersFor(String rawUrl) {
    final normalized = normalizeImageUrl(rawUrl);
    final uri = Uri.tryParse(normalized);
    if (uri == null) return const {};

    final host = uri.host.toLowerCase();
    if (host == backendHost) {
      return {
        if (_tempBearerToken.isNotEmpty)
          'Authorization': 'Bearer $_tempBearerToken',
      };
    }

    if (host == 'sektedoujin.cc' ||
        host.endsWith('.sektedoujin.com') ||
        host == 'sektedoujin.com' ||
        host == 'cdnasu.xyz' ||
        host == 'cdn.komikindo.info' ||
        host == 'cdnkomikindo.xyz' ||
        host == 'wibulep.xyz' ||
        host == 'cdnime.xyz' ||
        host == 'cdnfgo.xyz' ||
        host == 'uqni.net' ||
        host.endsWith('.uqni.net')) {
      return const {'Referer': 'https://sektedoujin.cc/'};
    }

    if (host == 'pic.desu.xxx' ||
        host == 'doujin.desu.xxx' ||
        host == 'cdn.doujindesu.dev' ||
        host == 'desu.pics' ||
        host.endsWith('.desu.pics') ||
        host == 'desu.photos' ||
        host.endsWith('.desu.photos') ||
        host == 'doujindesu.tv' ||
        host.endsWith('.doujindesu.tv') ||
        host == 'doujindesu.com' ||
        host.endsWith('.doujindesu.com')) {
      return const {'Referer': 'https://doujin.desu.xxx/'};
    }

    return const {};
  }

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
