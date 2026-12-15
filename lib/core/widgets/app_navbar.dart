import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../constants/app_sizes.dart';
import '../constants/app_strings.dart';
import '../constants/manga_source.dart';
import '../services/auth_service.dart';
import '../theme/app_colors.dart';

class AppNavbar extends StatefulWidget {
  final TextEditingController? searchController;
  final FocusNode? searchFocusNode;
  final ValueChanged<String>? onSearchChanged;
  final VoidCallback? onClearSearch;
  final VoidCallback? onSearch;
  final VoidCallback? onFilter;
  final bool hasActiveFilter;
  final VoidCallback? onNotifications;
  final bool hasNotificationBadge;
  final VoidCallback? onAccount;
  final MangaSource? activeSource;
  final VoidCallback? onOpenSourcePicker;

  const AppNavbar({
    super.key,
    this.searchController,
    this.searchFocusNode,
    this.onSearchChanged,
    this.onClearSearch,
    this.onSearch,
    this.onFilter,
    this.hasActiveFilter = false,
    this.onNotifications,
    this.hasNotificationBadge = false,
    this.onAccount,
    this.activeSource,
    this.onOpenSourcePicker,
  });

  @override
  State<AppNavbar> createState() => _AppNavbarState();
}

class _AppNavbarState extends State<AppNavbar> {
  final AuthService authService = const AuthService();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.pagePadding,
        AppSizes.paddingM,
        AppSizes.pagePadding,
        AppSizes.paddingM,
      ),
      child: Row(
        children: [
          if (widget.searchController == null) ...[
            const _NavbarBrand(),
            const Spacer(),
            if (widget.activeSource != null &&
                widget.onOpenSourcePicker != null) ...[
              _NavbarSourcePill(
                source: widget.activeSource!,
                onTap: widget.onOpenSourcePicker!,
              ),
              const SizedBox(width: 8),
            ],
            _NavbarIcon(icon: Icons.search_rounded, onTap: widget.onSearch),
            const SizedBox(width: 8),
          ] else ...[
            const _NavbarLogoMark(),
            const SizedBox(width: 8),
            Expanded(
              child: _NavbarSearchField(
                controller: widget.searchController!,
                focusNode: widget.searchFocusNode,
                onChanged: widget.onSearchChanged,
                onClear: widget.onClearSearch,
              ),
            ),
            const SizedBox(width: 8),
            if (widget.activeSource != null &&
                widget.onOpenSourcePicker != null) ...[
              _NavbarSourcePill(
                source: widget.activeSource!,
                onTap: widget.onOpenSourcePicker!,
              ),
              const SizedBox(width: 8),
            ],
          ],
          if (widget.onFilter != null) ...[
            _NavbarIcon(
              icon: Icons.tune_rounded,
              isActive: widget.hasActiveFilter,
              onTap: widget.onFilter,
            ),
            const SizedBox(width: 8),
          ],
          if (widget.onNotifications != null) ...[
            _NavbarIcon(
              icon: Icons.notifications_none_rounded,
              hasBadge: widget.hasNotificationBadge,
              onTap: widget.onNotifications,
            ),
            const SizedBox(width: 8),
          ],
          StreamBuilder<AuthState>(
            stream: authService.authStateChanges,
            builder: (context, snapshot) {
              final currentUser =
                  snapshot.data?.session?.user ?? authService.currentUser;

              return _NavbarAccount(user: currentUser, onTap: widget.onAccount);
            },
          ),
        ],
      ),
    );
  }
}

class _NavbarBrand extends StatelessWidget {
  const _NavbarBrand();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const _NavbarLogoMark(),
        const SizedBox(width: 10),
        RichText(
          text: const TextSpan(
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.4,
            ),
            children: [
              TextSpan(
                text: 'RYU',
                style: TextStyle(color: AppColors.textPrimary),
              ),
              TextSpan(
                text: 'KOMIK',
                style: TextStyle(color: AppColors.primary),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _NavbarLogoMark extends StatelessWidget {
  const _NavbarLogoMark();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.primaryDark],
        ),
        borderRadius: BorderRadius.circular(AppSizes.radiusM),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.28),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: const Text(
        'R',
        style: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 19,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _NavbarSearchField extends StatefulWidget {
  final TextEditingController controller;
  final FocusNode? focusNode;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onClear;

  const _NavbarSearchField({
    required this.controller,
    this.focusNode,
    this.onChanged,
    this.onClear,
  });

  @override
  State<_NavbarSearchField> createState() => _NavbarSearchFieldState();
}

class _NavbarSearchFieldState extends State<_NavbarSearchField> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onTextChanged);
  }

  @override
  void didUpdateWidget(covariant _NavbarSearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller == widget.controller) return;
    oldWidget.controller.removeListener(_onTextChanged);
    widget.controller.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTextChanged);
    super.dispose();
  }

  void _onTextChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(AppSizes.radiusM),
        border: Border.all(color: AppColors.border),
      ),
      child: TextField(
        controller: widget.controller,
        focusNode: widget.focusNode,
        style: const TextStyle(color: AppColors.textPrimary, fontSize: 14),
        onChanged: widget.onChanged,
        decoration: InputDecoration(
          filled: false,
          hintText: AppStrings.searchHint,
          hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 13.5),
          prefixIcon: const Icon(
            Icons.search_rounded,
            color: AppColors.textMuted,
            size: 19,
          ),
          suffixIcon: widget.controller.text.isEmpty
              ? null
              : IconButton(
                  onPressed: widget.onClear,
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.transparent,
                  ),
                  icon: const Icon(
                    Icons.close_rounded,
                    color: AppColors.textMuted,
                    size: 18,
                  ),
                ),
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 10),
        ),
      ),
    );
  }
}

class _NavbarSourcePill extends StatelessWidget {
  final MangaSource source;
  final VoidCallback onTap;

  const _NavbarSourcePill({required this.source, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: 38,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: source.isAdult ? AppColors.primarySoft : AppColors.surfaceAlt,
          borderRadius: BorderRadius.circular(AppSizes.radiusM),
          border: Border.all(
            color: source.isAdult
                ? AppColors.primary.withValues(alpha: 0.65)
                : AppColors.border.withValues(alpha: 0.75),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.swap_horiz_rounded,
              size: 16,
              color: source.isAdult ? AppColors.primary : AppColors.textSecondary,
            ),
            const SizedBox(width: 4),
            Text(
              source.isAdult ? '18+ ${source.label}' : source.label,
              style: TextStyle(
                color: source.isAdult
                    ? AppColors.primary
                    : AppColors.textPrimary,
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavbarIcon extends StatelessWidget {
  final IconData icon;
  final bool isActive;
  final bool hasBadge;
  final VoidCallback? onTap;

  const _NavbarIcon({
    required this.icon,
    this.isActive = false,
    this.hasBadge = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isActive ? AppColors.primarySoft : AppColors.surfaceAlt,
              borderRadius: BorderRadius.circular(AppSizes.radiusM),
              border: Border.all(
                color: isActive
                    ? AppColors.primary.withValues(alpha: 0.7)
                    : AppColors.border.withValues(alpha: 0.65),
              ),
            ),
            child: Icon(
              icon,
              color: isActive ? AppColors.primary : AppColors.textPrimary,
              size: 20,
            ),
          ),
          if (hasBadge)
            Positioned(
              top: 6,
              right: 6,
              child: Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.surfaceAlt, width: 1.4),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _NavbarAccount extends StatelessWidget {
  final User? user;
  final VoidCallback? onTap;

  const _NavbarAccount({required this.user, this.onTap});

  @override
  Widget build(BuildContext context) {
    final avatarUrl = _avatarUrl(user);
    final initial = _initial(user);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: AppColors.surfaceAlt,
          borderRadius: BorderRadius.circular(AppSizes.radiusM),
          border: Border.all(
            color: user != null
                ? AppColors.primary.withValues(alpha: 0.55)
                : AppColors.border.withValues(alpha: 0.65),
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppSizes.radiusM - 2),
          child: avatarUrl == null
              ? Container(
                  alignment: Alignment.center,
                  color: user == null
                      ? AppColors.surfaceAlt
                      : AppColors.primarySoft,
                  child: user == null
                      ? const Icon(
                          Icons.person_outline_rounded,
                          color: AppColors.textPrimary,
                          size: 20,
                        )
                      : Text(
                          initial,
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                )
              : Image.network(
                  avatarUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      alignment: Alignment.center,
                      color: AppColors.primarySoft,
                      child: Text(
                        initial,
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }
}

String? _avatarUrl(User? user) {
  final metadata = user?.userMetadata ?? {};
  final url = metadata['avatar_url'] ?? metadata['picture'];
  final normalized = url?.toString().trim();
  return normalized == null || normalized.isEmpty ? null : normalized;
}

String _initial(User? user) {
  final metadata = user?.userMetadata ?? {};
  final name = metadata['name'] ?? metadata['full_name'] ?? user?.email;
  final normalized = name?.toString().trim();
  if (normalized == null || normalized.isEmpty) return 'U';
  return normalized.characters.first.toUpperCase();
}
