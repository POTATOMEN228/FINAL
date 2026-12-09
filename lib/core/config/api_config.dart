/// Endpoints used by the store.
///
/// The catalog is a real HTTPS JSON endpoint (GitHub Pages / raw CDN).
/// Override it without touching code:
///   flutter run --dart-define=GZ_API_BASE=https://my.api/v1
abstract final class ApiConfig {
  static const String baseUrl = String.fromEnvironment(
    'GZ_API_BASE',
    defaultValue:
        'https://raw.githubusercontent.com/POTATOMEN228/FINAL/main/api',
  );

  static const String catalogPath = '/catalog.json';
  static const Duration connectTimeout = Duration(seconds: 12);
  static const Duration receiveTimeout = Duration(seconds: 12);
}
