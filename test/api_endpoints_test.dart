import 'package:flutter_test/flutter_test.dart';
import 'package:ryukomik_app/core/constants/api_endpoints.dart';

void main() {
  group('ApiEndpoints.normalizeImageUrl', () {
    test('rewrites localhost and legacy backend hosts to active baseUrl', () {
      expect(
        ApiEndpoints.normalizeImageUrl(
          'http://127.0.0.1:3012/komikid/image?url=abc',
        ),
        '${ApiEndpoints.baseUrl}/komikid/image?url=abc',
      );
      expect(
        ApiEndpoints.normalizeImageUrl(
          'https://api.ryukomik.com/josei/image?url=xyz',
        ),
        '${ApiEndpoints.baseUrl}/josei/image?url=xyz',
      );
      expect(
        ApiEndpoints.normalizeImageUrl(
          'https://3012-agq7gtbvzxdbbmev26nbscgtla.instabox.tech/luvyaa/image?url=xyz',
        ),
        '${ApiEndpoints.baseUrl}/luvyaa/image?url=xyz',
      );
    });

    test('proxies sekte cover and chapter hosts through backend image route', () {
      final cover = ApiEndpoints.normalizeImageUrl(
        'https://sektedoujin.cc/uploads/covers/sample.jpg',
      );
      expect(
        cover,
        '${ApiEndpoints.baseUrl}/luvyaa/image?url=${Uri.encodeComponent('https://sektedoujin.cc/uploads/covers/sample.jpg')}',
      );

      final chapterImg = ApiEndpoints.normalizeImageUrl(
        'https://cdnasu.xyz/wp-content/uploads/2026/12/000-24.jpg',
      );
      expect(
        chapterImg,
        '${ApiEndpoints.baseUrl}/luvyaa/image?url=${Uri.encodeComponent('https://cdnasu.xyz/wp-content/uploads/2026/12/000-24.jpg')}',
      );
    });
  });

  group('ApiEndpoints.fallbackProxyImageUrl', () {
    test('uses kiryuu proxy for kiryuu covers and luvyaa proxy for other hosts', () {
      const kiryuuCover =
          'https://v8.kiryuu.to/wp-content/uploads/2021/04/sample.jpg';
      expect(
        ApiEndpoints.fallbackProxyImageUrl(kiryuuCover),
        '${ApiEndpoints.baseUrl}/kiryuu/image?url=${Uri.encodeComponent(kiryuuCover)}',
      );

      const kiryuuPage = 'https://cdn.kiryuu.io/K/sample/1/1.jpg';
      expect(
        ApiEndpoints.fallbackProxyImageUrl(kiryuuPage),
        '${ApiEndpoints.baseUrl}/luvyaa/image?url=${Uri.encodeComponent(kiryuuPage)}',
      );
    });

    test('returns null for already-proxied backend URLs', () {
      expect(
        ApiEndpoints.fallbackProxyImageUrl(
          '${ApiEndpoints.baseUrl}/luvyaa/image?url=abc',
        ),
        isNull,
      );
    });
  });

  group('ApiEndpoints.imageHeadersFor', () {
    test('does not request AVIF and omits Referer on Kiryuu hosts', () {
      final kiryuuHeaders = ApiEndpoints.imageHeadersFor(
        'https://cdn.kiryuu.io/K/sample/1/1.jpg',
      );
      expect(kiryuuHeaders['Accept'], isNot(contains('avif')));
      expect(kiryuuHeaders.containsKey('Referer'), isFalse);
    });
  });
}
