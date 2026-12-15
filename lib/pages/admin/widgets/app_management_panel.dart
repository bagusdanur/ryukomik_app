import 'package:flutter/material.dart';
import '../../../core/constants/app_backend_config.dart';
import '../../../core/services/app_backend_service.dart';
import '../app_management_page.dart';

class AppManagementPanel extends StatefulWidget {
  const AppManagementPanel({super.key});
  @override
  State<AppManagementPanel> createState() => _AppManagementPanelState();
}

class _AppManagementPanelState extends State<AppManagementPanel> {
  late Future<Map<String, dynamic>> stats;
  @override
  void initState() {
    super.initState();
    stats = AppBackendConfig.enabled
        ? const AppBackendService().request('/admin/stats', auth: true)
        : Future.value({});
  }

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Pengelolaan Aplikasi',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          if (AppBackendConfig.enabled)
            FutureBuilder<Map<String, dynamic>>(
              future: stats,
              builder: (context, snap) {
                if (snap.hasData) {
                  return Text(
                    '${snap.data!['pending_requests']} request menunggu · ${snap.data!['active_announcements']} pengumuman aktif',
                  );
                }
                if (snap.hasError) {
                  return TextButton(
                    onPressed: () {
                      setState(() {
                        stats = const AppBackendService().request(
                          '/admin/stats',
                          auth: true,
                        );
                      });
                    },
                    child: const Text('Ringkasan gagal dimuat. Coba lagi'),
                  );
                }
                return const LinearProgressIndicator();
              },
            ),
          if (!AppBackendConfig.enabled)
            const Text('Layanan pengelolaan aplikasi belum tersedia.'),
          for (final entry in [
            (0, 'Request Premium'),
            (1, 'Pengumuman'),
            (2, 'Premium Web Terhubung'),
            (3, 'Konfigurasi Update'),
          ])
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(entry.$2),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => AppManagementPage(initialTab: entry.$1),
                  ),
                );
                if (mounted && AppBackendConfig.enabled) {
                  setState(() {
                    stats = const AppBackendService().request(
                      '/admin/stats',
                      auth: true,
                    );
                  });
                }
              },
            ),
        ],
      ),
    ),
  );
}
