import 'package:flutter/material.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../models/profile_model.dart';

class EditProfileResult {
  final String displayName;
  final String username;

  const EditProfileResult({
    required this.displayName,
    required this.username,
  });
}

class EditProfileSheet extends StatefulWidget {
  final ProfileModel? profile;

  const EditProfileSheet({
    super.key,
    required this.profile,
  });

  @override
  State<EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<EditProfileSheet> {
  final formKey = GlobalKey<FormState>();
  late final TextEditingController displayNameController;
  late final TextEditingController usernameController;

  @override
  void initState() {
    super.initState();
    final profile = widget.profile;
    displayNameController = TextEditingController(
      text: profile?.displayName ?? '',
    );
    usernameController = TextEditingController(text: profile?.username ?? '');
  }

  @override
  void dispose() {
    displayNameController.dispose();
    usernameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Container(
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
        child: Form(
          key: formKey,
          child: SingleChildScrollView(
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
                  'Edit Profile',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: AppSizes.paddingL),
                TextFormField(
                  controller: displayNameController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Nama',
                    prefixIcon: Icon(Icons.badge_outlined),
                  ),
                  validator: (value) {
                    if ((value ?? '').trim().isEmpty) {
                      return 'Nama wajib diisi';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppSizes.paddingM),
                TextFormField(
                  controller: usernameController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Username',
                    prefixIcon: Icon(Icons.alternate_email_rounded),
                  ),
                  validator: (value) {
                    final username = (value ?? '').trim();
                    if (username.isEmpty) return null;
                    final valid = RegExp(r'^[a-zA-Z0-9_]{3,24}$');
                    if (!valid.hasMatch(username)) {
                      return 'Username 3-24 karakter, huruf/angka/_';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppSizes.paddingL),
                FilledButton.icon(
                  onPressed: _submit,
                  icon: const Icon(Icons.save_rounded),
                  label: const Text('Simpan'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _submit() {
    if (!(formKey.currentState?.validate() ?? false)) return;

    Navigator.pop(
      context,
      EditProfileResult(
        displayName: displayNameController.text.trim(),
        username: usernameController.text.trim(),
      ),
    );
  }
}
