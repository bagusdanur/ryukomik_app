import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

class ChapterTopbar extends StatelessWidget {
  final String title;
  final VoidCallback? onComments;
  final int commentCount;

  const ChapterTopbar({
    super.key,
    required this.title,
    this.onComments,
    this.commentCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(top: 50, left: 16, right: 16, bottom: 14),

      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,

          end: Alignment.bottomCenter,

          colors: [
            AppColors.readerBlack.withValues(alpha: 0.85),

            Colors.transparent,
          ],
        ),
      ),

      child: Row(
        children: [
          GestureDetector(
            onTap: () {
              Navigator.pop(context);
            },

            child: const Icon(
              Icons.arrow_back_ios_new_rounded,

              color: AppColors.textPrimary,
            ),
          ),

          const SizedBox(width: 16),

          Expanded(
            child: Text(
              title,

              maxLines: 1,

              overflow: TextOverflow.ellipsis,

              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 16,

                fontWeight: FontWeight.bold,
              ),
            ),
          ),

          const SizedBox(width: 12),

          Stack(
            clipBehavior: Clip.none,
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onComments,
                child: Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.background.withValues(alpha: 0.88),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.chat_bubble_outline_rounded,
                    color: AppColors.textPrimary,
                    size: 21,
                  ),
                ),
              ),
              if (commentCount > 0)
                Positioned(
                  right: -2,
                  top: -3,
                  child: Container(
                    constraints: const BoxConstraints(
                      minWidth: 18,
                      minHeight: 18,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(
                        color: AppColors.readerBlack,
                        width: 2,
                      ),
                    ),
                    child: Text(
                      commentCount > 99 ? '99+' : '$commentCount',
                      style: const TextStyle(
                        color: AppColors.background,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
