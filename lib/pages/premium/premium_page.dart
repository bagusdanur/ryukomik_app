import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants/app_sizes.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/profile_service.dart';
import '../../core/services/premium_service.dart';
import 'premium_purchase_page.dart';
import '../../core/theme/app_colors.dart';
import '../../models/profile_model.dart';
import 'widgets/no_ads_badge.dart';
import 'widgets/premium_benefits_panel.dart';

class PremiumPage extends StatefulWidget {
  const PremiumPage({super.key});

  @override
  State<PremiumPage> createState() => _PremiumPageState();
}

class _PremiumPageState extends State<PremiumPage> with WidgetsBindingObserver {
  final AuthService authService = const AuthService();
  final ProfileService profileService = const ProfileService();
  ProfileModel? profile;
  bool loading = true;
  bool authLoading = false;
  StreamSubscription<AuthState>? authSubscription;
  int profileRequest = 0;
  bool linking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    authSubscription = authService.authStateChanges.listen(
      (_) => _loadProfile(),
    );
    _loadProfile();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _loadProfile();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    authSubscription?.cancel();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    if (!mounted) return;
    final request = ++profileRequest;
    if (authService.currentUser == null) {
      if (!mounted) return;
      setState(() {
        loading = false;
        profile = null;
      });
      return;
    }

    setState(() {
      loading = true;
      profile = null;
    });
    try {
      final data = await profileService.ensureCurrentProfile();
      if (!mounted || request != profileRequest) return;
      setState(() {
        profile = data;
        loading = false;
      });
    } catch (_) {
      if (!mounted || request != profileRequest) return;
      setState(() {
        loading = false;
      });
    }
  }

  Future<void> _signInWithGoogle() async {
    if (authLoading) return;

    setState(() {
      authLoading = true;
    });

    try {
      await authService.signInWithGoogle();
    } on AuthException catch (error) {
      if (!mounted) return;
      _showMessage(context, error.message);
    } catch (_) {
      if (!mounted) return;
      _showMessage(context, 'Google login gagal. Coba lagi sebentar.');
    } finally {
      if (mounted) {
        setState(() {
          authLoading = false;
        });
        _loadProfile();
      }
    }
  }

  Future<void> _openPayment() async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const PremiumPurchasePage()),
    );
    if (mounted) _loadProfile();
  }

  Future<void> _linkWeb() async {
    if (linking) return;
    setState(() {
      linking = true;
    });
    try {
      final url = await PremiumService.beginLink();
      if (!await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      )) {
        throw StateError('Browser unavailable');
      }
    } catch (_) {
      if (mounted) {
        _showMessage(
          context,
          'Halaman hubungkan premium gagal dibuka. Coba lagi.',
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          linking = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final signedIn = authService.currentUser != null;
    final isPremium = profile?.isPremium ?? false;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSizes.paddingL,
            AppSizes.paddingM,
            AppSizes.paddingL,
            AppSizes.paddingL,
          ),
          child: SingleChildScrollView(
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Kembali',
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.arrow_back_rounded),
                    ),
                    const SizedBox(width: AppSizes.paddingS),
                    const Text(
                      'Premium',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const NoAdsBadge(size: 136),
                const SizedBox(height: AppSizes.paddingL),
                const Text(
                  'Upgrade ke Premium',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: AppSizes.paddingL),
                _PremiumStatusCard(
                  loading: loading,
                  signedIn: signedIn,
                  profile: profile,
                ),
                const SizedBox(height: AppSizes.paddingL),
                const PremiumBenefitsPanel(),
                const SizedBox(height: AppSizes.paddingL),
                FilledButton(
                  onPressed: loading || authLoading || isPremium
                      ? null
                      : signedIn
                      ? _openPayment
                      : _signInWithGoogle,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.textPrimary,
                    foregroundColor: AppColors.background,
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  child: Text(
                    isPremium
                        ? 'Premium aktif'
                        : authLoading
                        ? 'Membuka login...'
                        : signedIn
                        ? 'Premium Manual (Rp 10.000 / 30 Hari)'
                        : 'Login untuk Premium',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
                  ),
                ),
                if (signedIn) ...[
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: linking || loading ? null : _linkWeb,
                    child: Text(
                      linking ? 'Membuka...' : 'Hubungkan Premium Web',
                    ),
                  ),
                  TextButton(
                    onPressed: _openPayment,
                    child: const Text('Riwayat Pembayaran'),
                  ),
                ],
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static void _showMessage(BuildContext context, String message) {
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
        margin: const EdgeInsets.fromLTRB(
          AppSizes.paddingL,
          0,
          AppSizes.paddingL,
          AppSizes.paddingXL,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusM),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
    );
  }
}

class _PremiumStatusCard extends StatelessWidget {
  final bool loading;
  final bool signedIn;
  final ProfileModel? profile;

  const _PremiumStatusCard({
    required this.loading,
    required this.signedIn,
    required this.profile,
  });

  @override
  Widget build(BuildContext context) {
    final status = _statusText();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSizes.paddingM),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(AppSizes.radiusL),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(
            profile?.isPremium == true
                ? Icons.verified_rounded
                : Icons.lock_outline_rounded,
            color: profile?.isPremium == true
                ? AppColors.primary
                : AppColors.textMuted,
          ),
          const SizedBox(width: AppSizes.paddingM),
          Expanded(
            child: Text(
              status,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w800,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _statusText() {
    if (loading) return 'Memuat status premium...';
    if (!signedIn) return 'Masuk dengan Google untuk cek status premium.';
    final currentProfile = profile;
    if (currentProfile == null) return 'Status premium belum bisa dimuat.';
    if (currentProfile.isPremium) {
      final expiresAt = currentProfile.premiumExpiresAt;
      if (expiresAt == null) return 'Premium aktif tanpa tanggal kedaluwarsa.';
      return 'Premium aktif sampai ${_formatDate(expiresAt)}.';
    }
    if (currentProfile.premiumTier == 'premium') {
      return 'Premium sudah kedaluwarsa. Perpanjang untuk membuka fitur.';
    }
    return 'Akun kamu masih Free. Upgrade untuk membuka fitur premium.';
  }
}

String _formatDate(DateTime value) {
  final day = value.day.toString().padLeft(2, '0');
  final month = value.month.toString().padLeft(2, '0');
  return '$day/$month/${value.year}';
}
