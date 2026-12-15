import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants/app_sizes.dart';
import '../../core/constants/manga_source.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/library_backup_service.dart';
import '../../core/services/profile_service.dart';
import '../../core/services/xp_service.dart';
import '../../core/storage/api_cache_storage.dart';
import '../../core/storage/backup_settings_storage.dart';
import '../../core/storage/reader_settings_storage.dart';
import '../../core/theme/app_colors.dart';
import '../../models/profile_model.dart';
import '../../models/user_stats_model.dart';
import '../admin/admin_page.dart';
import '../bug_report/bug_report_page.dart';
import '../premium/premium_page.dart';
import 'widgets/auto_scroll_speed_sheet.dart';
import 'widgets/edit_profile_sheet.dart';
import 'widgets/profile_hero.dart';
import 'widgets/profile_settings_row.dart';
import 'widgets/profile_settings_section.dart';
import 'widgets/profile_status_message.dart';
import 'widgets/profile_switch_row.dart';

final _aboutUrl = Uri.parse('https://sites.google.com/view/ryukomik/about');
final _helpUrl = Uri.parse('https://sites.google.com/view/ryukomik/help');
final _privacyPolicyUrl = Uri.parse(
  'https://sites.google.com/view/ryukomik/privacy-policy',
);
final _termsOfServiceUrl = Uri.parse(
  'https://sites.google.com/view/ryukomik/terms-of-service',
);

class ProfilePage extends StatefulWidget {
  final MangaSource source;
  final ValueChanged<MangaSource>? onSourceChanged;

  const ProfilePage({
    super.key,
    this.source = MangaSource.defaultSource,
    this.onSourceChanged,
  });

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final AuthService authService = const AuthService();
  final LibraryBackupService backupService = const LibraryBackupService();
  final ProfileService profileService = const ProfileService();
  final XpService xpService = const XpService();
  StreamSubscription<AuthState>? authSubscription;
  User? user;
  ProfileModel? profile;
  UserStatsModel? userStats;
  bool autoBackup = true;
  bool continuousMode = true;
  bool highQuality = true;
  double autoScrollSpeed = 1.0;
  int cacheBytes = 0;
  bool authLoading = false;
  bool clearingCache = false;
  bool syncingBackup = false;
  bool backupSettingsLoaded = false;
  Duration autoBackupInterval = BackupSettingsStorage.defaultAutoBackupInterval;
  DateTime? lastAutoBackupAt;
  String? authMessage;

  @override
  void initState() {
    super.initState();
    user = authService.currentUser;
    unawaited(_bootstrapProfilePage());
    authSubscription = authService.authStateChanges.listen((data) {
      if (!mounted) return;
      setState(() {
        user = data.session?.user;
        profile = null;
        userStats = null;
        authMessage = null;
      });
      unawaited(_loadProfile());
      unawaited(_loadUserStats());
      unawaited(_runAutoBackupIfDue());
    });
  }

  Future<void> _bootstrapProfilePage() async {
    await Future.wait([
      _loadReaderSettings(),
      _loadBackupSettings(),
      _loadProfile(),
    ]);

    Future<void>.delayed(const Duration(milliseconds: 650), () {
      if (!mounted) return;
      unawaited(_updateCacheSize());
      unawaited(_runAutoBackupIfDue());
    });
  }

  Future<void> _loadProfile() async {
    if (authService.currentUser == null) return;

    try {
      final data = await profileService.ensureCurrentProfile();
      if (!mounted) return;
      setState(() {
        profile = data;
      });
      unawaited(_loadUserStats());
      Future<void>.delayed(const Duration(milliseconds: 650), () {
        if (!mounted) return;
        unawaited(_runAutoBackupIfDue());
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        authMessage = 'Profile gagal dimuat.';
      });
    }
  }

  Future<void> _loadUserStats() async {
    if (authService.currentUser == null) return;

    try {
      final stats = await xpService.getCurrentUserStats();
      if (!mounted) return;
      setState(() {
        userStats = stats;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        userStats = null;
      });
    }
  }

  Future<void> _loadReaderSettings() async {
    final settings = await ReaderSettingsStorage.getSettings();
    if (!mounted) return;

    setState(() {
      continuousMode = settings.continuousMode;
      highQuality = settings.highQuality;
      autoScrollSpeed = settings.autoScrollSpeed;
    });
  }

  Future<void> _loadBackupSettings() async {
    final enabled = await BackupSettingsStorage.getAutoBackupEnabled();
    final interval = await BackupSettingsStorage.getAutoBackupInterval();
    final lastBackupAt = await BackupSettingsStorage.getLastAutoBackupAt();
    if (!mounted) return;

    setState(() {
      autoBackup = enabled;
      autoBackupInterval = interval;
      backupSettingsLoaded = true;
      lastAutoBackupAt = lastBackupAt;
    });

    Future<void>.delayed(const Duration(milliseconds: 650), () {
      if (!mounted) return;
      unawaited(_runAutoBackupIfDue());
    });
  }

  @override
  void dispose() {
    authSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = user;
    final signedIn = currentUser != null;
    final premiumActive = profile?.isPremium ?? false;
    final name = _profileName(currentUser, profile);
    final avatarUrl = _profileAvatarUrl(currentUser, profile);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSizes.pagePadding,
            AppSizes.paddingM,
            AppSizes.pagePadding,
            AppSizes.paddingXL,
          ),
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
                  'Profil',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
              ],
            ),
            const SizedBox(height: AppSizes.paddingM),
            ProfileHero(
              name: name,
              subtitle: _profileUsername(profile),
              avatarUrl: avatarUrl,
              initial: _initial(name),
            ),
            const SizedBox(height: AppSizes.paddingL + 4),
            ProfileSettingsSection(
              title: 'Account',
              children: [
                if (!signedIn)
                  ProfileSettingsRow(
                    icon: Icons.login_rounded,
                    title: 'Masuk dengan Google',
                    value: authLoading ? 'Membuka...' : null,
                    onTap: authLoading ? null : _signInWithGoogle,
                  )
                else ...[
                  ProfileSettingsRow(
                    icon: Icons.edit_rounded,
                    title: 'Edit Profile',
                    onTap: _showEditProfileSheet,
                  ),
                  ProfileSettingsRow(
                    icon: Icons.workspace_premium_outlined,
                    title: 'Premium',
                    value: _premiumLabel(profile),
                    onTap: _openPremiumPage,
                  ),
                  if (profile?.role == 'admin')
                    ProfileSettingsRow(
                      icon: Icons.admin_panel_settings_outlined,
                      title: 'Admin Panel',
                      value: 'Admin',
                      onTap: _openAdminPage,
                    ),
                ],
              ],
            ),
            ProfileSettingsSection(
              title: 'Reading & Experience',
              children: [
                ProfileSettingsRow(
                  icon: Icons.tune_rounded,
                  title: 'Auto Scroll',
                  value: speedLabel(autoScrollSpeed),
                  onTap: _showAutoScrollSheet,
                ),
                ProfileSettingsRow(
                  icon: Icons.travel_explore_rounded,
                  title: 'Source',
                  value: widget.source.label,
                  vip: !premiumActive,
                  onTap: _showSourceSheet,
                ),
                ProfileSettingsRow(
                  icon: Icons.chrome_reader_mode_outlined,
                  title: 'Reading Mode',
                  value: continuousMode ? 'Scroll' : 'Page',
                  onTap: _toggleReadingMode,
                ),
                ProfileSettingsRow(
                  icon: Icons.high_quality_outlined,
                  title: 'Quality',
                  value: highQuality ? 'High' : 'Low',
                  onTap: _toggleQuality,
                ),
              ],
            ),
            if (signedIn)
              ProfileSettingsSection(
                title: 'Reader Stats',
                children: [
                  ProfileSettingsRow(
                    icon: Icons.military_tech_outlined,
                    title: 'Level',
                    value: _levelLabel(userStats),
                    onTap: () => _showMessage(_xpProgressLabel(userStats)),
                  ),
                  ProfileSettingsRow(
                    icon: Icons.auto_awesome_rounded,
                    title: 'XP',
                    value: _xpLabel(userStats),
                    onTap: () => _showMessage(_xpProgressLabel(userStats)),
                  ),
                  ProfileSettingsRow(
                    icon: Icons.menu_book_outlined,
                    title: 'Chapters Read',
                    value: _chaptersReadLabel(userStats),
                  ),
                ],
              ),
            if (signedIn)
              ProfileSettingsSection(
                title: 'Backup & Storage',
                children: [
                  ProfileSwitchRow(
                    icon: Icons.cloud_sync_outlined,
                    title: 'Auto Backup',
                    subtitle: premiumActive
                        ? _autoBackupSubtitle()
                        : 'Khusus Premium',
                    value: premiumActive && autoBackup,
                    locked: !premiumActive,
                    onChanged: _setAutoBackup,
                  ),
                  ProfileSettingsRow(
                    icon: Icons.calendar_month_outlined,
                    title: 'Backup Interval',
                    value: premiumActive
                        ? _autoBackupIntervalLabel(autoBackupInterval)
                        : 'Premium',
                    vip: !premiumActive,
                    onTap: _showAutoBackupIntervalSheet,
                  ),
                  ProfileSettingsRow(
                    icon: Icons.upload_rounded,
                    title: 'Create Backup',
                    value: syncingBackup ? 'Syncing' : 'Cloud',
                    onTap: !syncingBackup ? _createBackup : null,
                  ),
                  ProfileSettingsRow(
                    icon: Icons.download_rounded,
                    title: 'Restore Backup',
                    value: syncingBackup ? 'Syncing' : 'Cloud',
                    onTap: !syncingBackup ? _restoreBackup : null,
                  ),
                  ProfileSettingsRow(
                    icon: Icons.cleaning_services_outlined,
                    title: 'Clear Cache',
                    value: clearingCache ? 'Cleaning' : _cacheSizeLabel(),
                    onTap: clearingCache ? null : _clearCache,
                  ),
                ],
              ),
            ProfileSettingsSection(
              title: 'Report & Feedback',
              children: [
                ProfileSettingsRow(
                  icon: Icons.bug_report_outlined,
                  title: 'Bug Reports',
                  onTap: _openBugReportPage,
                ),
              ],
            ),
            ProfileSettingsSection(
              title: 'Support & Info',
              children: [
                ProfileSettingsRow(
                  icon: Icons.volunteer_activism_outlined,
                  title: 'Donate',
                  onTap: () => _showMessage('Donate belum tersedia.'),
                ),
                ProfileSettingsRow(
                  icon: Icons.info_outline_rounded,
                  title: 'About',
                  onTap: () => _openExternalInfoPage(_aboutUrl),
                ),
                ProfileSettingsRow(
                  icon: Icons.help_outline_rounded,
                  title: 'Help',
                  onTap: () => _openExternalInfoPage(_helpUrl),
                ),
                ProfileSettingsRow(
                  icon: Icons.privacy_tip_outlined,
                  title: 'Privacy Policy',
                  onTap: () => _openExternalInfoPage(_privacyPolicyUrl),
                ),
                ProfileSettingsRow(
                  icon: Icons.gpp_maybe_outlined,
                  title: 'Terms of Service',
                  onTap: () => _openExternalInfoPage(_termsOfServiceUrl),
                ),
              ],
            ),
            const SizedBox(height: AppSizes.paddingM),
            if (authMessage != null) ...[
              ProfileStatusMessage(text: authMessage!),
              const SizedBox(height: AppSizes.paddingM),
            ],
            if (signedIn) ...[
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppSizes.radiusL),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.35),
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: ProfileSettingsRow(
                  icon: Icons.logout_rounded,
                  title: 'Keluar Akun',
                  value: authLoading ? 'Memproses...' : null,
                  onTap: authLoading ? null : _signOut,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _signInWithGoogle() async {
    if (authLoading) return;

    setState(() {
      authLoading = true;
      authMessage = null;
    });

    try {
      final opened = await authService.signInWithGoogle();
      if (!mounted) return;
      if (!opened) {
        setState(() {
          authMessage = 'Google login gagal dibuka. Coba lagi sebentar.';
        });
      }
    } on AuthException catch (error) {
      if (!mounted) return;
      setState(() {
        authMessage = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        authMessage = 'Google login gagal. Coba lagi sebentar.';
      });
    } finally {
      if (mounted) {
        setState(() {
          authLoading = false;
        });
      }
    }
  }

  Future<void> _signOut() async {
    if (authLoading) return;

    final confirmed = await _showLogoutConfirmation();
    if (confirmed != true || !mounted) return;

    setState(() {
      authLoading = true;
      authMessage = null;
    });

    try {
      await authService.signOut();
      if (!mounted) return;
      setState(() {
        user = null;
        profile = null;
        userStats = null;
      });
      _showMessage('Logout berhasil.');
    } catch (_) {
      if (!mounted) return;
      setState(() {
        authMessage = 'Logout gagal. Coba lagi sebentar.';
      });
    } finally {
      if (mounted) {
        setState(() {
          authLoading = false;
        });
      }
    }
  }

  Future<bool?> _showLogoutConfirmation() {
    return showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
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
            crossAxisAlignment: CrossAxisAlignment.stretch,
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
              const Text(
                'Logout dari Ryukomik?',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: AppSizes.paddingS),
              const Text(
                'Kamu perlu login lagi untuk sinkronisasi profile dan data cloud.',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  height: 1.45,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSizes.paddingXL),
              FilledButton.icon(
                onPressed: () => Navigator.pop(context, true),
                icon: const Icon(Icons.logout_rounded),
                label: const Text('Logout'),
              ),
              const SizedBox(height: AppSizes.paddingS),
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Batal'),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _setAutoBackup(bool value) async {
    if (!_hasPremiumAccess('Auto backup')) return;

    setState(() {
      autoBackup = value;
    });

    await BackupSettingsStorage.setAutoBackupEnabled(value);
    if (!mounted) return;

    if (!value) {
      _showMessage('Auto backup dimatikan.');
      return;
    }

    _showMessage('Auto backup aktif.');
    await _runAutoBackupIfDue(force: true, silent: false);
  }

  Future<void> _setAutoBackupInterval(Duration value) async {
    if (!_hasPremiumAccess('Backup interval')) return;

    setState(() {
      autoBackupInterval = value;
    });

    await BackupSettingsStorage.setAutoBackupInterval(value);
    if (!mounted) return;

    _showMessage('Backup interval: ${_autoBackupIntervalLabel(value)}.');
    await _runAutoBackupIfDue(silent: false);
  }

  Future<void> _runAutoBackupIfDue({
    bool force = false,
    bool silent = true,
  }) async {
    if (!mounted ||
        syncingBackup ||
        !backupSettingsLoaded ||
        !autoBackup ||
        profile?.isPremium != true ||
        authService.currentUser == null) {
      return;
    }

    final isDue = force || await BackupSettingsStorage.isAutoBackupDue();
    if (!mounted || !isDue) return;

    setState(() {
      syncingBackup = true;
    });

    try {
      final result = await backupService.createBackup();
      final backupAt = DateTime.now();
      await BackupSettingsStorage.setLastAutoBackupAt(backupAt);
      if (!mounted) return;

      setState(() {
        lastAutoBackupAt = backupAt;
      });

      if (!silent) {
        _showMessage(
          'Auto backup selesai: ${result.bookmarkCount} bookmark, ${result.historyCount} riwayat.',
        );
      }
    } on PostgrestException catch (error) {
      if (!mounted || silent) return;
      _showMessage(error.message);
    } on AuthException catch (error) {
      if (!mounted || silent) return;
      _showMessage(error.message);
    } catch (_) {
      if (!mounted || silent) return;
      _showMessage('Auto backup gagal.');
    } finally {
      if (mounted) {
        setState(() {
          syncingBackup = false;
        });
      }
    }
  }

  Future<void> _toggleReadingMode() async {
    final nextValue = !continuousMode;
    setState(() {
      continuousMode = nextValue;
    });
    await ReaderSettingsStorage.setContinuousMode(nextValue);
  }

  Future<void> _toggleQuality() async {
    final nextValue = !highQuality;
    setState(() {
      highQuality = nextValue;
    });
    await ReaderSettingsStorage.setHighQuality(nextValue);
  }

  Future<void> _setAutoScrollSpeed(double value) async {
    setState(() {
      autoScrollSpeed = value;
    });
    await ReaderSettingsStorage.setAutoScrollSpeed(value);
  }

  Future<void> _openPremiumPage() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const PremiumPage()),
    );
    if (!mounted) return;
    _loadProfile();
  }

  Future<void> _openAdminPage() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AdminPage()),
    );
    if (!mounted) return;
    _loadProfile();
  }

  Future<void> _openBugReportPage() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const BugReportPage()),
    );
  }

  Future<void> _openExternalInfoPage(Uri url) async {
    final opened = await launchUrl(url, mode: LaunchMode.externalApplication);
    if (!mounted || opened) return;
    _showMessage('Halaman belum bisa dibuka.');
  }

  Future<void> _showEditProfileSheet() async {
    final result = await showModalBottomSheet<EditProfileResult>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => EditProfileSheet(profile: profile),
    );

    if (result == null || !mounted) return;

    try {
      final username = result.username.trim().toLowerCase();
      final available = await profileService.isUsernameAvailable(username);
      if (!available) {
        if (!mounted) return;
        _showMessage('Username sudah dipakai.');
        return;
      }

      final updated = await profileService.updateCurrentProfile(
        displayName: result.displayName,
        username: username,
      );
      if (!mounted) return;
      setState(() {
        profile = updated;
      });
      _showMessage('Profile sudah disimpan.');
    } on PostgrestException catch (error) {
      if (!mounted) return;
      _showMessage(error.message);
    } on AuthException catch (error) {
      if (!mounted) return;
      _showMessage(error.message);
    } catch (_) {
      if (!mounted) return;
      _showMessage('Profile gagal disimpan.');
    }
  }

  Future<void> _createBackup() async {
    setState(() {
      syncingBackup = true;
    });

    try {
      final result = await backupService.createBackup();
      final backupAt = DateTime.now();
      await BackupSettingsStorage.setLastAutoBackupAt(backupAt);
      if (!mounted) return;
      setState(() {
        lastAutoBackupAt = backupAt;
      });
      _showMessage(
        'Backup selesai: ${result.bookmarkCount} bookmark, ${result.historyCount} riwayat.',
      );
    } on PostgrestException catch (error) {
      if (!mounted) return;
      _showMessage(error.message);
    } on AuthException catch (error) {
      if (!mounted) return;
      _showMessage(error.message);
    } catch (_) {
      if (!mounted) return;
      _showMessage('Backup gagal.');
    } finally {
      if (mounted) {
        setState(() {
          syncingBackup = false;
        });
      }
    }
  }

  Future<void> _restoreBackup() async {
    setState(() {
      syncingBackup = true;
    });

    try {
      final result = await backupService.restoreBackup();
      if (!mounted) return;
      _showMessage(
        'Pemulihan selesai: ${result.bookmarkCount} bookmark, ${result.historyCount} riwayat.',
      );
    } on PostgrestException catch (error) {
      if (!mounted) return;
      _showMessage(error.message);
    } on AuthException catch (error) {
      if (!mounted) return;
      _showMessage(error.message);
    } catch (_) {
      if (!mounted) return;
      _showMessage('Pemulihan gagal.');
    } finally {
      if (mounted) {
        setState(() {
          syncingBackup = false;
        });
      }
    }
  }

  Future<void> _updateCacheSize() async {
    final imageCacheBytes =
        PaintingBinding.instance.imageCache.currentSizeBytes;
    if (!mounted) return;
    setState(() {
      cacheBytes = ApiCacheStorage.sizeBytes() + imageCacheBytes;
    });
  }

  String _cacheSizeLabel() {
    return _formatBytes(cacheBytes);
  }

  String _autoBackupSubtitle() {
    if (!autoBackup) return 'Off';
    final lastBackupAt = lastAutoBackupAt;
    if (lastBackupAt == null) return 'On - belum pernah backup';
    return 'On - last ${_formatShortDateTime(lastBackupAt)}';
  }

  void _showAutoBackupIntervalSheet() {
    if (!_hasPremiumAccess('Backup interval')) return;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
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
            crossAxisAlignment: CrossAxisAlignment.stretch,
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
              const Text(
                'Backup Interval',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: AppSizes.paddingM),
              for (final interval in BackupSettingsStorage.autoBackupIntervals)
                InkWell(
                  onTap: () {
                    Navigator.pop(context);
                    _setAutoBackupInterval(interval);
                  },
                  borderRadius: BorderRadius.circular(AppSizes.radiusM),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSizes.paddingXS,
                      vertical: AppSizes.paddingM,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _autoBackupIntervalLabel(interval),
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        if (interval == autoBackupInterval)
                          const Icon(
                            Icons.check_rounded,
                            color: AppColors.primary,
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _clearCache() async {
    if (clearingCache) return;

    final confirmed = await _showClearCacheConfirmation();
    if (confirmed != true || !mounted) return;

    setState(() {
      clearingCache = true;
    });

    try {
      final clearedApiItems = await ApiCacheStorage.clear();
      PaintingBinding.instance.imageCache.clear();
      PaintingBinding.instance.imageCache.clearLiveImages();

      if (!mounted) return;
      _updateCacheSize();
      _showMessage(
        clearedApiItems > 0 ? 'Cache sudah dihapus.' : 'Cache sudah kosong.',
      );
    } catch (_) {
      if (!mounted) return;
      _showMessage('Clear cache gagal. Coba lagi sebentar.');
    } finally {
      if (mounted) {
        setState(() {
          clearingCache = false;
        });
      }
    }
  }

  Future<bool?> _showClearCacheConfirmation() {
    return showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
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
            crossAxisAlignment: CrossAxisAlignment.stretch,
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
              const Text(
                'Hapus Cache?',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: AppSizes.paddingS),
              Text(
                'Cache saat ini ${_cacheSizeLabel()}. Data sementara dan gambar yang tersimpan akan dibersihkan.',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: AppSizes.paddingXL),
              FilledButton.icon(
                onPressed: () => Navigator.pop(context, true),
                icon: const Icon(Icons.cleaning_services_outlined),
                label: const Text('Hapus Cache'),
              ),
              const SizedBox(height: AppSizes.paddingS),
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Batal'),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showAutoScrollSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => AutoScrollSpeedSheet(
        speed: autoScrollSpeed,
        onChanged: _setAutoScrollSpeed,
      ),
    );
  }

  void _showSourceSheet() {
    if (authService.currentUser == null) {
      _showMessage('Login dulu untuk ganti source.');
      return;
    }

    if (!_hasPremiumAccess('Source')) return;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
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
            crossAxisAlignment: CrossAxisAlignment.stretch,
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
              const Text(
                'Pilih Source',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: AppSizes.paddingM),
              for (final source in MangaSource.values)
                InkWell(
                  onTap: () {
                    Navigator.pop(context);
                    widget.onSourceChanged?.call(source);
                    _showMessage('Source aktif: ${source.label}.');
                  },
                  borderRadius: BorderRadius.circular(AppSizes.radiusM),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSizes.paddingXS,
                      vertical: AppSizes.paddingM,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          source == widget.source
                              ? Icons.radio_button_checked_rounded
                              : Icons.radio_button_off_rounded,
                          color: source == widget.source
                              ? AppColors.primary
                              : AppColors.textMuted,
                        ),
                        const SizedBox(width: AppSizes.paddingM),
                        Expanded(
                          child: Text(
                            source.label,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        if (source == MangaSource.sekte ||
                            source == MangaSource.doujindesu)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primarySoft,
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: const Text(
                              '18+',
                              style: TextStyle(
                                color: AppColors.primary,
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.surface,
        elevation: 10,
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

  bool _hasPremiumAccess(String featureName) {
    if (profile?.isPremium == true) return true;

    _showMessage('$featureName khusus Premium.');
    _openPremiumPage();
    return false;
  }
}

String _displayName(User user) {
  final metadata = user.userMetadata ?? {};
  final name =
      metadata['name'] ?? metadata['full_name'] ?? metadata['username'];
  final normalized = name?.toString().trim();
  if (normalized != null && normalized.isNotEmpty) return normalized;
  return user.email?.split('@').first ?? 'User';
}

String? _avatarUrl(User? user) {
  final metadata = user?.userMetadata ?? {};
  final url = metadata['avatar_url'] ?? metadata['picture'];
  final normalized = url?.toString().trim();
  return normalized == null || normalized.isEmpty ? null : normalized;
}

String _profileName(User? user, ProfileModel? profile) {
  final profileName = profile?.displayName.trim();
  if (profileName != null && profileName.isNotEmpty) return profileName;
  if (user == null) return 'Guest';
  return _displayName(user);
}

String? _profileAvatarUrl(User? user, ProfileModel? profile) {
  final profileAvatarUrl = profile?.avatarUrl.trim();
  if (profileAvatarUrl != null && profileAvatarUrl.isNotEmpty) {
    return profileAvatarUrl;
  }
  return _avatarUrl(user);
}

String? _profileUsername(ProfileModel? profile) {
  final username = profile?.username.trim();
  if (username == null || username.isEmpty) return null;
  return '@$username';
}

String _premiumLabel(ProfileModel? profile) {
  if (profile == null) return 'Loading';
  if (profile.isPremium) {
    final expiresAt = profile.premiumExpiresAt;
    if (expiresAt == null) return 'Lifetime';

    final now = DateTime.now();
    final daysLeft = expiresAt.difference(now).inDays;
    if (daysLeft <= 0) return 'Hari ini';
    return '$daysLeft hari lagi';
  }
  return 'Free';
}

String _levelLabel(UserStatsModel? stats) {
  if (stats == null) return 'Loading';
  return 'Lv ${stats.level} ${stats.rankTitle}';
}

String _xpLabel(UserStatsModel? stats) {
  if (stats == null) return 'Loading';
  return '${stats.xp} XP';
}

String _chaptersReadLabel(UserStatsModel? stats) {
  if (stats == null) return 'Loading';
  return '${stats.totalChaptersRead}';
}

String _xpProgressLabel(UserStatsModel? stats) {
  if (stats == null) return 'Stats sedang dimuat.';
  return '${stats.currentLevelXp}/${stats.nextLevelXp} XP menuju level berikutnya.';
}

String _initial(String name) {
  final source = name.trim();
  if (source.isEmpty) return 'U';
  return source.characters.first.toUpperCase();
}

String _formatBytes(int bytes) {
  if (bytes <= 0) return '0 MB';

  final mb = bytes / (1024 * 1024);
  if (mb >= 1) return '${mb.toStringAsFixed(1).replaceAll('.', ',')} MB';

  final kb = bytes / 1024;
  return '${kb.toStringAsFixed(0)} KB';
}

String _autoBackupIntervalLabel(Duration value) {
  if (value.inHours == 6) return '6 jam';
  if (value.inDays == 1) return '1 hari';
  return '${value.inDays} hari';
}

String _formatShortDateTime(DateTime value) {
  final day = value.day.toString().padLeft(2, '0');
  final month = value.month.toString().padLeft(2, '0');
  final hour = value.hour.toString().padLeft(2, '0');
  final minute = value.minute.toString().padLeft(2, '0');
  return '$day/$month/${value.year} $hour:$minute';
}
