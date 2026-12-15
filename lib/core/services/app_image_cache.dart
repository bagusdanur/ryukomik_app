import 'dart:io';

import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

/// Isolated, timeout-protected image cache managers so slow/blocked cover hosts
/// can never starve or deadlock chapter reader image downloads.
class AppImageCache {
  AppImageCache._();

  static final CacheManager coverManager = CacheManager(
    Config(
      'ryukomik_covers_v2',
      stalePeriod: const Duration(days: 7),
      maxNrOfCacheObjects: 400,
      fileService: _TimeoutHttpFileService(
        connectTimeout: const Duration(seconds: 8),
        headersTimeout: const Duration(seconds: 12),
        streamTimeout: const Duration(seconds: 15),
        maxConcurrentFetches: 6,
        maxConnectionsPerHost: 6,
      ),
    ),
  );

  static final CacheManager chapterManager = CacheManager(
    Config(
      'ryukomik_chapters_v2',
      stalePeriod: const Duration(days: 2),
      maxNrOfCacheObjects: 250,
      fileService: _TimeoutHttpFileService(
        connectTimeout: const Duration(seconds: 10),
        headersTimeout: const Duration(seconds: 18),
        streamTimeout: const Duration(seconds: 20),
        maxConcurrentFetches: 4,
        maxConnectionsPerHost: 4,
      ),
    ),
  );
}

class _TimeoutHttpFileService extends FileService {
  _TimeoutHttpFileService({
    required Duration connectTimeout,
    required this.headersTimeout,
    required this.streamTimeout,
    required int maxConcurrentFetches,
    int maxConnectionsPerHost = 6,
  }) : _client = IOClient(
         HttpClient()
           ..connectionTimeout = connectTimeout
           ..idleTimeout = const Duration(seconds: 15)
           ..maxConnectionsPerHost = maxConnectionsPerHost,
       ) {
    concurrentFetches = maxConcurrentFetches;
  }

  final http.Client _client;
  final Duration headersTimeout;
  final Duration streamTimeout;

  @override
  Future<FileServiceResponse> get(
    String url, {
    Map<String, String>? headers,
  }) async {
    final req = http.Request('GET', Uri.parse(url));
    if (headers != null) {
      req.headers.addAll(headers);
    }
    final httpResponse = await _client.send(req).timeout(headersTimeout);
    return _TimeoutFileServiceResponse(
      HttpGetResponse(httpResponse),
      streamTimeout,
    );
  }
}

class _TimeoutFileServiceResponse implements FileServiceResponse {
  _TimeoutFileServiceResponse(this._inner, this._streamTimeout);

  final HttpGetResponse _inner;
  final Duration _streamTimeout;

  @override
  Stream<List<int>> get content => _inner.content.timeout(_streamTimeout);

  @override
  int? get contentLength => _inner.contentLength;

  @override
  String? get eTag => _inner.eTag;

  @override
  String get fileExtension => _inner.fileExtension;

  @override
  int get statusCode => _inner.statusCode;

  @override
  DateTime get validTill => _inner.validTill;
}
