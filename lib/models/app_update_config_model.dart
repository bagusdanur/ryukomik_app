class AppUpdateConfigModel {
  final String minimumVersion;
  final String latestVersion;
  final String updateUrl;
  final String message;

  const AppUpdateConfigModel({
    required this.minimumVersion,
    required this.latestVersion,
    required this.updateUrl,
    required this.message,
  });

  factory AppUpdateConfigModel.fromMap(Map<String, dynamic> map) {
    return AppUpdateConfigModel(
      minimumVersion: map['minimum_version']?.toString() ?? '1.0.0',
      latestVersion: map['latest_version']?.toString() ?? '1.0.0',
      updateUrl:
          map['update_url']?.toString() ??
          'https://sites.google.com/view/ryukomik/download',
      message:
          map['message']?.toString() ??
          'Versi Ryukomik yang kamu gunakan sudah tidak didukung. Silakan update untuk melanjutkan.',
    );
  }
}

class AppUpdateStatus {
  final String currentVersion;
  final AppUpdateConfigModel? config;
  final bool forceUpdate;

  const AppUpdateStatus({
    required this.currentVersion,
    required this.config,
    required this.forceUpdate,
  });
}
