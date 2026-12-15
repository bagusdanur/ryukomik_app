import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/constants/app_sizes.dart';
import '../../core/services/leaderboard_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_cached_image.dart';
import '../../core/widgets/app_empty_state.dart';
import '../../core/widgets/app_loading.dart';
import '../../models/leaderboard_entry_model.dart';

class RankingPage extends StatefulWidget {
  const RankingPage({super.key});

  @override
  State<RankingPage> createState() => _RankingPageState();
}

class _RankingPageState extends State<RankingPage> {
  final LeaderboardService leaderboardService = const LeaderboardService();

  late Future<List<LeaderboardEntryModel>> futureLeaderboard;
  String? currentUserId;

  @override
  void initState() {
    super.initState();
    currentUserId = Supabase.instance.client.auth.currentUser?.id;
    futureLeaderboard = _loadLeaderboard();
  }

  Future<List<LeaderboardEntryModel>> _loadLeaderboard() {
    return leaderboardService.getLeaderboard();
  }

  void _refresh() {
    setState(() {
      futureLeaderboard = _loadLeaderboard();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: FutureBuilder<List<LeaderboardEntryModel>>(
          future: futureLeaderboard,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const AppLoading(message: 'Memuat leaderboard...');
            }

            if (snapshot.hasError) {
              return AppEmptyState(
                icon: Icons.leaderboard_outlined,
                title: 'Leaderboard belum bisa dibuka.',
                message: _errorMessage(snapshot.error),
                onRetry: _refresh,
              );
            }

            final entries = snapshot.data ?? [];
            if (entries.isEmpty) {
              return AppEmptyState(
                icon: Icons.military_tech_outlined,
                title: 'Belum ada ranking.',
                message: 'Mulai baca chapter untuk mengumpulkan XP.',
                onRetry: _refresh,
              );
            }

            return RefreshIndicator(
              color: AppColors.primary,
              backgroundColor: AppColors.surface,
              onRefresh: () async => _refresh(),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  AppSizes.paddingL,
                  AppSizes.paddingL,
                  AppSizes.paddingL,
                  AppSizes.paddingXL,
                ),
                children: [
                  const _Header(),
                  const SizedBox(height: AppSizes.paddingL),
                  for (final entry in entries) ...[
                    _LeaderboardCard(
                      entry: entry,
                      highlighted: entry.userId == currentUserId,
                    ),
                    const SizedBox(height: AppSizes.paddingM),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Leaderboard',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: AppSizes.paddingXS),
              Text(
                'Ranking berdasarkan XP dan total baca chapter',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LeaderboardCard extends StatelessWidget {
  final LeaderboardEntryModel entry;
  final bool highlighted;

  const _LeaderboardCard({required this.entry, required this.highlighted});

  @override
  Widget build(BuildContext context) {
    final accent = _rankAccent(entry.rank);

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: highlighted
            ? AppColors.primarySoft.withValues(alpha: 0.2)
            : AppColors.surface.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(AppSizes.radiusM),
        border: Border.all(
          color: highlighted
              ? AppColors.primary
              : accent.withValues(alpha: 0.8),
          width: entry.rank <= 3 || highlighted ? 1.2 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                width: 28,
                child: Text(
                  '#${entry.rank}',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: entry.rank <= 3 ? accent : AppColors.textPrimary,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 2),
              _Avatar(entry: entry, size: 46),
              const SizedBox(width: AppSizes.paddingS),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      _subtitle(entry),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.paddingS),
          Row(
            children: [
              Expanded(
                child: _InfoBadge(
                  icon: Icons.verified_outlined,
                  title: 'Badge',
                  value: entry.rankTitle,
                  color: accent,
                ),
              ),
              const SizedBox(width: AppSizes.paddingXS),
              Expanded(
                child: _InfoBadge(
                  icon: Icons.auto_awesome_outlined,
                  title: 'Level',
                  value: 'Lv ${entry.level}',
                  color: AppColors.secondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.paddingXS),
          Row(
            children: [
              Expanded(
                child: _InfoBadge(
                  icon: Icons.bolt_rounded,
                  title: 'XP',
                  value: '${entry.xp}',
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: AppSizes.paddingXS),
              Expanded(
                child: _InfoBadge(
                  icon: Icons.chrome_reader_mode_outlined,
                  title: 'Chapter',
                  value: '${entry.totalChaptersRead}',
                  color: AppColors.secondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoBadge extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final Color color;

  const _InfoBadge({
    required this.icon,
    required this.title,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 29,
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.paddingS),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt.withValues(alpha: 0.76),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: AppSizes.paddingXS),
          Expanded(
            child: RichText(
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              text: TextSpan(
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w700,
                  fontSize: 10.5,
                ),
                children: [
                  TextSpan(text: '$title: '),
                  TextSpan(
                    text: value,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  final LeaderboardEntryModel entry;
  final double size;

  const _Avatar({required this.entry, required this.size});

  @override
  Widget build(BuildContext context) {
    final initial = entry.name.trim().isEmpty
        ? 'R'
        : entry.name.trim().substring(0, 1).toUpperCase();

    if (entry.avatarUrl.trim().isEmpty) {
      return Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.surfaceAlt,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.border),
        ),
        child: Text(
          initial,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
        ),
      );
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.border),
      ),
      child: ClipOval(
        child: AppCachedImage(
          imageUrl: entry.avatarUrl,
          width: size,
          height: size,
          memCacheWidth: 180,
        ),
      ),
    );
  }
}

Color _rankAccent(int rank) {
  if (rank == 1) return const Color(0xFFB68D2D);
  if (rank == 2) return const Color(0xFF8B94A3);
  if (rank == 3) return const Color(0xFF9A6740);
  return AppColors.primary;
}

String _subtitle(LeaderboardEntryModel entry) {
  final username = entry.username.trim();
  if (username.isNotEmpty) return '@$username';
  return 'Lv ${entry.level} · ${entry.rankTitle}';
}

String _errorMessage(Object? error) {
  if (error is AuthException) return 'Login dulu untuk melihat ranking.';
  if (error is PostgrestException) {
    if (error.message.contains('get_leaderboard')) {
      return 'Jalankan supabase/sql/add_leaderboard_rpc.sql di Supabase SQL Editor.';
    }
    return error.message;
  }
  return 'Coba refresh beberapa saat lagi.';
}
