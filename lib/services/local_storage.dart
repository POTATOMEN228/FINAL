import 'package:shared_preferences/shared_preferences.dart';

/// Thin synchronous façade over [SharedPreferences].
///
/// It is initialised **before** `runApp()`, which lets the theme, the cart
/// and the session be restored on the very first frame — no flash of the
/// wrong theme, no empty badge.
abstract final class LocalStorage {
  static const String _kDarkMode = 'gz.darkMode';
  static const String _kCart = 'gz.cart';
  static const String _kFavorites = 'gz.favorites';
  static const String _kOrders = 'gz.orders';
  static const String _kReviews = 'gz.reviews';
  static const String _kCards = 'gz.cards';
  static const String _kAddresses = 'gz.addresses';
  static const String _kProfile = 'gz.profile';
  static const String _kCatalogCache = 'gz.catalogCache';
  static const String _kRecentSearches = 'gz.recentSearches';
  static const String _kGuest = 'gz.guest';

  static late SharedPreferences _prefs;

  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  // Theme -----------------------------------------------------------------
  static bool get isDarkMode => _prefs.getBool(_kDarkMode) ?? false;

  static Future<void> setDarkMode(bool value) =>
      _prefs.setBool(_kDarkMode, value);

  // Guest mode ------------------------------------------------------------
  /// Remembers that the shopper chose "Continue as guest", so the welcome
  /// screen is not shown again on every cold start.
  static bool get isGuest => _prefs.getBool(_kGuest) ?? false;

  static Future<void> setGuest(bool value) => _prefs.setBool(_kGuest, value);

  // Raw JSON blobs --------------------------------------------------------
  static String? read(String key) => _prefs.getString(key);

  static Future<void> write(String key, String value) =>
      _prefs.setString(key, value);

  static Future<void> remove(String key) => _prefs.remove(key);

  static const String cartKey = _kCart;
  static const String favoritesKey = _kFavorites;
  static const String ordersKey = _kOrders;
  static const String reviewsKey = _kReviews;
  static const String cardsKey = _kCards;
  static const String addressesKey = _kAddresses;
  static const String profileKey = _kProfile;
  static const String catalogCacheKey = _kCatalogCache;
  static const String recentSearchesKey = _kRecentSearches;

  static List<String> get recentSearches =>
      _prefs.getStringList(_kRecentSearches) ?? const <String>[];

  static Future<void> addRecentSearch(String query) async {
    final String value = query.trim();
    if (value.length < 2) {
      return;
    }
    final List<String> current = List<String>.from(recentSearches)
      ..removeWhere((String e) => e.toLowerCase() == value.toLowerCase())
      ..insert(0, value);
    await _prefs.setStringList(
      _kRecentSearches,
      current.take(8).toList(growable: false),
    );
  }
}
