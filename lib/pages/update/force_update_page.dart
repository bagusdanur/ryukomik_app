import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants/app_sizes.dart';
import '../../core/theme/app_colors.dart';
import '../../models/app_update_config_model.dart';

class ForceUpdatePage extends StatelessWidget {
  final AppUpdateStatus status;

  const ForceUpdatePage({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final config = status.config;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.paddingXL),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: 92,
                height: 92,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(AppSizes.radiusXL),
                  border: Border.all(color: AppColors.primary),
                ),
                child: const Icon(
                  Icons.system_update_alt_rounded,
                  color: AppColors.primary,
                  size: 46,
                ),
              ),
              const SizedBox(height: AppSizes.paddingXL),
              const Text(
                'Update Dibutuhkan',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  height: 1.12,
                ),
              ),
              const SizedBox(height: AppSizes.paddingM),
              Text(
                config?.message ??
                    'Versi Ryukomik yang kamu gunakan sudah tidak didukung. Silakan update untuk melanjutkan.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: AppSizes.paddingXL),
              _VersionCard(status: status),
              const SizedBox(height: AppSizes.paddingXL),
              FilledButton.icon(
                onPressed: config == null ? null : () => _openUpdateUrl(config),
                icon: const Icon(Icons.open_in_new_rounded),
                label: const Text('Update Sekarang'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.textPrimary,
                  foregroundColor: AppColors.background,
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openUpdateUrl(AppUpdateConfigModel config) async {
    final url = Uri.tryParse(config.updateUrl);
    if (url == null) return;
    await launchUrl(url, mode: LaunchMode.externalApplication);
  }
}

class _VersionCard extends StatelessWidget {
  final AppUpdateStatus status;

  const _VersionCard({required this.status});

  @override
  Widget build(BuildContext context) {
    final config = status.config;

    return Container(
      padding: const EdgeInsets.all(AppSizes.paddingL),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(AppSizes.radiusL),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          _VersionRow(label: 'Versi kamu', value: status.currentVersion),
          const SizedBox(height: AppSizes.paddingS),
          _VersionRow(label: 'Minimum', value: config?.minimumVersion ?? '-'),
          const SizedBox(height: AppSizes.paddingS),
          _VersionRow(label: 'Terbaru', value: config?.latestVersion ?? '-'),
        ],
      ),
    );
  }
}

class _VersionRow extends StatelessWidget {
  final String label;
  final String value;

  const _VersionRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 14,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }
}
