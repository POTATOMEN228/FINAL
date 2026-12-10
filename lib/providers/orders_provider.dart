import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/order.dart';
import '../services/local_storage.dart';

/// Order history, persisted to disk.
class OrdersProvider extends ChangeNotifier {
  OrdersProvider() {
    _restore();
  }

  final List<Order> _orders = <Order>[];

  List<Order> get orders => List<Order>.unmodifiable(_orders);

  int get count => _orders.length;

  void add(Order order) {
    _orders.insert(0, order);
    notifyListeners();
    _persist();
  }

  /// Used when a brand-new account is created, so purchase history starts
  /// empty instead of showing orders from the previous local account.
  void clear() {
    _orders.clear();
    notifyListeners();
    _persist();
  }

  void _persist() {
    LocalStorage.write(
      LocalStorage.ordersKey,
      jsonEncode(_orders.map((Order o) => o.toJson()).toList(growable: false)),
    );
  }

  void _restore() {
    final String? raw = LocalStorage.read(LocalStorage.ordersKey);
    if (raw == null || raw.isEmpty) {
      return;
    }
    try {
      final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
      _orders
        ..clear()
        ..addAll(
          decoded.whereType<Map<dynamic, dynamic>>().map(
            (Map<dynamic, dynamic> e) =>
                Order.fromJson(Map<String, dynamic>.from(e)),
          ),
        );
    } on Object catch (error) {
      debugPrint('Orders restore failed: $error');
    }
  }
}
