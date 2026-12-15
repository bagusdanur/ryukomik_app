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
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: FutureBuilder<List<LeaderboardEntryModel>>(
          future: futureLeaderboard,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const AppLoading(message: 'Memuat peringkat...');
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
                  AppSizes.pagePadding,
                  AppSizes.paddingM,
                  AppSizes.pagePadding,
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 4,
              height: 22,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(AppSizes.radiusPill),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              'Peringkat',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'Pembaca teraktif berdasarkan XP dan total chapter',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: AppColors.textMuted,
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
    final isTopThree = entry.rank <= 3;
    final accent = _rankAccent(entry.rank);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: highlighted ? AppColors.primarySoft : AppColors.surface,
        borderRadius: BorderRadius.circular(AppSizes.radiusL),
        border: Border.all(
          color: highlighted
              ? AppColors.primary.withValues(alpha: 0.7)
              : isTopThree
              ? accent.withValues(alpha: 0.45)
              : AppColors.border,
          width: isTopThree || highlighted ? 1.2 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isTopThree
                      ? accent.withValues(alpha: 0.16)
                      : AppColors.surfaceAlt,
                  borderRadius: BorderRadius.circular(AppSizes.radiusS + 2),
                ),
                child: Text(
                  '#${entry.rank}',
                  style: TextStyle(
                    color: isTopThree ? accent : AppColors.textSecondary,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              _Avatar(entry: entry, size: 44, ringColor: isTopThree ? accent : null),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            entry.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: isTopThree
                                ? accent.withValues(alpha: 0.16)
                                : AppColors.surfaceAlt,
                            borderRadius: BorderRadius.circular(
                              AppSizes.radiusPill,
                            ),
                          ),
                          child: Text(
                            'Lv ${entry.level}',
                            style: TextStyle(
                              color: isTopThree
                                  ? accent
                                  : AppColors.textSecondary,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _subtitle(entry),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.surfaceAlt.withValues(alpha: 0.72),
              borderRadius: BorderRadius.circular(AppSizes.radiusM),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _StatItem(
                    icon: Icons.verified_outlined,
                    label: entry.rankTitle,
                    color: isTopThree ? accent : AppColors.secondary,
                  ),
                ),
                const SizedBox(width: 8),
                _StatItem(
                  icon: Icons.bolt_rounded,
                  label: '${entry.xp} XP',
                  color: AppColors.primary,
                ),
                const SizedBox(width: 12),
                _StatItem(
                  icon: Icons.menu_book_rounded,
                  label: '${entry.totalChaptersRead} Ch',
                  color: AppColors.secondary,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _StatItem({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _Avatar extends StatelessWidget {
  final LeaderboardEntryModel entry;
  final double size;
  final Color? ringColor;

  const _Avatar({required this.entry, required this.size, this.ringColor});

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
          border: Border.all(
            color: ringColor?.withValues(alpha: 0.7) ?? AppColors.border,
            width: ringColor != null ? 1.5 : 1,
          ),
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
        border: Border.all(
          color: ringColor?.withValues(alpha: 0.7) ?? AppColors.border,
          width: ringColor != null ? 1.5 : 1,
        ),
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
  if (rank == 1) return AppColors.gold;
  if (rank == 2) return AppColors.silver;
  if (rank == 3) return AppColors.bronze;
  return AppColors.secondary;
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
