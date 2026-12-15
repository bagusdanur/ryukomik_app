import 'package:flutter/material.dart';

import '../../../core/constants/app_backend_config.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/services/app_backend_service.dart';
import '../../../core/theme/app_colors.dart';
import '../app_management_page.dart';

class AppManagementPanel extends StatefulWidget {
  const AppManagementPanel({super.key});

  @override
  State<AppManagementPanel> createState() => _AppManagementPanelState();
}

class _AppManagementPanelState extends State<AppManagementPanel> {
  late Future<Map<String, dynamic>> stats;

  static const _menuEntries = [
    (0, 'Request Premium', 'Verifikasi pembayaran & aktivasi', Icons.receipt_long_rounded),
    (1, 'Pengumuman', 'Kelola banner & info pengguna', Icons.campaign_rounded),
    (2, 'Premium Web Terhubung', 'Sinkronisasi akun web & APK', Icons.link_rounded),
    (3, 'Konfigurasi Update', 'Atur versi minimum & link APK', Icons.system_update_rounded),
  ];

  @override
  void initState() {
    super.initState();
    stats = _fetchStats();
  }

  Future<Map<String, dynamic>> _fetchStats() {
    return AppBackendConfig.enabled
        ? const AppBackendService().request('/admin/stats', auth: true)
        : Future.value({});
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 3.5,
              height: 16,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(AppSizes.radiusPill),
              ),
            ),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'Pengelolaan Aplikasi',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppSizes.radiusL),
            border: Border.all(color: AppColors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (AppBackendConfig.enabled)
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
                  child: FutureBuilder<Map<String, dynamic>>(
                    future: stats,
                    builder: (context, snap) {
                      if (snap.hasData) {
                        final pending = snap.data!['pending_requests'] ?? 0;
                        final activeAnn = snap.data!['active_announcements'] ?? 0;
                        return Row(
                          children: [
                            Expanded(
                              child: _SummaryPill(
                                label: 'Pending Request',
                                value: '$pending',
                                accent: AppColors.gold,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _SummaryPill(
                                label: 'Pengumuman Aktif',
                                value: '$activeAnn',
                                accent: AppColors.primary,
                              ),
                            ),
                          ],
                        );
                      }
                      if (snap.hasError) {
                        return Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Ringkasan backend gagal dimuat.',
                                style: TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                setState(() {
                                  stats = _fetchStats();
                                });
                              },
                              child: const Text('Coba lagi'),
                            ),
                          ],
                        );
                      }
                      return const ClipRRect(
                        borderRadius: BorderRadius.all(Radius.circular(99)),
                        child: LinearProgressIndicator(
                          minHeight: 3,
                          backgroundColor: AppColors.surfaceElevated,
                          valueColor: AlwaysStoppedAnimation(AppColors.primary),
                        ),
                      );
                    },
                  ),
                ),
              if (!AppBackendConfig.enabled)
                const Padding(
                  padding: EdgeInsets.fromLTRB(14, 12, 14, 8),
                  child: Text(
                    'Layanan pengelolaan aplikasi belum tersedia.',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                  ),
                ),
              const Divider(height: 1, color: AppColors.border),
              for (int i = 0; i < _menuEntries.length; i++) ...[
                InkWell(
                  onTap: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            AppManagementPage(initialTab: _menuEntries[i].$1),
                      ),
                    );
                    if (mounted && AppBackendConfig.enabled) {
                      setState(() {
                        stats = _fetchStats();
                      });
                    }
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: AppColors.surfaceAlt,
                            borderRadius: BorderRadius.circular(
                              AppSizes.radiusS + 2,
                            ),
                          ),
                          child: Icon(
                            _menuEntries[i].$4,
                            size: 18,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _menuEntries[i].$2,
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _menuEntries[i].$3,
                                style: const TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.textMuted,
                          size: 19,
                        ),
                      ],
                    ),
                  ),
                ),
                if (i < _menuEntries.length - 1)
                  const Divider(
                    height: 1,
                    indent: 62,
                    color: AppColors.border,
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _SummaryPill extends StatelessWidget {
  final String label;
  final String value;
  final Color accent;

  const _SummaryPill({
    required this.label,
    required this.value,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(AppSizes.radiusM),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: accent,
              fontSize: 13.5,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}
