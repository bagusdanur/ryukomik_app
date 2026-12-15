import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../constants/app_sizes.dart';
import '../constants/app_strings.dart';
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
        AppSizes.paddingXL - 4,
        AppSizes.paddingM,
        AppSizes.paddingXL - 4,
        AppSizes.paddingM,
      ),
      child: Row(
        children: [
          const _NavbarLogo(),
          const SizedBox(width: 8),
          if (widget.searchController == null) ...[
            const Spacer(),
            _NavbarIcon(icon: Icons.search_rounded, onTap: widget.onSearch),
            const SizedBox(width: 8),
          ] else ...[
            Expanded(
              child: _NavbarSearchField(
                controller: widget.searchController!,
                focusNode: widget.searchFocusNode,
                onChanged: widget.onSearchChanged,
                onClear: widget.onClearSearch,
              ),
            ),
            const SizedBox(width: 8),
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

class _NavbarLogo extends StatelessWidget {
  const _NavbarLogo();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSizes.radiusM + 1),
        border: Border.all(color: AppColors.border),
      ),
      child: const Text(
        'R',
        style: TextStyle(
          color: AppColors.primary,
          fontSize: 20,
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
      height: 42,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSizes.radiusM + 1),
        border: Border.all(color: AppColors.border),
      ),
      child: TextField(
        controller: widget.controller,
        focusNode: widget.focusNode,
        style: const TextStyle(color: AppColors.textPrimary, fontSize: 14),
        onChanged: widget.onChanged,
        decoration: InputDecoration(
          hintText: AppStrings.searchHint,
          hintStyle: const TextStyle(color: AppColors.textMuted),
          prefixIcon: const Icon(
            Icons.search_rounded,
            color: AppColors.textMuted,
            size: 20,
          ),
          suffixIcon: widget.controller.text.isEmpty
              ? null
              : IconButton(
                  onPressed: widget.onClear,
                  icon: const Icon(
                    Icons.close_rounded,
                    color: AppColors.textMuted,
                    size: 20,
                  ),
                ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 10),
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
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isActive ? AppColors.primarySoft : AppColors.surface,
              borderRadius: BorderRadius.circular(AppSizes.radiusM + 1),
              border: Border.all(
                color: isActive ? AppColors.primary : AppColors.border,
              ),
            ),
            child: Icon(
              icon,
              color: isActive ? AppColors.primary : AppColors.textSecondary,
              size: 22,
            ),
          ),
          if (hasBadge)
            Positioned(
              top: 6,
              right: 6,
              child: Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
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
        width: 42,
        height: 42,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppSizes.radiusM + 1),
          border: Border.all(color: AppColors.border),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppSizes.radiusM - 1),
          child: avatarUrl == null
              ? Container(
                  alignment: Alignment.center,
                  color: user == null
                      ? AppColors.surface
                      : AppColors.primarySoft,
                  child: user == null
                      ? const Icon(
                          Icons.person_outline_rounded,
                          color: AppColors.textSecondary,
                          size: 22,
                        )
                      : Text(
                          initial,
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 16,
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
                          fontSize: 16,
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
