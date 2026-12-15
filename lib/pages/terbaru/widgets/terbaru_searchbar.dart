import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

class TerbaruSearchbar extends StatefulWidget {
  final Function(String) onChanged;

  const TerbaruSearchbar({super.key, required this.onChanged});

  @override
  State<TerbaruSearchbar> createState() => _TerbaruSearchbarState();
}

class _TerbaruSearchbarState extends State<TerbaruSearchbar> {
  final TextEditingController controller = TextEditingController();

  Timer? debounce;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),

      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 52,

              decoration: BoxDecoration(
                color: AppColors.surface,

                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border),
              ),

              child: TextField(
                controller: controller,

                onChanged: (value) {
                  if (debounce?.isActive ?? false) {
                    debounce!.cancel();
                  }

                  debounce = Timer(const Duration(milliseconds: 500), () {
                    widget.onChanged(value);
                  });
                },

                style: const TextStyle(color: AppColors.textPrimary),

                decoration: const InputDecoration(
                  border: InputBorder.none,

                  prefixIcon: Icon(Icons.search),

                  hintText: 'Search manga...',

                  hintStyle: TextStyle(color: AppColors.textMuted),
                ),
              ),
            ),
          ),

          const SizedBox(width: 10),

          Container(
            width: 52,
            height: 52,

            decoration: BoxDecoration(
              color: AppColors.surface,

              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
            ),

            child: const Icon(Icons.tune, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
