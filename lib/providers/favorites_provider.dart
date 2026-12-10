import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/product.dart';
import '../services/local_storage.dart';

/// Persisted wishlist. Stored as a JSON array of product ids.
class FavoritesProvider extends ChangeNotifier {
  FavoritesProvider() {
    _restore();
  }

  final Set<String> _ids = <String>{};
  final List<Product> _products = <Product>[];

  Set<String> get ids => Set<String>.unmodifiable(_ids);

  List<Product> get products => List<Product>.unmodifiable(_products);

  int get count => _ids.length;

  bool isFavorite(String productId) => _ids.contains(productId);

  /// Toggles and returns the new state, handy for snackbars.
  bool toggle(Product product) {
    final bool added = _ids.add(product.id);
    if (!added) {
      _ids.remove(product.id);
      _products.removeWhere((Product p) => p.id == product.id);
    } else {
      _products.insert(0, product);
    }
    notifyListeners();
    _persist();
    return added;
  }

  /// Used when a brand-new account is created, so no wishlist leaks into it.
  void clear() {
    _ids.clear();
    _products.clear();
    notifyListeners();
    _persist();
  }

  void _persist() {
    LocalStorage.write(
      LocalStorage.favoritesKey,
      jsonEncode(_ids.toList(growable: false)),
    );
    // Keep the product payloads too, so the wishlist works offline.
    LocalStorage.write(
      'gz.favoriteProducts',
      jsonEncode(
        _products.map((Product p) => p.toJson()).toList(growable: false),
      ),
    );
  }

  void _restore() {
    final String? rawIds = LocalStorage.read(LocalStorage.favoritesKey);
    if (rawIds != null && rawIds.isNotEmpty) {
      try {
        final List<dynamic> decoded = jsonDecode(rawIds) as List<dynamic>;
        _ids.addAll(decoded.map((dynamic e) => '$e'));
      } on Object catch (error) {
        debugPrint('Favorites restore failed: $error');
      }
    }
    final String? rawProducts = LocalStorage.read('gz.favoriteProducts');
    if (rawProducts != null && rawProducts.isNotEmpty) {
      try {
        final List<dynamic> decoded = jsonDecode(rawProducts) as List<dynamic>;
        _products.addAll(
          decoded
              .whereType<Map<dynamic, dynamic>>()
              .map(
                (Map<dynamic, dynamic> e) =>
                    Product.fromJson(Map<String, dynamic>.from(e)),
              )
              .where((Product p) => _ids.contains(p.id)),
        );
      } on Object catch (error) {
        debugPrint('Favorites products restore failed: $error');
      }
    }
  }
}
