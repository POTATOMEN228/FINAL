/// Every location used by `GoRouter` in one place, so widgets never
/// hard-code strings.
abstract final class Routes {
  static const String home = '/';
  static const String welcome = '/welcome';
  static const String signIn = '/sign-in';
  static const String catalog = '/catalog';
  static const String search = '/search';
  static const String cart = '/cart';
  static const String checkout = '/checkout';
  static const String profile = '/profile';
  static const String favorites = '/favorites';
  static const String orders = '/orders';
  static const String settings = '/settings';
  static const String reviews = '/reviews';
  static const String myInfo = '/profile/info';
  static const String deliveryAddress = '/profile/address';
  static const String manualAddress = '/profile/address/manual';

  /// Address picker that knows where to return after the manual form saves.
  static String deliveryAddressFor(String from) =>
      '$deliveryAddress?from=${Uri.encodeComponent(from)}';

  static String product(String id) => '/product/$id';

  static String gallery(String id) => '/gallery/$id';

  static String productReviews(String id) => '/product/$id/reviews';

  /// Builds `/sign-in` with the form mode and the page to return to once
  /// the shopper is authenticated (for example `/checkout`).
  static String signInWith({
    String mode = 'signIn',
    String? next,
  }) {
    final StringBuffer buffer = StringBuffer(signIn)
      ..write('?mode=')
      ..write(Uri.encodeComponent(mode));
    if (next != null && next.isNotEmpty) {
      buffer
        ..write('&next=')
        ..write(Uri.encodeComponent(next));
    }
    return buffer.toString();
  }
}
