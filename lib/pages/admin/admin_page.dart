import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants/app_sizes.dart';
import '../../core/services/admin_service.dart';
import '../../core/services/bug_report_service.dart';
import '../../core/services/profile_service.dart';
import '../../core/theme/app_colors.dart';
import '../../models/admin_stats_model.dart';
import '../../models/admin_user_model.dart';
import '../../models/app_update_config_model.dart';
import '../../models/bug_report_model.dart';
import '../../models/profile_model.dart';
import 'widgets/app_management_panel.dart';

enum _AdminTab { overview, users, bugReports, premium, admins }

class AdminPage extends StatefulWidget {
  const AdminPage({super.key});

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  final AdminService adminService = const AdminService();
  final BugReportService bugReportService = const BugReportService();
  final ProfileService profileService = const ProfileService();
  final TextEditingController searchController = TextEditingController();
  Timer? searchDebounce;
  Timer? liveStatsTimer;
  DateTime? lastStatsUpdatedAt;

  ProfileModel? currentProfile;
  AdminStatsModel stats = AdminStatsModel.empty();
  AppUpdateConfigModel? appConfig;
  List<AdminUserModel> users = const [];
  List<BugReportModel> bugReports = const [];
  _AdminTab activeTab = _AdminTab.overview;
  String bugStatusFilter = 'all';
  bool loadingProfile = true;
  bool loadingData = false;
  bool savingAppConfig = false;
  bool searching = false;
  String? busyUserId;
  String? busyReportId;
  String? message;

  bool get isAdmin => currentProfile?.role == 'admin';

  @override
  void initState() {
    super.initState();
    _loadCurrentProfile();
  }

  @override
  void dispose() {
    searchDebounce?.cancel();
    liveStatsTimer?.cancel();
    searchController.dispose();
    super.dispose();
  }

  void _startLiveStatsPolling() {
    liveStatsTimer?.cancel();
    liveStatsTimer = Timer.periodic(const Duration(seconds: 20), (_) {
      if (!mounted || !isAdmin) return;
      _refreshStatsOnly();
    });
  }

  Future<void> _loadCurrentProfile() async {
    try {
      final profile = await profileService.ensureCurrentProfile();
      if (!mounted) return;
      setState(() {
        currentProfile = profile;
        loadingProfile = false;
      });
      if (profile?.role == 'admin') {
        _refreshDashboard();
        _startLiveStatsPolling();
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        loadingProfile = false;
        message = 'Admin profile gagal dimuat.';
      });
    }
  }

  Future<void> _refreshDashboard() async {
    if (!isAdmin) return;

    setState(() {
      loadingData = true;
      message = null;
    });

    try {
      final results = await Future.wait([
        adminService.getStats(),
        adminService.searchUsers(searchController.text),
        bugReportService.getAdminReports(status: bugStatusFilter),
        adminService.getAppConfig().catchError((_) => null),
      ]);
      if (!mounted) return;
      setState(() {
        stats = results[0] as AdminStatsModel;
        users = results[1] as List<AdminUserModel>;
        bugReports = results[2] as List<BugReportModel>;
        appConfig = results[3] as AppUpdateConfigModel?;
        lastStatsUpdatedAt = DateTime.now();
      });
    } on PostgrestException catch (error) {
      if (!mounted) return;
      setState(() {
        message = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        message = 'Dashboard admin gagal dimuat.';
      });
    } finally {
      if (mounted) {
        setState(() {
          loadingData = false;
        });
      }
    }
  }

  void _onSearchChanged(String value) {
    searchDebounce?.cancel();
    searchDebounce = Timer(const Duration(milliseconds: 350), _searchUsers);
  }

  Future<void> _searchUsers() async {
    if (!isAdmin) return;

    setState(() {
      searching = true;
      message = null;
    });

    try {
      final data = await adminService.searchUsers(searchController.text);
      if (!mounted) return;
      setState(() {
        users = data;
      });
    } on PostgrestException catch (error) {
      if (!mounted) return;
      setState(() {
        message = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        message = 'User gagal dimuat.';
      });
    } finally {
      if (mounted) {
        setState(() {
          searching = false;
        });
      }
    }
  }

  List<AdminUserModel> get visibleUsers {
    return switch (activeTab) {
      _AdminTab.premium => users.where((user) => user.isPremium).toList(),
      _AdminTab.admins => users.where((user) => user.role == 'admin').toList(),
      _ => users,
    };
  }

  Future<void> _loadBugReports() async {
    if (!isAdmin) return;

    setState(() {
      loadingData = true;
      message = null;
    });

    try {
      final data = await bugReportService.getAdminReports(
        status: bugStatusFilter,
      );
      if (!mounted) return;
      setState(() {
        bugReports = data;
      });
    } on PostgrestException catch (error) {
      if (!mounted) return;
      setState(() {
        message = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        message = 'Bug reports gagal dimuat.';
      });
    } finally {
      if (mounted) {
        setState(() {
          loadingData = false;
        });
      }
    }
  }

  Future<void> _updateBugStatus(BugReportModel report, String status) async {
    setState(() {
      busyReportId = report.id;
      message = null;
    });

    try {
      final updated = await bugReportService.updateStatus(
        reportId: report.id,
        status: status,
      );
      if (!mounted) return;
      setState(() {
        bugReports = [
          for (final item in bugReports) item.id == updated.id ? updated : item,
        ];
      });
      _showMessage('Bug report diubah ke ${_bugStatusLabel(status)}.');
    } on PostgrestException catch (error) {
      if (!mounted) return;
      _showMessage(error.message);
    } catch (_) {
      if (!mounted) return;
      _showMessage('Status bug report gagal diubah.');
    } finally {
      if (mounted) {
        setState(() {
          busyReportId = null;
        });
      }
    }
  }

  Future<void> _activate(AdminUserModel user, int days) async {
    await _updatePremium(
      user,
      () => adminService.activatePremium(userId: user.id, days: days),
      'Premium $days hari aktif.',
    );
  }

  Future<void> _activateLifetime(AdminUserModel user) async {
    await _updatePremium(
      user,
      () => adminService.activatePremium(
        userId: user.id,
        days: 30,
        lifetime: true,
      ),
      'Premium lifetime aktif.',
    );
  }

  Future<void> _revoke(AdminUserModel user) async {
    await _updatePremium(
      user,
      () => adminService.revokePremium(user.id),
      'Premium dicabut.',
    );
  }

  Future<void> _updatePremium(
    AdminUserModel user,
    Future<AdminUserModel> Function() action,
    String successMessage,
  ) async {
    setState(() {
      busyUserId = user.id;
      message = null;
    });

    try {
      final updated = await action();
      if (!mounted) return;
      setState(() {
        users = [
          for (final item in users) item.id == updated.id ? updated : item,
        ];
      });
      _showMessage(successMessage);
      _refreshStatsOnly();
    } on PostgrestException catch (error) {
      if (!mounted) return;
      _showMessage(error.message);
    } catch (_) {
      if (!mounted) return;
      _showMessage('Update premium gagal.');
    } finally {
      if (mounted) {
        setState(() {
          busyUserId = null;
        });
      }
    }
  }

  Future<void> _refreshStatsOnly() async {
    try {
      final data = await adminService.getStats();
      if (!mounted) return;
      setState(() {
        stats = data;
        lastStatsUpdatedAt = DateTime.now();
      });
    } catch (_) {
      // Stats refresh is secondary after a successful user action.
    }
  }

  @override
  Widget build(BuildContext context) {
    final showSearch =
        activeTab == _AdminTab.users ||
        activeTab == _AdminTab.premium ||
        activeTab == _AdminTab.admins;

    return Scaffold(
      backgroundColor: AppColors.background,
      bottomNavigationBar: loadingProfile || !isAdmin
          ? null
          : _AdminTabs(
              activeTab: activeTab,
              onChanged: (tab) {
                setState(() {
                  activeTab = tab;
                });
              },
            ),
      body: SafeArea(
        child: loadingProfile
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              )
            : !isAdmin
            ? const _AdminLocked()
            : RefreshIndicator(
                color: AppColors.primary,
                backgroundColor: AppColors.surface,
                onRefresh: _refreshDashboard,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(
                    AppSizes.paddingL,
                    AppSizes.paddingL,
                    AppSizes.paddingL,
                    96,
                  ),
                  children: [
                    _AdminHeader(
                      profile: currentProfile,
                      loading: loadingData,
                      lastUpdatedAt: lastStatsUpdatedAt,
                      onBack: () => Navigator.pop(context),
                      onRefresh: _refreshDashboard,
                    ),
                    const SizedBox(height: AppSizes.paddingL),
                    if (showSearch)
                      _SearchField(
                        controller: searchController,
                        searching: searching,
                        onChanged: _onSearchChanged,
                        onSubmitted: (_) => _searchUsers(),
                        onClear: () {
                          searchController.clear();
                          _searchUsers();
                        },
                      ),
                    if (message != null) ...[
                      const SizedBox(height: AppSizes.paddingM),
                      _StatusMessage(text: message!),
                    ],
                    if (showSearch) const SizedBox(height: AppSizes.paddingL),
                    _buildActiveTab(),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildActiveTab() {
    if (activeTab == _AdminTab.overview) {
      final bugStats = BugReportStatsModel.fromReports(bugReports);

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _LiveOnlineHeroCard(
            stats: stats,
            lastUpdatedAt: lastStatsUpdatedAt,
          ),
          const SizedBox(height: AppSizes.paddingM),
          _StatsGrid(stats: stats),
          const SizedBox(height: AppSizes.paddingL),
          _AppUpdateConfigCard(
            config: appConfig,
            saving: savingAppConfig,
            onEdit: _showEditAppConfigSheet,
          ),
          const SizedBox(height: AppSizes.paddingL),
          const AppManagementPanel(),
          const SizedBox(height: AppSizes.paddingXL),
          _SectionHeader(title: 'Laporan Bug', value: '${bugStats.total}'),
          const SizedBox(height: AppSizes.paddingM),
          _BugStatsGrid(stats: bugStats),
          const SizedBox(height: AppSizes.paddingXL),
          _SectionHeader(title: 'User Terbaru', value: '${users.length}'),
          const SizedBox(height: AppSizes.paddingM),
          _UsersList(
            users: users.take(8).toList(),
            busyUserId: busyUserId,
            onActivate30: _activate30,
            onActivate90: _activate90,
            onLifetime: _activateLifetime,
            onRevoke: _revoke,
          ),
        ],
      );
    }

    if (activeTab == _AdminTab.bugReports) {
      final bugStats = BugReportStatsModel.fromReports(bugReports);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeader(title: 'Bug Reports', value: '${bugStats.total}'),
          const SizedBox(height: AppSizes.paddingM),
          _BugStatsGrid(stats: bugStats),
          const SizedBox(height: AppSizes.paddingM),
          _BugStatusFilters(
            value: bugStatusFilter,
            onChanged: (value) {
              setState(() {
                bugStatusFilter = value;
              });
              _loadBugReports();
            },
          ),
          const SizedBox(height: AppSizes.paddingM),
          _BugReportsList(
            reports: bugReports,
            busyReportId: busyReportId,
            onStatusChanged: _updateBugStatus,
          ),
        ],
      );
    }

    final filteredUsers = visibleUsers;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(
          title: _tabTitle(activeTab),
          value: '${filteredUsers.length}',
        ),
        const SizedBox(height: AppSizes.paddingM),
        _UsersList(
          users: filteredUsers,
          busyUserId: busyUserId,
          onActivate30: _activate30,
          onActivate90: _activate90,
          onLifetime: _activateLifetime,
          onRevoke: _revoke,
        ),
      ],
    );
  }

  void _activate30(AdminUserModel user) => _activate(user, 30);

  void _activate90(AdminUserModel user) => _activate(user, 90);

  Future<void> _showEditAppConfigSheet() async {
    final current = appConfig;
    final minCtrl = TextEditingController(
      text: current?.minimumVersion ?? '1.0.3',
    );
    final latestCtrl = TextEditingController(
      text: current?.latestVersion ?? '1.0.3',
    );
    final urlCtrl = TextEditingController(
      text: current?.updateUrl ?? 'https://sites.google.com/view/ryukomik/download',
    );
    final msgCtrl = TextEditingController(
      text:
          current?.message ??
          'Versi Ryukomik yang kamu gunakan sudah tidak didukung. Silakan update untuk melanjutkan.',
    );

    final submitted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
          ),
          child: Container(
            padding: EdgeInsets.fromLTRB(
              AppSizes.pagePadding,
              AppSizes.paddingM,
              AppSizes.pagePadding,
              MediaQuery.paddingOf(sheetContext).bottom + AppSizes.paddingL,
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
                crossAxisAlignment: CrossAxisAlignment.stretch,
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
                        Icons.system_update_rounded,
                        color: AppColors.primary,
                        size: 20,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Atur Versi & Link Update APK',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'APK dengan versi di bawah Versi Minimum akan langsung terkunci ke halaman Update Dibutuhkan.',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: AppSizes.paddingL),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: minCtrl,
                          style: const TextStyle(color: AppColors.textPrimary),
                          decoration: const InputDecoration(
                            labelText: 'Versi Minimum',
                            hintText: '1.0.3',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: latestCtrl,
                          style: const TextStyle(color: AppColors.textPrimary),
                          decoration: const InputDecoration(
                            labelText: 'Versi Terbaru',
                            hintText: '1.0.3',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSizes.paddingM),
                  TextField(
                    controller: urlCtrl,
                    keyboardType: TextInputType.url,
                    style: const TextStyle(color: AppColors.textPrimary),
                    decoration: const InputDecoration(
                      labelText: 'Link Download / Update',
                      hintText: 'https://sites.google.com/view/ryukomik/download',
                    ),
                  ),
                  const SizedBox(height: AppSizes.paddingM),
                  TextField(
                    controller: msgCtrl,
                    minLines: 2,
                    maxLines: 4,
                    style: const TextStyle(color: AppColors.textPrimary),
                    decoration: const InputDecoration(
                      labelText: 'Pesan Update',
                    ),
                  ),
                  const SizedBox(height: AppSizes.paddingL),
                  SizedBox(
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () {
                        if (minCtrl.text.trim().isEmpty ||
                            latestCtrl.text.trim().isEmpty ||
                            urlCtrl.text.trim().isEmpty) {
                          return;
                        }
                        Navigator.pop(sheetContext, true);
                      },
                      child: const Text('Simpan Konfigurasi'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    final minVer = minCtrl.text.trim();
    final latestVer = latestCtrl.text.trim();
    final updateUrl = urlCtrl.text.trim();
    final updateMsg = msgCtrl.text.trim();
    minCtrl.dispose();
    latestCtrl.dispose();
    urlCtrl.dispose();
    msgCtrl.dispose();

    if (submitted != true || !mounted) return;

    setState(() {
      savingAppConfig = true;
    });

    try {
      final updated = await adminService.updateAppConfig(
        minimumVersion: minVer,
        latestVersion: latestVer,
        updateUrl: updateUrl,
        message: updateMsg,
      );
      if (!mounted) return;
      setState(() {
        appConfig = updated;
      });
      _showMessage(
        'Konfigurasi update disimpan (Min: ${updated.minimumVersion}).',
      );
    } on PostgrestException catch (error) {
      if (!mounted) return;
      final hint = error.message.contains('admin_update_app_config')
          ? 'Jalankan supabase/sql/add_admin_app_config_rpc.sql dulu di Supabase SQL Editor.'
          : error.message;
      _showMessage(hint);
    } catch (_) {
      if (!mounted) return;
      _showMessage('Konfigurasi update gagal disimpan.');
    } finally {
      if (mounted) {
        setState(() {
          savingAppConfig = false;
        });
      }
    }
  }

  void _showMessage(String value) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          value,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.surface,
        margin: const EdgeInsets.fromLTRB(
          AppSizes.paddingL,
          0,
          AppSizes.paddingL,
          56,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusM),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
    );
  }
}

class _AdminHeader extends StatelessWidget {
  final ProfileModel? profile;
  final bool loading;
  final DateTime? lastUpdatedAt;
  final VoidCallback onBack;
  final VoidCallback onRefresh;

  const _AdminHeader({
    required this.profile,
    required this.loading,
    required this.lastUpdatedAt,
    required this.onBack,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final name = _adminName(profile);
    final updatedText = lastUpdatedAt == null
        ? 'Memuat data live...'
        : 'Sync ${_formatClock(lastUpdatedAt!)} · Auto 20d';

    return Row(
      children: [
        _HeaderIconButton(
          tooltip: 'Kembali',
          icon: Icons.arrow_back_rounded,
          onPressed: onBack,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text(
                    'Admin Panel',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(AppSizes.radiusPill),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.55),
                      ),
                    ),
                    child: const Text(
                      'ADMIN',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                '$name · $updatedText',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        _HeaderIconButton(
          tooltip: 'Refresh',
          icon: Icons.refresh_rounded,
          onPressed: loading ? null : onRefresh,
          loading: loading,
        ),
      ],
    );
  }

  String _formatClock(DateTime time) {
    final h = time.hour.toString().padLeft(2, '0');
    final m = time.minute.toString().padLeft(2, '0');
    final s = time.second.toString().padLeft(2, '0');
    return '$h:$m:$s';
  }
}

class _HeaderIconButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool loading;

  const _HeaderIconButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(AppSizes.radiusM),
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppSizes.radiusM),
            border: Border.all(color: AppColors.border),
          ),
          child: Center(
            child: loading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.primary,
                    ),
                  )
                : Icon(icon, color: AppColors.textSecondary, size: 20),
          ),
        ),
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  final TextEditingController controller;
  final bool searching;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onClear;

  const _SearchField({
    required this.controller,
    required this.searching,
    required this.onChanged,
    required this.onSubmitted,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      textInputAction: TextInputAction.search,
      style: const TextStyle(
        color: AppColors.textPrimary,
        fontWeight: FontWeight.w800,
      ),
      decoration: InputDecoration(
        hintText: 'Cari email, username, atau nama',
        prefixIcon: const Icon(Icons.search_rounded),
        suffixIcon: searching
            ? const Padding(
                padding: EdgeInsets.all(14),
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.primary,
                  ),
                ),
              )
            : controller.text.isEmpty
            ? null
            : IconButton(
                onPressed: onClear,
                icon: const Icon(Icons.close_rounded),
              ),
      ),
    );
  }
}

class _AdminTabs extends StatelessWidget {
  final _AdminTab activeTab;
  final ValueChanged<_AdminTab> onChanged;

  const _AdminTabs({required this.activeTab, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 58,
          child: Row(
            children: [
              _TabButton(
                label: 'Ringkasan',
                icon: Icons.dashboard_outlined,
                activeIcon: Icons.dashboard_rounded,
                selected: activeTab == _AdminTab.overview,
                onTap: () => onChanged(_AdminTab.overview),
              ),
              _TabButton(
                label: 'User',
                icon: Icons.people_alt_outlined,
                activeIcon: Icons.people_alt_rounded,
                selected: activeTab == _AdminTab.users,
                onTap: () => onChanged(_AdminTab.users),
              ),
              _TabButton(
                label: 'Bug',
                icon: Icons.bug_report_outlined,
                activeIcon: Icons.bug_report_rounded,
                selected: activeTab == _AdminTab.bugReports,
                onTap: () => onChanged(_AdminTab.bugReports),
              ),
              _TabButton(
                label: 'Premium',
                icon: Icons.workspace_premium_outlined,
                activeIcon: Icons.workspace_premium_rounded,
                selected: activeTab == _AdminTab.premium,
                onTap: () => onChanged(_AdminTab.premium),
              ),
              _TabButton(
                label: 'Admin',
                icon: Icons.admin_panel_settings_outlined,
                activeIcon: Icons.admin_panel_settings_rounded,
                selected: activeTab == _AdminTab.admins,
                onTap: () => onChanged(_AdminTab.admins),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final bool selected;
  final VoidCallback onTap;

  const _TabButton({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: selected ? 20 : 0,
              height: 2,
              margin: const EdgeInsets.only(bottom: 6),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(AppSizes.radiusPill),
              ),
            ),
            Icon(
              selected ? activeIcon : icon,
              size: 21,
              color: selected ? AppColors.primary : AppColors.textMuted,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: selected ? AppColors.textPrimary : AppColors.textMuted,
                fontSize: 10.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LiveOnlineHeroCard extends StatelessWidget {
  final AdminStatsModel stats;
  final DateTime? lastUpdatedAt;

  const _LiveOnlineHeroCard({
    required this.stats,
    required this.lastUpdatedAt,
  });

  @override
  Widget build(BuildContext context) {
    final total = stats.totalUsers;
    final premiumRatio = total > 0
        ? (stats.premiumUsers / total).clamp(0.0, 1.0)
        : 0.0;
    final premiumPercent = (premiumRatio * 100).toStringAsFixed(0);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.success.withValues(alpha: 0.14),
            AppColors.surface,
            AppColors.surface,
          ],
        ),
        borderRadius: BorderRadius.circular(AppSizes.radiusL + 2),
        border: Border.all(
          color: AppColors.success.withValues(alpha: 0.38),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(AppSizes.radiusPill),
                  border: Border.all(
                    color: AppColors.success.withValues(alpha: 0.45),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: AppColors.success,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      'LIVE ONLINE APK',
                      style: TextStyle(
                        color: AppColors.success,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              const Text(
                'Aktif < 90 detik',
                style: TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _formatCount(stats.onlineUsers),
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 40,
                  height: 1,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -1,
                ),
              ),
              const SizedBox(width: 10),
              const Padding(
                padding: EdgeInsets.only(bottom: 5),
                child: Text(
                  'pengguna sedang membuka APK',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.background.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(AppSizes.radiusM),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _MiniMetric(
                    label: 'Total User',
                    value: _formatCount(stats.totalUsers),
                    color: AppColors.textPrimary,
                  ),
                ),
                Container(width: 1, height: 26, color: AppColors.border),
                Expanded(
                  child: _MiniMetric(
                    label: 'Aktif 7 Hari',
                    value: _formatCount(stats.activeRecentUsers),
                    color: AppColors.success,
                  ),
                ),
                Container(width: 1, height: 26, color: AppColors.border),
                Expanded(
                  child: _MiniMetric(
                    label: 'User Gratis',
                    value: _formatCount(stats.freeUsers),
                    color: AppColors.secondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Rasio User Premium',
                style: TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                '${_formatCount(stats.premiumUsers)} / ${_formatCount(total)} ($premiumPercent%)',
                style: const TextStyle(
                  color: AppColors.gold,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppSizes.radiusPill),
            child: LinearProgressIndicator(
              value: premiumRatio,
              minHeight: 5,
              backgroundColor: AppColors.surfaceElevated,
              valueColor: const AlwaysStoppedAnimation(AppColors.gold),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MiniMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: color,
            fontSize: 16,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: AppColors.textMuted,
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _AppUpdateConfigCard extends StatelessWidget {
  final AppUpdateConfigModel? config;
  final bool saving;
  final VoidCallback onEdit;

  const _AppUpdateConfigCard({
    required this.config,
    required this.saving,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final minVer = config?.minimumVersion ?? '-';
    final latestVer = config?.latestVersion ?? '-';
    final updateUrl = config?.updateUrl ?? '-';
    final updateMsg = config?.message ?? '-';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 3.5,
              height: 16,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(AppSizes.radiusPill),
              ),
            ),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'Update & Force Update APK',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: saving ? null : onEdit,
              icon: saving
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.primary,
                      ),
                    )
                  : const Icon(Icons.edit_rounded, size: 15),
              label: const Text(
                'Atur',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
              ),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppSizes.radiusL),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _ConfigPill(
                      label: 'Minimum',
                      value: minVer,
                      accent: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _ConfigPill(
                      label: 'Terbaru',
                      value: latestVer,
                      accent: AppColors.success,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Text(
                'LINK DOWNLOAD',
                style: TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                updateUrl,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'PESAN UPDATE',
                style: TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                updateMsg,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ConfigPill extends StatelessWidget {
  final String label;
  final String value;
  final Color accent;

  const _ConfigPill({
    required this.label,
    required this.value,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(AppSizes.radiusM),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
          const Spacer(),
          Text(
            value,
            style: TextStyle(
              color: accent,
              fontSize: 13,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatsGrid extends StatelessWidget {
  final AdminStatsModel stats;

  const _StatsGrid({required this.stats});

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      childAspectRatio: 1.55,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        _StatCard(
          icon: Icons.workspace_premium_rounded,
          title: 'User Premium',
          value: _formatCount(stats.premiumUsers),
          badge: 'Aktif',
          color: AppColors.gold,
        ),
        _StatCard(
          icon: Icons.all_inclusive_rounded,
          title: 'Premium Lifetime',
          value: _formatCount(stats.lifetimePremiumUsers),
          badge: 'Permanen',
          color: AppColors.secondary,
        ),
        _StatCard(
          icon: Icons.timer_outlined,
          title: 'Habis 7 Hari',
          value: _formatCount(stats.expiringSoonUsers),
          badge: 'Segera',
          color: AppColors.primary,
        ),
        _StatCard(
          icon: Icons.admin_panel_settings_outlined,
          title: 'Admin Aktif',
          value: _formatCount(stats.adminUsers),
          badge: 'Tim',
          color: AppColors.success,
        ),
      ],
    );
  }
}

class _BugStatsGrid extends StatelessWidget {
  final BugReportStatsModel stats;

  const _BugStatsGrid({required this.stats});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSizes.radiusL),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: _BugStatCard(
              label: 'Open',
              value: stats.open,
              color: AppColors.primary,
            ),
          ),
          Container(width: 1, height: 32, color: AppColors.border),
          Expanded(
            child: _BugStatCard(
              label: 'Proses',
              value: stats.inProgress,
              color: AppColors.gold,
            ),
          ),
          Container(width: 1, height: 32, color: AppColors.border),
          Expanded(
            child: _BugStatCard(
              label: 'Selesai',
              value: stats.resolved,
              color: AppColors.success,
            ),
          ),
          Container(width: 1, height: 32, color: AppColors.border),
          Expanded(
            child: _BugStatCard(
              label: 'Tutup',
              value: stats.closed,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _BugStatCard extends StatelessWidget {
  final String label;
  final int value;
  final Color color;

  const _BugStatCard({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          _formatCount(value),
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final String badge;
  final Color color;

  const _StatCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.badge,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSizes.radiusL),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(AppSizes.radiusS + 2),
                ),
                child: Icon(icon, color: color, size: 17),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppSizes.radiusPill),
                ),
                child: Text(
                  badge,
                  style: TextStyle(
                    color: color,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 21,
                  height: 1.05,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 11,
                  height: 1.1,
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

class _SectionHeader extends StatelessWidget {
  final String title;
  final String value;

  const _SectionHeader({required this.title, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 3.5,
          height: 16,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(AppSizes.radiusPill),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
          decoration: BoxDecoration(
            color: AppColors.surfaceAlt,
            borderRadius: BorderRadius.circular(AppSizes.radiusPill),
            border: Border.all(color: AppColors.border),
          ),
          child: Text(
            value,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}

class _UsersList extends StatelessWidget {
  final List<AdminUserModel> users;
  final String? busyUserId;
  final ValueChanged<AdminUserModel> onActivate30;
  final ValueChanged<AdminUserModel> onActivate90;
  final ValueChanged<AdminUserModel> onLifetime;
  final ValueChanged<AdminUserModel> onRevoke;

  const _UsersList({
    required this.users,
    required this.busyUserId,
    required this.onActivate30,
    required this.onActivate90,
    required this.onLifetime,
    required this.onRevoke,
  });

  @override
  Widget build(BuildContext context) {
    if (users.isEmpty) return const _EmptyUsers();

    return Column(
      children: [
        for (final user in users) ...[
          _AdminUserCard(
            user: user,
            busy: busyUserId == user.id,
            onActivate30: () => onActivate30(user),
            onActivate90: () => onActivate90(user),
            onLifetime: () => onLifetime(user),
            onRevoke: () => onRevoke(user),
          ),
          const SizedBox(height: AppSizes.paddingM),
        ],
      ],
    );
  }
}

class _BugStatusFilters extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;

  const _BugStatusFilters({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    const filters = [
      ('all', 'All'),
      ('open', 'Open'),
      ('in_progress', 'Progress'),
      ('resolved', 'Resolved'),
      ('closed', 'Closed'),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final item in filters)
            Padding(
              padding: const EdgeInsets.only(right: AppSizes.paddingS),
              child: ChoiceChip(
                selected: value == item.$1,
                onSelected: (_) => onChanged(item.$1),
                label: Text(item.$2),
                backgroundColor: AppColors.surface,
                selectedColor: AppColors.primarySoft,
                side: BorderSide(
                  color: value == item.$1
                      ? AppColors.primary
                      : AppColors.border,
                ),
                labelStyle: TextStyle(
                  color: value == item.$1
                      ? AppColors.primary
                      : AppColors.textSecondary,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _BugReportsList extends StatelessWidget {
  final List<BugReportModel> reports;
  final String? busyReportId;
  final void Function(BugReportModel report, String status) onStatusChanged;

  const _BugReportsList({
    required this.reports,
    required this.busyReportId,
    required this.onStatusChanged,
  });

  @override
  Widget build(BuildContext context) {
    if (reports.isEmpty) return const _EmptyBugReports();

    return Column(
      children: [
        for (final report in reports) ...[
          _AdminBugReportCard(
            report: report,
            busy: busyReportId == report.id,
            onStatusChanged: (status) => onStatusChanged(report, status),
          ),
          const SizedBox(height: AppSizes.paddingM),
        ],
      ],
    );
  }
}

class _AdminBugReportCard extends StatelessWidget {
  final BugReportModel report;
  final bool busy;
  final ValueChanged<String> onStatusChanged;

  const _AdminBugReportCard({
    required this.report,
    required this.busy,
    required this.onStatusChanged,
  });

  @override
  Widget build(BuildContext context) {
    final color = _bugStatusColor(report.status);

    return Container(
      padding: const EdgeInsets.all(AppSizes.paddingL),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppSizes.radiusXL),
        border: Border.all(color: color.withValues(alpha: 0.34)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  report.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Text(
                '#${_shortId(report.id)}',
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            _timeAgo(report.createdAt),
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSizes.paddingM),
          Wrap(
            spacing: AppSizes.paddingS,
            runSpacing: AppSizes.paddingS,
            children: [
              _BugPill(label: _bugStatusLabel(report.status), color: color),
              _BugPill(
                label: report.severity.toUpperCase(),
                color: AppColors.primary,
              ),
            ],
          ),
          const SizedBox(height: AppSizes.paddingL),
          Text(
            report.description,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w700,
              height: 1.45,
            ),
          ),
          const SizedBox(height: AppSizes.paddingL),
          Wrap(
            spacing: AppSizes.paddingS,
            runSpacing: AppSizes.paddingS,
            children: [
              if (report.deviceInfo.isNotEmpty)
                _BugInfoChip(
                  icon: Icons.phone_android_rounded,
                  text: report.deviceInfo,
                ),
              if (report.appVersion.isNotEmpty)
                _BugInfoChip(
                  icon: Icons.android_rounded,
                  text: report.appVersion,
                ),
            ],
          ),
          if (report.screenshotUrl.isNotEmpty) ...[
            const SizedBox(height: AppSizes.paddingL),
            _AdminScreenshotPreview(value: report.screenshotUrl),
          ],
          const SizedBox(height: AppSizes.paddingL),
          Wrap(
            spacing: AppSizes.paddingS,
            runSpacing: AppSizes.paddingS,
            children: [
              _BugActionChip(
                label: 'Open',
                busy: busy,
                selected: report.status == 'open',
                onTap: () => onStatusChanged('open'),
              ),
              _BugActionChip(
                label: 'Progress',
                busy: busy,
                selected: report.status == 'in_progress',
                onTap: () => onStatusChanged('in_progress'),
              ),
              _BugActionChip(
                label: 'Resolved',
                busy: busy,
                selected: report.status == 'resolved',
                onTap: () => onStatusChanged('resolved'),
              ),
              _BugActionChip(
                label: 'Closed',
                busy: busy,
                selected: report.status == 'closed',
                onTap: () => onStatusChanged('closed'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BugActionChip extends StatelessWidget {
  final String label;
  final bool busy;
  final bool selected;
  final VoidCallback onTap;

  const _BugActionChip({
    required this.label,
    required this.busy,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      label: Text(label),
      avatar: busy
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.primary,
              ),
            )
          : Icon(
              selected ? Icons.check_circle_rounded : Icons.circle_outlined,
              size: 17,
              color: selected ? AppColors.primary : AppColors.textMuted,
            ),
      onPressed: busy || selected ? null : onTap,
      backgroundColor: selected ? AppColors.primarySoft : AppColors.surfaceAlt,
      disabledColor: selected ? AppColors.primarySoft : AppColors.surfaceAlt,
      side: BorderSide(color: selected ? AppColors.primary : AppColors.border),
      labelStyle: TextStyle(
        color: selected ? AppColors.primary : AppColors.textSecondary,
        fontWeight: FontWeight.w900,
      ),
    );
  }
}

class _BugPill extends StatelessWidget {
  final String label;
  final Color color;

  const _BugPill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _BugInfoChip extends StatelessWidget {
  final IconData icon;
  final String text;

  const _BugInfoChip({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: AppColors.textSecondary, size: 17),
          const SizedBox(width: AppSizes.paddingS),
          Text(
            text,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminScreenshotPreview extends StatelessWidget {
  final String value;

  const _AdminScreenshotPreview({required this.value});

  @override
  Widget build(BuildContext context) {
    final target = _firstImageUrl(value);

    return InkWell(
      onTap: target == null ? null : () => _openExternalImage(target),
      borderRadius: BorderRadius.circular(AppSizes.radiusM),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSizes.paddingM,
          vertical: AppSizes.paddingM,
        ),
        decoration: BoxDecoration(
          color: AppColors.surfaceAlt,
          borderRadius: BorderRadius.circular(AppSizes.radiusM),
          border: Border.all(color: AppColors.border),
        ),
        child: const Row(
          children: [
            Icon(
              Icons.open_in_new_rounded,
              color: AppColors.textSecondary,
              size: 20,
            ),
            SizedBox(width: AppSizes.paddingS),
            Expanded(
              child: Text(
                'Buka screenshot di browser',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String? _firstImageUrl(String rawValue) {
    final urls = rawValue
        .split('|')
        .map((url) => url.trim())
        .where((url) => url.isNotEmpty)
        .toList(growable: false);

    return urls.isEmpty ? null : urls.first;
  }

  static Future<void> _openExternalImage(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

class _EmptyBugReports extends StatelessWidget {
  const _EmptyBugReports();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(top: AppSizes.paddingXL),
      child: Column(
        children: [
          Icon(Icons.bug_report_outlined, color: AppColors.textMuted, size: 44),
          SizedBox(height: AppSizes.paddingM),
          Text(
            'Tidak ada bug report ditemukan.',
            style: TextStyle(
              color: AppColors.textMuted,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminUserCard extends StatelessWidget {
  final AdminUserModel user;
  final bool busy;
  final VoidCallback onActivate30;
  final VoidCallback onActivate90;
  final VoidCallback onLifetime;
  final VoidCallback onRevoke;

  const _AdminUserCard({
    required this.user,
    required this.busy,
    required this.onActivate30,
    required this.onActivate90,
    required this.onLifetime,
    required this.onRevoke,
  });

  @override
  Widget build(BuildContext context) {
    final name = _displayName(user);

    return Container(
      padding: const EdgeInsets.all(AppSizes.paddingL),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSizes.radiusL),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _UserAvatar(user: user, name: name),
              const SizedBox(width: AppSizes.paddingM),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        if (user.role == 'admin') const _RolePill(),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _subtitle(user),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.paddingM),
          Row(
            children: [
              Expanded(child: _PremiumStatus(user: user)),
              const SizedBox(width: AppSizes.paddingM),
              Text(
                _updatedLabel(user.updatedAt),
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.paddingL),
          Wrap(
            spacing: AppSizes.paddingS,
            runSpacing: AppSizes.paddingS,
            children: [
              _AdminActionChip(
                label: '30 hari',
                icon: Icons.workspace_premium_outlined,
                busy: busy,
                onTap: onActivate30,
              ),
              _AdminActionChip(
                label: '90 hari',
                icon: Icons.calendar_month_outlined,
                busy: busy,
                onTap: onActivate90,
              ),
              _AdminActionChip(
                label: 'Lifetime',
                icon: Icons.all_inclusive_rounded,
                busy: busy,
                onTap: onLifetime,
              ),
              _AdminActionChip(
                label: 'Cabut',
                icon: Icons.block_rounded,
                busy: busy,
                danger: true,
                onTap: onRevoke,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _UserAvatar extends StatelessWidget {
  final AdminUserModel user;
  final String name;

  const _UserAvatar({required this.user, required this.name});

  @override
  Widget build(BuildContext context) {
    final avatarUrl = user.avatarUrl.trim();

    return CircleAvatar(
      radius: 24,
      backgroundColor: AppColors.surfaceAlt,
      backgroundImage: avatarUrl.isEmpty ? null : NetworkImage(avatarUrl),
      child: avatarUrl.isNotEmpty
          ? null
          : Text(
              _initial(name),
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w900,
              ),
            ),
    );
  }
}

class _RolePill extends StatelessWidget {
  const _RolePill();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.border),
      ),
      child: const Text(
        'Admin',
        style: TextStyle(
          color: AppColors.secondary,
          fontSize: 11,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _PremiumStatus extends StatelessWidget {
  final AdminUserModel user;

  const _PremiumStatus({required this.user});

  @override
  Widget build(BuildContext context) {
    final active = user.isPremium;

    return Row(
      children: [
        Icon(
          active ? Icons.verified_rounded : Icons.circle_outlined,
          color: active ? AppColors.primary : AppColors.textMuted,
          size: 18,
        ),
        const SizedBox(width: AppSizes.paddingS),
        Flexible(
          child: Text(
            active ? _premiumLabel(user) : 'Free',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: active ? AppColors.primary : AppColors.textMuted,
              fontSize: 13,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ],
    );
  }
}

class _AdminActionChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool busy;
  final bool danger;
  final VoidCallback onTap;

  const _AdminActionChip({
    required this.label,
    required this.icon,
    required this.busy,
    required this.onTap,
    this.danger = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = danger ? AppColors.textSecondary : AppColors.textPrimary;

    return ActionChip(
      avatar: busy
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.primary,
              ),
            )
          : Icon(icon, size: 18, color: color),
      label: Text(label),
      onPressed: busy ? null : onTap,
      backgroundColor: AppColors.surfaceAlt,
      disabledColor: AppColors.surfaceAlt,
      side: const BorderSide(color: AppColors.border),
      labelStyle: TextStyle(color: color, fontWeight: FontWeight.w900),
    );
  }
}

class _StatusMessage extends StatelessWidget {
  final String text;

  const _StatusMessage({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSizes.paddingM),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(AppSizes.radiusM),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: AppColors.textSecondary,
          fontWeight: FontWeight.w800,
          height: 1.35,
        ),
      ),
    );
  }
}

class _EmptyUsers extends StatelessWidget {
  const _EmptyUsers();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(top: AppSizes.paddingXL),
      child: Column(
        children: [
          Icon(
            Icons.manage_accounts_outlined,
            color: AppColors.textMuted,
            size: 44,
          ),
          SizedBox(height: AppSizes.paddingM),
          Text(
            'Tidak ada user ditemukan.',
            style: TextStyle(
              color: AppColors.textMuted,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminLocked extends StatelessWidget {
  const _AdminLocked();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSizes.paddingXL),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.admin_panel_settings_outlined,
            color: AppColors.textMuted,
            size: 64,
          ),
          const SizedBox(height: AppSizes.paddingL),
          const Text(
            'Khusus admin',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: AppSizes.paddingS),
          const Text(
            'Akun ini tidak punya akses untuk mengelola premium user.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textSecondary,
              height: 1.45,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSizes.paddingXL),
          FilledButton.icon(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back_rounded),
            label: const Text('Kembali'),
          ),
        ],
      ),
    );
  }
}

String _tabTitle(_AdminTab tab) {
  return switch (tab) {
    _AdminTab.users => 'All Users',
    _AdminTab.bugReports => 'Bug Reports',
    _AdminTab.premium => 'Premium Users',
    _AdminTab.admins => 'Admin Users',
    _AdminTab.overview => 'Overview',
  };
}

String _adminName(ProfileModel? profile) {
  final displayName = profile?.displayName.trim() ?? '';
  if (displayName.isNotEmpty) return displayName;

  final username = profile?.username.trim() ?? '';
  if (username.isNotEmpty) return username;

  final email = profile?.email.trim() ?? '';
  if (email.isNotEmpty) return email.split('@').first;

  return 'Ryu DEV';
}

String _formatCount(int value) {
  final raw = value.toString();
  final buffer = StringBuffer();

  for (var i = 0; i < raw.length; i++) {
    final remaining = raw.length - i;
    buffer.write(raw[i]);
    if (remaining > 1 && remaining % 3 == 1) {
      buffer.write('.');
    }
  }

  return buffer.toString();
}

String _displayName(AdminUserModel user) {
  if (user.displayName.isNotEmpty) return user.displayName;
  if (user.email.isNotEmpty) return user.email;
  return 'User';
}

String _subtitle(AdminUserModel user) {
  if (user.username.isNotEmpty) return '@${user.username}';
  if (user.email.isNotEmpty) return user.email;
  return user.id;
}

String _premiumLabel(AdminUserModel user) {
  final expiresAt = user.premiumExpiresAt;
  if (expiresAt == null) return 'Lifetime';
  final daysLeft = expiresAt.difference(DateTime.now()).inDays;
  if (daysLeft <= 0) return 'Hari ini';
  return '$daysLeft hari lagi';
}

String _updatedLabel(DateTime? value) {
  if (value == null) return 'No update';
  final diff = DateTime.now().difference(value);
  if (diff.inDays <= 0) return 'Hari ini';
  if (diff.inDays == 1) return '1 hari lalu';
  return '${diff.inDays} hari lalu';
}

Color _bugStatusColor(String status) {
  return switch (status) {
    'in_progress' => Colors.orange,
    'resolved' => Colors.blue,
    'closed' => Colors.grey,
    _ => Colors.green,
  };
}

String _bugStatusLabel(String status) {
  return switch (status) {
    'in_progress' => 'IN PROGRESS',
    'resolved' => 'RESOLVED',
    'closed' => 'CLOSED',
    _ => 'OPEN',
  };
}

String _shortId(String id) {
  if (id.length <= 5) return id.toUpperCase();
  return id.substring(0, 5).toUpperCase();
}

String _timeAgo(DateTime value) {
  final diff = DateTime.now().difference(value);
  if (diff.inMinutes < 1) return 'Baru saja';
  if (diff.inHours < 1) return '${diff.inMinutes} menit lalu';
  if (diff.inDays < 1) return '${diff.inHours} jam lalu';
  return '${diff.inDays} hari lalu';
}

String _initial(String name) {
  final value = name.trim();
  if (value.isEmpty) return 'U';
  return value.characters.first.toUpperCase();
}
