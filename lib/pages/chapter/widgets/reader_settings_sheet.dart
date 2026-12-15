import 'package:flutter/material.dart';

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

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(32, 16, 32, 32),

      decoration: const BoxDecoration(
        color: AppColors.surface,

        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),

      child: Column(
        mainAxisSize: MainAxisSize.min,

        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Center(
            child: Container(
              width: 64,
              height: 6,
              decoration: BoxDecoration(
                color: AppColors.textMuted,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),

          const SizedBox(height: 36),

          const Text(
            'Auto Scroll',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
          ),

          Slider(
            value: autoScrollSpeed,
            min: 0.5,
            max: 3.0,
            divisions: 10,
            activeColor: AppColors.primary,
            inactiveColor: AppColors.border,
            label: '${autoScrollSpeed.toStringAsFixed(1)}x',
            onChanged: (value) {
              setState(() {
                autoScrollSpeed = value;
              });
              widget.onSpeedChanged(value);
            },
          ),

          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 2),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('0.5x', style: TextStyle(color: AppColors.textSecondary)),
                Text('1.5x', style: TextStyle(color: AppColors.textSecondary)),
                Text('3.0x', style: TextStyle(color: AppColors.textSecondary)),
              ],
            ),
          ),

          const SizedBox(height: 32),

          const Text(
            'Reading Mode',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
          ),

          const SizedBox(height: 18),

          Row(
            children: [
              Expanded(
                child: optionButton(
                  label: 'Continuous',
                  active: continuousMode,
                  onTap: () {
                    setState(() {
                      continuousMode = true;
                    });
                    widget.onModeChanged(true);
                  },
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: optionButton(
                  label: 'Paged',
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

          const SizedBox(height: 32),

          const Text(
            'Quality',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
          ),

          const SizedBox(height: 18),

          Row(
            children: [
              Expanded(
                child: optionButton(
                  label: 'Low Quality',
                  active: !highQuality,
                  onTap: () {
                    setState(() {
                      highQuality = false;
                    });
                    widget.onQualityChanged(false);
                  },
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: optionButton(
                  label: 'High Quality',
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
    );
  }

  Widget optionButton({
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 64,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: active ? AppColors.primary : AppColors.border,
            width: 1.4,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: active ? AppColors.textPrimary : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
