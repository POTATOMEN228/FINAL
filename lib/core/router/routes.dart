/// Every location used by `GoRouter` in one place, so widgets never
/// hard-code strings.
abstract final class Routes {
  static const String home = '/';
  static const String catalog = '/catalog';
  static const String search = '/search';
  static const String cart = '/cart';
  static const String checkout = '/checkout';
  static const String profile = '/profile';
  static const String favorites = '/favorites';
  static const String orders = '/orders';
  static const String settings = '/settings';
  static const String reviews = '/reviews';

  static String product(String id) => '/product/$id';

  static String gallery(String id) => '/gallery/$id';

  static String productReviews(String id) => '/product/$id/reviews';
}
