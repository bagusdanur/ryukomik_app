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
  /// - Rewrites localhost/127.0.0.1 and legacy backend hosts (api.ryukomik.com,
  ///   *.instabox.tech) to [_base]
  /// - Fixes migrated Komiku thumbnail hosts to thumbnail.komiku.to
  /// - Routes Sekte (Source 7) ISP-blocked image hosts through backend image proxy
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

    final legacyBackendMatch = RegExp(
      r'^https?://(?:api\.ryukomik\.com|[a-z0-9-]+\.instabox\.tech)(/.*)$',
      caseSensitive: false,
    ).firstMatch(value);
    if (legacyBackendMatch != null) {
      value = '$_base${legacyBackendMatch.group(1)}';
    }

    value = value.replaceAll(
      RegExp(r'://thumbnail\.komiku\.(?:org|id|co\.id|to)/'),
      '://thumbnail.komiku.to/',
    );

    final uri = Uri.tryParse(value);
    if (uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        _isSekteImageHost(uri.host.toLowerCase())) {
      return '$_base/sekte/image?url=${Uri.encodeComponent(value)}';
    }

    return value;
  }

  static bool _isSekteImageHost(String host) {
    return host == 'sektedoujin.cc' ||
        host == 'sektedoujin.com' ||
        host.endsWith('.sektedoujin.com') ||
        host == 'cdnasu.xyz' ||
        host == 'cdn.komikindo.info' ||
        host == 'cdnkomikindo.xyz' ||
        host == 'wibulep.xyz' ||
        host == 'cdnime.xyz' ||
        host == 'cdnfgo.xyz' ||
        host == 'uqni.net' ||
        host.endsWith('.uqni.net');
  }

  static bool _isKiryuuCoverHost(String host) {
    return host == 'kiryuu.to' ||
        host.endsWith('.kiryuu.to') ||
        host == 'kiryuu.org' ||
        host.endsWith('.kiryuu.org');
  }

  /// Returns a backend proxy fallback URL when a direct external image host fails
  /// (e.g. blocked or throttled on mobile ISP). Returns null if already proxied.
  static String? fallbackProxyImageUrl(String resolvedUrl) {
    final trimmed = resolvedUrl.trim();
    if (trimmed.isEmpty || isBackendUrl(trimmed)) return null;

    final uri = Uri.tryParse(trimmed);
    if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) {
      return null;
    }

    final host = uri.host.toLowerCase();
    if (_isSekteImageHost(host)) {
      return '$_base/sekte/image?url=${Uri.encodeComponent(trimmed)}';
    }
    if (_isKiryuuCoverHost(host)) {
      return '$_base/kiryuu/image?url=${Uri.encodeComponent(trimmed)}';
    }

    return '$_base/luvyaa/image?url=${Uri.encodeComponent(trimmed)}';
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
      // Avoid image/avif so CDNs serve Android-safe WebP/JPEG/PNG.
      'Accept': 'image/webp,image/jpeg,image/png,*/*;q=0.8',
    };

    if (host == backendHost) {
      if (_tempBearerToken.isNotEmpty) {
        headers['Authorization'] = 'Bearer $_tempBearerToken';
      }
      return headers;
    }

    // Kiryuu rejects requests that send a Referer header.
    if (_isKiryuuCoverHost(host) || host == 'cdn.kiryuu.io') {
      return headers;
    }

    if (_isSekteImageHost(host)) {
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
