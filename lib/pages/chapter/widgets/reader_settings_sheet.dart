import 'package:flutter/material.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/theme/app_colors.dart';

class ReaderSettingsSheet extends StatefulWidget {
  final double autoScrollSpeed;
  final bool continuousMode;
  final bool highQuality;
  final ValueChanged<double> onSpeedChanged;
  final ValueChanged<bool> onModeChanged;
  final ValueChanged<bool> onQualityChanged;

  const ReaderSettingsSheet({
    super.key,
    required this.autoScrollSpeed,
    required this.continuousMode,
    required this.highQuality,
    required this.onSpeedChanged,
    required this.onModeChanged,
    required this.onQualityChanged,
  });

  @override
  State<ReaderSettingsSheet> createState() => _ReaderSettingsSheetState();
}

class _ReaderSettingsSheetState extends State<ReaderSettingsSheet> {
  static const List<double> _speedPresets = [0.5, 1.0, 1.5, 2.0, 3.0];

  late double autoScrollSpeed;
  late bool continuousMode;
  late bool highQuality;

  @override
  void initState() {
    super.initState();
    autoScrollSpeed = widget.autoScrollSpeed;
    continuousMode = widget.continuousMode;
    highQuality = widget.highQuality;
  }

  void _updateSpeed(double value) {
    setState(() {
      autoScrollSpeed = value;
    });
    widget.onSpeedChanged(value);
  }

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
      child: SingleChildScrollView(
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

            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(AppSizes.radiusS + 2),
                  ),
                  child: const Icon(
                    Icons.tune_rounded,
                    color: AppColors.primary,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Pengaturan Reader',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceAlt,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Icon(
                      Icons.close_rounded,
                      color: AppColors.textSecondary,
                      size: 18,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: AppSizes.paddingL),

            _sectionLabel('KECEPATAN AUTO SCROLL'),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              decoration: BoxDecoration(
                color: AppColors.surfaceAlt,
                borderRadius: BorderRadius.circular(AppSizes.radiusL),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.speed_rounded,
                        color: AppColors.textSecondary,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Kecepatan gulir otomatis',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(
                            AppSizes.radiusPill,
                          ),
                          border: Border.all(
                            color: AppColors.primary.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Text(
                          '${autoScrollSpeed.toStringAsFixed(1)}x',
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 4,
                      thumbShape: const RoundSliderThumbShape(
                        enabledThumbRadius: 8,
                      ),
                      overlayShape: const RoundSliderOverlayShape(
                        overlayRadius: 16,
                      ),
                      activeTrackColor: AppColors.primary,
                      inactiveTrackColor: AppColors.surfaceElevated,
                      thumbColor: AppColors.textPrimary,
                      overlayColor: AppColors.primary.withValues(alpha: 0.2),
                    ),
                    child: Slider(
                      value: autoScrollSpeed.clamp(0.5, 3.0),
                      min: 0.5,
                      max: 3.0,
                      divisions: 10,
                      onChanged: _updateSpeed,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: _speedPresets.map((preset) {
                      final selected = (autoScrollSpeed - preset).abs() < 0.05;
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => _updateSpeed(preset),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 160),
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: selected
                                    ? AppColors.primary
                                    : AppColors.surface,
                                borderRadius: BorderRadius.circular(
                                  AppSizes.radiusS,
                                ),
                                border: Border.all(
                                  color: selected
                                      ? AppColors.primary
                                      : AppColors.border,
                                ),
                              ),
                              child: Text(
                                '${preset.toStringAsFixed(1)}x',
                                style: TextStyle(
                                  color: selected
                                      ? AppColors.textPrimary
                                      : AppColors.textSecondary,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppSizes.paddingL),

            _sectionLabel('MODE BACA'),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _OptionCard(
                    icon: Icons.view_day_rounded,
                    title: 'Scroll Vertikal',
                    subtitle: 'Gulir mulus ke bawah',
                    active: continuousMode,
                    onTap: () {
                      setState(() {
                        continuousMode = true;
                      });
                      widget.onModeChanged(true);
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _OptionCard(
                    icon: Icons.auto_stories_rounded,
                    title: 'Per Halaman',
                    subtitle: 'Geser satu per satu',
                    active: !continuousMode,
                    onTap: () {
                      setState(() {
                        continuousMode = false;
                      });
                      widget.onModeChanged(false);
                    },
                  ),
                ),
              ],
            ),

            const SizedBox(height: AppSizes.paddingL),

            _sectionLabel('KUALITAS GAMBAR'),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _OptionCard(
                    icon: Icons.data_saver_on_rounded,
                    title: 'Hemat Data',
                    subtitle: 'Muat lebih ringan',
                    active: !highQuality,
                    onTap: () {
                      setState(() {
                        highQuality = false;
                      });
                      widget.onQualityChanged(false);
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _OptionCard(
                    icon: Icons.hd_rounded,
                    title: 'Kualitas HD',
                    subtitle: 'Lebih tajam & detail',
                    active: highQuality,
                    onTap: () {
                      setState(() {
                        highQuality = true;
                      });
                      widget.onQualityChanged(true);
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 2),
      child: Text(
        text,
        style: const TextStyle(
          color: AppColors.textMuted,
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.7,
        ),
      ),
    );
  }
}

class _OptionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool active;
  final VoidCallback onTap;

  const _OptionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: active ? AppColors.primarySoft : AppColors.surfaceAlt,
          borderRadius: BorderRadius.circular(AppSizes.radiusL),
          border: Border.all(
            color: active
                ? AppColors.primary.withValues(alpha: 0.75)
                : AppColors.border,
            width: active ? 1.4 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: active ? AppColors.primary : AppColors.surface,
                    borderRadius: BorderRadius.circular(AppSizes.radiusS + 2),
                  ),
                  child: Icon(
                    icon,
                    size: 17,
                    color: active
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                  ),
                ),
                const Spacer(),
                if (active)
                  const Icon(
                    Icons.check_circle_rounded,
                    color: AppColors.primary,
                    size: 18,
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
