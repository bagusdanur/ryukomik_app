import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../constants/app_sizes.dart';
import '../constants/manga_source.dart';
import '../storage/source_settings_storage.dart';
import '../theme/app_colors.dart';

Future<void> showSourcePickerSheet(
  BuildContext context, {
  required MangaSource currentSource,
  required ValueChanged<MangaSource> onSelected,
  VoidCallback? onRequireLogin,
}) async {
  final hideAdult = await SourceSettingsStorage.getHideAdult();
  if (!context.mounted) return;

  final picked = await showModalBottomSheet<MangaSource>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (sheetContext) {
      return _SourcePickerSheet(
        currentSource: currentSource,
        hideAdult: hideAdult,
      );
    },
  );

  if (picked == null || !context.mounted) return;
  if (picked == currentSource) return;

  if (!picked.isAdult) {
    onSelected(picked);
    return;
  }

  final isSignedIn = Supabase.instance.client.auth.currentUser != null;
  if (!isSignedIn) {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSizes.radiusL),
            side: const BorderSide(color: AppColors.border),
          ),
          title: const Text(
            'Login Diperlukan',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          content: const Text(
            'Source 18+ hanya tersedia untuk akun yang sudah login dan berusia 18 tahun ke atas.',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13.5,
              height: 1.45,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text(
                'Batal',
                style: TextStyle(color: AppColors.textMuted),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                onRequireLogin?.call();
              },
              child: const Text('Masuk'),
            ),
          ],
        );
      },
    );
    return;
  }

  final confirmedBefore = await SourceSettingsStorage.isAdultConfirmed();
  if (!context.mounted) return;

  if (!confirmedBefore) {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSizes.radiusL),
            side: const BorderSide(color: AppColors.border),
          ),
          title: const Row(
            children: [
              Icon(
                Icons.warning_amber_rounded,
                color: AppColors.primary,
                size: 22,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Konfirmasi Usia 18+',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          content: const Text(
            'Source ini berisi konten dewasa (18+). Pastikan kamu berusia minimal 18 tahun sebelum melanjutkan.',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13.5,
              height: 1.45,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text(
                'Batal',
                style: TextStyle(color: AppColors.textMuted),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Ya, Saya 18+'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !context.mounted) return;
    await SourceSettingsStorage.setAdultConfirmed(true);
  }

  onSelected(picked);
}

class _SourcePickerSheet extends StatelessWidget {
  final MangaSource currentSource;
  final bool hideAdult;

  const _SourcePickerSheet({
    required this.currentSource,
    required this.hideAdult,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        AppSizes.pagePadding,
        AppSizes.paddingM,
        AppSizes.pagePadding,
        MediaQuery.paddingOf(context).bottom + AppSizes.paddingL,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppSizes.radiusXL),
        ),
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.borderStrong,
                borderRadius: BorderRadius.circular(AppSizes.radiusPill),
              ),
            ),
          ),
          const SizedBox(height: AppSizes.paddingM),
          const Row(
            children: [
              Icon(
                Icons.swap_horiz_rounded,
                color: AppColors.primary,
                size: 20,
              ),
              SizedBox(width: 8),
              Text(
                'Pilih Source',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.paddingL),
          const _GroupHeading(
            icon: Icons.menu_book_rounded,
            label: 'KOMIK',
            color: AppColors.textMuted,
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: MangaSource.mangaSources.map((source) {
              return _SourceChip(
                source: source,
                active: source == currentSource,
                onTap: () => Navigator.pop(context, source),
              );
            }).toList(),
          ),
          if (!hideAdult) ...[
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Divider(height: 1, color: AppColors.border),
            ),
            const _GroupHeading(
              icon: Icons.warning_amber_rounded,
              label: '18+ (WAJIB LOGIN & 18+)',
              color: AppColors.primary,
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: MangaSource.adultSources.map((source) {
                return _SourceChip(
                  source: source,
                  active: source == currentSource,
                  onTap: () => Navigator.pop(context, source),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }
}

class _GroupHeading extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _GroupHeading({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            color: color,
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.8,
          ),
        ),
      ],
    );
  }
}

class _SourceChip extends StatelessWidget {
  final MangaSource source;
  final bool active;
  final VoidCallback onTap;

  const _SourceChip({
    required this.source,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: active ? AppColors.primarySoft : AppColors.surfaceAlt,
          borderRadius: BorderRadius.circular(AppSizes.radiusPill),
          border: Border.all(
            color: active
                ? AppColors.primary.withValues(alpha: 0.75)
                : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (source.isAdult) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text(
                  '18+',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 6),
            ],
            Text(
              source.label,
              style: TextStyle(
                color: active ? AppColors.textPrimary : AppColors.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
            if (active) ...[
              const SizedBox(width: 6),
              const Icon(
                Icons.check_circle_rounded,
                size: 14,
                color: AppColors.primary,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class SourceSelector extends StatelessWidget {
  final MangaSource value;
  final ValueChanged<MangaSource> onChanged;

  const SourceSelector({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: AppSizes.pagePadding),
        scrollDirection: Axis.horizontal,
        itemCount: MangaSource.mangaSources.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final source = MangaSource.mangaSources[index];
          return _SourceChip(
            source: source,
            active: source == value,
            onTap: () => onChanged(source),
          );
        },
      ),
    );
  }
}
