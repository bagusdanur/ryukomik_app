import 'dart:convert';
import 'dart:isolate';

import 'package:http/http.dart' as http;

import '../constants/api_endpoints.dart';
import '../constants/manga_source.dart';
import '../storage/api_cache_storage.dart';
import 'demo_preview_data.dart';
import '../../models/manga_model.dart';
import '../../models/search_model.dart';
import '../../models/detail_model.dart';
import '../../models/chapter_reader_model.dart';

class ApiService {
  static const MangaSource defaultSource = MangaSource.defaultSource;

  static String slugFromLink(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return '';

    final parsed = Uri.tryParse(trimmed);
    final segments =
        parsed?.pathSegments
            .where(
              (part) =>
                  part.isNotEmpty &&
                  part != 'manga' &&
                  part != 'komik' &&
                  part != 'detail',
            )
            .toList() ??
        [];

    if (segments.isNotEmpty) {
      return segments.last;
    }

    return trimmed.split('/').where((part) => part.isNotEmpty).last;
  }

  static Future<dynamic> _getJson(String url, {Duration? cacheDuration}) async {
    final maxAge = cacheDuration;

    if (maxAge != null) {
      final cachedBody = ApiCacheStorage.getFresh(url, maxAge);
      if (cachedBody != null) return _decodeJson(cachedBody);
    }

    try {
      final response = await http
          .get(Uri.parse(url))
          .timeout(const Duration(seconds: 20));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        final staleBody = ApiCacheStorage.getStale(url);
        if (staleBody != null) return _decodeJson(staleBody);

        throw Exception('Request failed: ${response.statusCode}');
      }

      if (maxAge != null) {
        await ApiCacheStorage.save(url, response.body);
      }

      return _decodeJson(response.body);
    } catch (_) {
      final staleBody = ApiCacheStorage.getStale(url);
      if (staleBody != null) return _decodeJson(staleBody);
      rethrow;
    }
  }

  static Future<dynamic> _decodeJson(String body) {
    return Isolate.run(() => jsonDecode(body));
  }

  static Future<List<SearchModel>> searchManga(
    String query, {
    MangaSource source = defaultSource,
  }) async {
    final json = await _getJson(
      ApiEndpoints.search(source, query),
      cacheDuration: const Duration(minutes: 5),
    );

    final List data = json['data'];

    return data.map((e) => SearchModel.fromJson(e, source: source)).toList();
  }

  static Future<DetailModel> fetchDetail(
    String slug, {
    MangaSource source = defaultSource,
  }) async {
    if (DemoPreviewData.isPreviewSlug(slug)) {
      return DemoPreviewData.detailFor(slug);
    }

    final json = await _getJson(
      ApiEndpoints.detail(source, slug),
      cacheDuration: const Duration(hours: 1),
    );

    return DetailModel.fromJson(json['data']);
  }

  static Future<ChapterReaderModel> fetchChapter(
    String slug, {
    MangaSource source = defaultSource,
  }) async {
    if (DemoPreviewData.isPreviewSlug(slug)) {
      return DemoPreviewData.chapterFor(slug);
    }

    final json = await _getJson(
      ApiEndpoints.chapter(source, slug),
      cacheDuration: const Duration(hours: 12),
    );

    return ChapterReaderModel.fromJson(json);
  }

  static Future<List<MangaModel>> fetchTerbaru(
    int page, {
    MangaSource source = defaultSource,
  }) async {
    final json = await _getJson(
      ApiEndpoints.pustaka(source, page),
      cacheDuration: const Duration(minutes: 5),
    );

    final List data = json['data'];

    return data.map((e) => MangaModel.fromJson(e, source: source)).toList();
  }

  static Future<Map<String, List<MangaModel>>> fetchHome({
    MangaSource source = defaultSource,
  }) async {
    final json = await _getJson(
      ApiEndpoints.home(source),
      cacheDuration: const Duration(minutes: 5),
    );

    final data = json['data'];

    return {
      'terbaru': (data['terbaru'] as List)
          .map((e) => MangaModel.fromJson(e, source: source))
          .toList(),

      'populerManga': (data['populer_manga'] as List)
          .map((e) => MangaModel.fromJson(e, source: source))
          .toList(),

      'populerManhwa': (data['populer_manhwa'] as List)
          .map((e) => MangaModel.fromJson(e, source: source))
          .toList(),

      'populerManhua': (data['populer_manhua'] as List)
          .map((e) => MangaModel.fromJson(e, source: source))
          .toList(),
    };
  }

  static Future<Map<String, List<Map<String, String>>>> fetchKomikuFilters() async {
    try {
      final json = await _getJson(
        ApiEndpoints.komikuFilters(),
        cacheDuration: const Duration(hours: 6),
      );
      final data = json['data'] as Map<String, dynamic>? ?? {};
      final result = <String, List<Map<String, String>>>{};
      for (final entry in data.entries) {
        if (entry.value is List) {
          result[entry.key] = (entry.value as List)
              .map((e) => {
                    'value': e['value']?.toString() ?? '',
                    'label': e['label']?.toString() ?? '',
                  })
              .toList();
        }
      }
      return result;
    } catch (_) {
      return {};
    }
  }

  static Future<List<MangaModel>> fetchKomikuFiltered({
    int page = 1,
    String? orderby,
    String? tipe,
    String? genre,
    String? status,
  }) async {
    final json = await _getJson(
      ApiEndpoints.komikuPustakaFilter(
        page: page,
        orderby: orderby,
        tipe: tipe,
        genre: genre,
        status: status,
      ),
      cacheDuration: const Duration(minutes: 3),
    );

    final List data = json['data'] as List? ?? [];
    return data
        .map((e) => MangaModel.fromJson(e, source: MangaSource.komiku))
        .toList();
  }
}
