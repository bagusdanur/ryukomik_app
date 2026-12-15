class AppBackendConfig {
  // Enable after the API has been deployed; existing APK flows remain usable.
  static const baseUrl = String.fromEnvironment('APP_BACKEND_URL');
  static bool get enabled => baseUrl.isNotEmpty;
}
