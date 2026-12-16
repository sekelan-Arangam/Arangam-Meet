/// Compile-time defaults for Arangam.
/// Override at build/run time with:
///   flutter run --dart-define=ARANGAM_TOKEN_SERVER_URL=https://your-server.onrender.com
class AppConfig {
  static const String defaultTokenServerUrl = String.fromEnvironment(
    'ARANGAM_TOKEN_SERVER_URL',
    defaultValue: 'http://localhost:3001',
  );

  /// Optional public web base URL used when copying shareable room links
  /// from native Android/Windows apps.
  static const String defaultWebAppUrl = String.fromEnvironment(
    'ARANGAM_WEB_URL',
    defaultValue: 'https://arangam.app',
  );
}
