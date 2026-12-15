import 'package:flutter/material.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/theme/app_colors.dart';

class AutoScrollSpeedSheet extends StatefulWidget {
  final double speed;
  final ValueChanged<double> onChanged;

  const AutoScrollSpeedSheet({
    super.key,
    required this.speed,
    required this.onChanged,
  });

  @override
  State<AutoScrollSpeedSheet> createState() => _AutoScrollSpeedSheetState();
}

class _AutoScrollSpeedSheetState extends State<AutoScrollSpeedSheet> {
  late double speed;

  @override
  void initState() {
    super.initState();
    speed = widget.speed;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.paddingXL,
        AppSizes.paddingL,
        AppSizes.paddingXL,
        AppSizes.paddingXL,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppSizes.radiusXL),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 52,
              height: 5,
              decoration: BoxDecoration(
                color: AppColors.textMuted,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
          const SizedBox(height: AppSizes.paddingXL),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Auto Scroll',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Text(
                speedLabel(speed),
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          Slider(
            value: speed,
            min: 0.5,
            max: 3.0,
            divisions: 10,
            activeColor: AppColors.primary,
            inactiveColor: AppColors.border,
            label: speedLabel(speed),
            onChanged: (value) {
              setState(() {
                speed = value;
              });
              widget.onChanged(value);
            },
          ),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '0,5x',
                style: TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                '1,5x',
                style: TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                '3,0x',
                style: TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

String speedLabel(double value) {
  return '${value.toStringAsFixed(1).replaceAll('.', ',')}x';
}
