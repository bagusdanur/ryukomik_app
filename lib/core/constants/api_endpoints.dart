import 'manga_source.dart';

class ApiEndpoints {
  // Backend sementara selama api.ryukomik.com down.
  static const String _base = 'https://test.ryugamezone.net';
  static const String _tempBearerToken = '';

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

  static const String _browserUserAgent =
      'Mozilla/5.0 (Linux; Android 13; Mobile) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/126.0.0.0 Mobile Safari/537.36';

  /// Returns required auth/referer/user-agent headers for loading cover & chapter images.
  static Map<String, String> imageHeadersFor(String rawUrl) {
    final normalized = normalizeImageUrl(rawUrl);
    final uri = Uri.tryParse(normalized);
    if (uri == null) return const {};

    final host = uri.host.toLowerCase();
    final headers = <String, String>{
      'User-Agent': _browserUserAgent,
      'Accept': 'image/avif,image/webp,image/apng,image/*,*/*;q=0.8',
    };

    if (host == backendHost) {
      if (_tempBearerToken.isNotEmpty) {
        headers['Authorization'] = 'Bearer $_tempBearerToken';
      }
      return headers;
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
      headers['Referer'] = 'https://sektedoujin.cc/';
      return headers;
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
      headers['Referer'] = 'https://doujin.desu.xxx/';
      return headers;
    }

    return headers;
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
