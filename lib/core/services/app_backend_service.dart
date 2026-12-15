import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../constants/app_backend_config.dart';

class AppBackendException implements Exception {
  final String message;
  final int? status;
  const AppBackendException(this.message, [this.status]);
  @override
  String toString() => message;
}

class AppBackendService {
  final http.Client? client;
  final String? baseUrl;
  final Future<Map<String, String>> Function(bool auth)? headerProvider;
  const AppBackendService({this.client, this.baseUrl, this.headerProvider});

  Future<Map<String, String>> _headers(
    bool auth, {
    String? expectedUserId,
  }) async {
    if (headerProvider != null) return headerProvider!(auth);
    final headers = <String, String>{'Content-Type': 'application/json'};
    Session? session = Supabase.instance.client.auth.currentSession;
    if (session != null && session.isExpired) {
      session = (await Supabase.instance.client.auth.refreshSession()).session;
    }
    if (auth && session == null) {
      throw const AppBackendException('Login diperlukan.', 401);
    }
    if (expectedUserId != null &&
        (session?.user.id ?? 'guest') != expectedUserId) {
      throw const AppBackendException('Akun berubah. Muat ulang.');
    }
    if (session != null) {
      headers['Authorization'] = 'Bearer ${session.accessToken}';
    }
    return headers;
  }

  Uri _url(String path) {
    final base = baseUrl ?? AppBackendConfig.baseUrl;
    if (base.isEmpty) {
      throw const AppBackendException('Layanan belum tersedia.');
    }
    return Uri.parse('${base.replaceAll(RegExp(r'/$'), '')}$path');
  }

  Future<Map<String, dynamic>> request(
    String path, {
    Map<String, dynamic>? body,
    bool auth = false,
    String? expectedUserId,
  }) async {
    final headers = await _headers(auth, expectedUserId: expectedUserId);
    final http.Response response;
    final transport = client ?? http.Client();
    try {
      response =
          await (body == null
                  ? transport.get(_url(path), headers: headers)
                  : transport.post(
                      _url(path),
                      headers: headers,
                      body: jsonEncode(body),
                    ))
              .timeout(const Duration(seconds: 20));
    } finally {
      if (client == null) transport.close();
    }
    dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } catch (_) {
      throw AppBackendException(
        'Layanan mengirim response tidak valid.',
        response.statusCode,
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AppBackendException(
        decoded is Map
            ? decoded['error']?.toString() ?? 'Permintaan gagal.'
            : 'Permintaan gagal.',
        response.statusCode,
      );
    }
    if (decoded is! Map<String, dynamic>) {
      throw const AppBackendException('Response layanan tidak valid.');
    }
    return decoded;
  }

  Future<Uint8List> proof(String id) async {
    final transport = client ?? http.Client();
    try {
      final response = await transport
          .get(
            _url('/admin/premium/requests/$id/proof'),
            headers: await _headers(true),
          )
          .timeout(const Duration(seconds: 20));
      if (response.statusCode != 200) {
        throw const AppBackendException('Bukti gagal dimuat.');
      }
      return response.bodyBytes;
    } finally {
      if (client == null) transport.close();
    }
  }
}
