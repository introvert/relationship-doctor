/// Application-wide configuration.
///
/// [apiBaseUrl] defaults to the Android emulator loopback address that maps to
/// the developer's host machine. Override at build/run time with:
///
///   flutter run --dart-define=API_BASE_URL=https://your.host/api/v1
class AppConfig {
  const AppConfig._();

  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:3000/api/v1',
  );

  /// Source identifier sent when creating sessions. Kept as a constant so it is
  /// easy to swap per-platform if needed.
  static const String sessionSource = 'android_app';

  static const Duration connectTimeout = Duration(seconds: 20);
  static const Duration receiveTimeout = Duration(seconds: 60);
}
