import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../core/constants/app_sizes.dart';
import '../../core/services/notification_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_empty_state.dart';
import '../../core/widgets/app_loading.dart';
import '../../core/widgets/app_error_state.dart';
import '../../models/app_notification_model.dart';
import '../detail/detail_page.dart';

class NotificationPage extends StatefulWidget {
  const NotificationPage({super.key});

  @override
  State<NotificationPage> createState() => _NotificationPageState();
}

class _NotificationPageState extends State<NotificationPage>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final TabController _tabController;
  List<AppNotificationModel> _notifications = [];
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tabController = TabController(length: 3, vsync: this);
    _loadNotifications();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadNotifications() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await NotificationService.instance.getNotifications();
      if (!mounted) return;
      setState(() {
        _notifications = data;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'Notifikasi gagal dimuat.';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_loading) _loadNotifications();
  }

  Future<void> _loadMore() async {
    final cursor = NotificationService.instance.nextCursor;
    if (cursor == null || _loadingMore) return;
    setState(() {
      _loadingMore = true;
    });
    try {
      final items = await NotificationService.instance.getNotifications(
        before: cursor,
      );
      if (mounted) {
        setState(() {
          final ids = _notifications.map((e) => e.id).toSet();
          _notifications.addAll(items.where((e) => !ids.contains(e.id)));
        });
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Notifikasi berikutnya gagal dimuat. Coba lagi.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _loadingMore = false;
        });
      }
    }
  }

  Future<void> _markAllAsRead() async {
    await NotificationService.instance.markAllAsRead();
    await _loadNotifications();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Semua notifikasi ditandai sudah dibaca'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _onNotificationTap(AppNotificationModel notif) async {
    if (!notif.isRead) {
      await NotificationService.instance.markAsRead(notif.id);
      _loadNotifications();
    }

    if (!mounted) return;

    if (notif.mangaSlug != null && notif.mangaSlug!.isNotEmpty) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) =>
              DetailPage(slug: notif.mangaSlug!, source: notif.mangaSource),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: const Text(
          'Notifikasi',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Tandai semua dibaca',
            icon: const Icon(
              Icons.done_all_rounded,
              color: AppColors.textSecondary,
            ),
            onPressed: _notifications.any((n) => !n.isRead)
                ? _markAllAsRead
                : null,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.primary,
          indicatorWeight: 3,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textMuted,
          labelStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
          tabs: const [
            Tab(text: 'Semua'),
            Tab(text: 'Update Komik'),
            Tab(text: 'Pengumuman'),
          ],
        ),
      ),
      body: _loading
          ? const AppLoading(message: 'Memuat notifikasi...')
          : _error != null
          ? AppErrorState(title: _error!, onRetry: _loadNotifications)
          : TabBarView(
              controller: _tabController,
              children: [
                _buildNotificationList(_notifications),
                _buildNotificationList(
                  _notifications
                      .where((n) => n.type == NotificationType.chapterUpdate)
                      .toList(),
                ),
                _buildNotificationList(
                  _notifications
                      .where(
                        (n) =>
                            n.type == NotificationType.announcement ||
                            n.type == NotificationType.system,
                      )
                      .toList(),
                ),
              ],
            ),
    );
  }

  Widget _buildNotificationList(List<AppNotificationModel> list) {
    if (list.isEmpty && NotificationService.instance.nextCursor == null) {
      return const AppEmptyState(
        title: 'Belum Ada Notifikasi',
        message:
            'Semua update komik dan pengumuman terbaru akan muncul di sini.',
        icon: Icons.notifications_none_rounded,
      );
    }

    return RefreshIndicator(
      color: AppColors.primary,
      backgroundColor: AppColors.surface,
      onRefresh: _loadNotifications,
      child: ListView.separated(
        padding: const EdgeInsets.all(AppSizes.paddingL),
        itemCount: list.length + 1,
        separatorBuilder: (_, _) => const SizedBox(height: AppSizes.paddingM),
        itemBuilder: (context, index) {
          if (index == list.length) {
            return Column(
              children: [
                if (NotificationService.instance.usingCache)
                  const Text(
                    'Menampilkan notifikasi tersimpan. Tarik untuk memperbarui.',
                  ),
                if (NotificationService.instance.nextCursor != null)
                  TextButton(
                    onPressed: _loadingMore ? null : _loadMore,
                    child: Text(_loadingMore ? 'Memuat...' : 'Muat berikutnya'),
                  ),
              ],
            );
          }
          final notif = list[index];
          return _NotificationCard(
            notification: notif,
            onTap: () => _onNotificationTap(notif),
          );
        },
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  final AppNotificationModel notification;
  final VoidCallback onTap;

  const _NotificationCard({required this.notification, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isUnread = !notification.isRead;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSizes.radiusL),
      child: Container(
        padding: const EdgeInsets.all(AppSizes.paddingM + 2),
        decoration: BoxDecoration(
          color: isUnread
              ? AppColors.surfaceAlt.withValues(alpha: 0.9)
              : AppColors.surface,
          borderRadius: BorderRadius.circular(AppSizes.radiusL),
          border: Border.all(
            color: isUnread
                ? AppColors.primary.withValues(alpha: 0.4)
                : AppColors.border,
            width: isUnread ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Thumbnail or Type Icon
            if (notification.mangaImage != null &&
                notification.mangaImage!.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(AppSizes.radiusM),
                child: CachedNetworkImage(
                  imageUrl: notification.mangaImage!,
                  width: 50,
                  height: 68,
                  fit: BoxFit.cover,
                  errorWidget: (_, _, _) => _buildTypeIcon(),
                ),
              )
            else
              _buildTypeIcon(),

            const SizedBox(width: AppSizes.paddingM),

            // Text Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          notification.title,
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: isUnread
                                ? FontWeight.w700
                                : FontWeight.w600,
                            fontSize: 14,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (isUnread) ...[
                        const SizedBox(width: 6),
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    notification.message,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                      height: 1.35,
                    ),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _formatTime(notification.createdAt),
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTypeIcon() {
    final (icon, bg, color) = switch (notification.type) {
      NotificationType.chapterUpdate => (
        Icons.auto_stories_rounded,
        AppColors.primarySoft,
        AppColors.primary,
      ),
      NotificationType.announcement => (
        Icons.campaign_rounded,
        Colors.amber.withValues(alpha: 0.2),
        Colors.amber,
      ),
      NotificationType.system => (
        Icons.notifications_active_rounded,
        Colors.blue.withValues(alpha: 0.2),
        Colors.lightBlueAccent,
      ),
    };

    return Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppSizes.radiusM),
      ),
      child: Icon(icon, color: color, size: 22),
    );
  }

  String _formatTime(DateTime dateTime) {
    final diff = DateTime.now().difference(dateTime);
    if (diff.inMinutes < 1) return 'Baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes} menit lalu';
    if (diff.inHours < 24) return '${diff.inHours} jam lalu';
    if (diff.inDays < 7) return '${diff.inDays} hari lalu';
    return '${dateTime.day}/${dateTime.month}/${dateTime.year}';
  }
}
