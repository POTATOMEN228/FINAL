import '../../models/product.dart';
import 'formatters.dart';

/// Public link to a product listing. `resolveDeepLink` understands the same
/// URL, so it opens the app when GZ is installed and the site otherwise.
String productShareUrl(String productId) =>
    'https://gz.store/product/${Uri.encodeComponent(productId)}';

/// Native share payload: the product's name, price and a link to it.
String productShareText(Product product) =>
    '${product.title} — ${formatTenge(product.price)}\n'
    '${productShareUrl(product.id)}';
