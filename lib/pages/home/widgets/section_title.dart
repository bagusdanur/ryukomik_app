import 'package:flutter/material.dart';

import '../../../core/widgets/section_header.dart';

class SectionTitle extends StatelessWidget {
  final String title;
  final String actionLabel;
  final VoidCallback? onTap;

  const SectionTitle({
    super.key,
    required this.title,
    this.actionLabel = 'Lihat Semua',
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SectionHeader(
      title: title,
      actionLabel: actionLabel,
      onTap: onTap,
    );
  }
}
