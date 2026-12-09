import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/cart_item.dart';
import '../models/product.dart';
import '../services/local_storage.dart';

/// Single source of truth for the cart. Every screen that shows a badge
/// listens here, so adding from the product page instantly updates the
/// header, the cart tab and the checkout summary.
class CartProvider extends ChangeNotifier {
  CartProvider() {
    _restore();
  }

  final List<CartItem> _items = <CartItem>[];

  List<CartItem> get items => List<CartItem>.unmodifiable(_items);

  bool get isEmpty => _items.isEmpty;

  int get totalCount =>
      _items.fold(0, (int sum, CartItem item) => sum + item.quantity);

  int get selectedQuantity => _items
      .where((CartItem item) => item.selected)
      .fold(0, (int sum, CartItem item) => sum + item.quantity);

  List<CartItem> get selectedItems =>
      _items.where((CartItem item) => item.selected).toList(growable: false);

  double get selectedTotal => _items
      .where((CartItem item) => item.selected)
      .fold(0, (double sum, CartItem item) => sum + item.lineTotal);

  bool get allSelected =>
      _items.isNotEmpty && _items.every((CartItem item) => item.selected);

  bool contains(String productId) =>
      _items.any((CartItem item) => item.product.id == productId);

  int quantityOf(String productId) => _items
      .where((CartItem item) => item.product.id == productId)
      .fold(0, (int sum, CartItem item) => sum + item.quantity);

  void add(Product product, {int quantity = 1}) {
    final int index =
        _items.indexWhere((CartItem item) => item.product.id == product.id);
    if (index >= 0) {
      _items[index] = _items[index].copyWith(
        quantity: _items[index].quantity + quantity,
        selected: true,
      );
    } else {
      _items.add(CartItem(product: product, quantity: quantity));
    }
    _commit();
  }

  void remove(String productId) {
    _items.removeWhere((CartItem item) => item.product.id == productId);
    _commit();
  }

  void setQuantity(String productId, int quantity) {
    final int index =
        _items.indexWhere((CartItem item) => item.product.id == productId);
    if (index < 0) {
      return;
    }
    if (quantity <= 0) {
      _items.removeAt(index);
    } else {
      _items[index] = _items[index].copyWith(quantity: quantity);
    }
    _commit();
  }

  void increment(String productId) =>
      setQuantity(productId, quantityOf(productId) + 1);

  void decrement(String productId) =>
      setQuantity(productId, quantityOf(productId) - 1);

  void toggleSelected(String productId) {
    final int index =
        _items.indexWhere((CartItem item) => item.product.id == productId);
    if (index < 0) {
      return;
    }
    _items[index] = _items[index].copyWith(
      selected: !_items[index].selected,
    );
    _commit();
  }

  void setAllSelected(bool value) {
    for (int i = 0; i < _items.length; i++) {
      _items[i] = _items[i].copyWith(selected: value);
    }
    _commit();
  }

  /// Called after a successful checkout.
  void removeSelected() {
    _items.removeWhere((CartItem item) => item.selected);
    _commit();
  }

  void clear() {
    _items.clear();
    _commit();
  }

  void _commit() {
    notifyListeners();
    _persist();
  }

  void _persist() {
    final String encoded = jsonEncode(
      _items.map((CartItem item) => item.toJson()).toList(growable: false),
    );
    // Fire-and-forget: UI must stay instant.
    LocalStorage.write(LocalStorage.cartKey, encoded);
  }

  void _restore() {
    final String? raw = LocalStorage.read(LocalStorage.cartKey);
    if (raw == null || raw.isEmpty) {
      return;
    }
    try {
      final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
      _items
        ..clear()
        ..addAll(
          decoded
              .whereType<Map<dynamic, dynamic>>()
              .map(
                (Map<dynamic, dynamic> e) =>
                    CartItem.fromJson(Map<String, dynamic>.from(e)),
              ),
        );
    } on Object catch (error) {
      debugPrint('Cart restore failed: $error');
    }
  }
}
