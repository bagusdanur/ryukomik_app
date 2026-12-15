import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/bug_report_model.dart';

class BugReportService {
  const BugReportService();

  static const _imgbbApiKey = '32953540782144bb5121c34618e02e1d';

  SupabaseClient get _client => Supabase.instance.client;

  Future<List<BugReportModel>> getReports() async {
    final user = _client.auth.currentUser;
    if (user == null) return const [];

    final response = await _client
        .from('bug_reports')
        .select()
        .order('created_at', ascending: false);

    return response.map((item) => BugReportModel.fromMap(item)).toList();
  }

  Future<BugReportModel> createReport({
    required String title,
    required String description,
    required String severity,
    String screenshotUrl = '',
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw const AuthException('Login diperlukan untuk mengirim bug report.');
    }

    final info = await PackageInfo.fromPlatform();
    final response = await _client
        .from('bug_reports')
        .insert({
          'user_id': user.id,
          'title': title.trim(),
          'description': description.trim(),
          'severity': severity,
          'device_info': _deviceInfo(),
          'app_version': '${info.version}+${info.buildNumber}',
          'screenshot_url': screenshotUrl,
        })
        .select()
        .single();

    return BugReportModel.fromMap(response);
  }

  Future<String> uploadScreenshot(String imagePath) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('https://api.imgbb.com/1/upload?key=$_imgbbApiKey'),
    );

    request.files.add(await http.MultipartFile.fromPath('image', imagePath));

    final response = await request.send();
    final body = await response.stream.bytesToString();
    final decoded = jsonDecode(body) as Map<String, dynamic>;

    if (response.statusCode < 200 ||
        response.statusCode >= 300 ||
        decoded['success'] != true) {
      throw const AuthException('Upload gambar gagal.');
    }

    final data = decoded['data'];
    if (data is! Map<String, dynamic>) {
      throw const AuthException('Response upload gambar tidak valid.');
    }

    return _imageCandidates(data).join('|');
  }

  List<String> _imageCandidates(Map<String, dynamic> data) {
    final urls = <String>[];

    void add(Object? value) {
      final url = value?.toString().trim();
      if (url == null || url.isEmpty || urls.contains(url)) return;
      urls.add(url);
    }

    final image = data['image'];
    final medium = data['medium'];
    final thumb = data['thumb'];

    if (image is Map<String, dynamic>) add(image['url']);
    add(data['display_url']);
    if (medium is Map<String, dynamic>) add(medium['url']);
    if (thumb is Map<String, dynamic>) add(thumb['url']);
    add(data['url']);

    return urls;
  }

  Future<List<BugReportModel>> getAdminReports({String? status}) async {
    final response = status != null && status != 'all'
        ? await _client
              .from('bug_reports')
              .select()
              .eq('status', status)
              .order('created_at', ascending: false)
        : await _client
              .from('bug_reports')
              .select()
              .order('created_at', ascending: false);
    return response.map((item) => BugReportModel.fromMap(item)).toList();
  }

  Future<BugReportModel> updateStatus({
    required String reportId,
    required String status,
    String? adminNote,
  }) async {
    final updates = <String, dynamic>{
      'status': status,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };

    if (adminNote != null) {
      updates['admin_note'] = adminNote.trim();
    }

    final response = await _client
        .from('bug_reports')
        .update(updates)
        .eq('id', reportId)
        .select()
        .single();

    return BugReportModel.fromMap(response);
  }

  String _deviceInfo() {
    if (Platform.isAndroid) {
      return 'Android ${Platform.operatingSystemVersion}';
    }
    if (Platform.isIOS) {
      return 'iOS ${Platform.operatingSystemVersion}';
    }
    return '${Platform.operatingSystem} ${Platform.operatingSystemVersion}';
  }
}
