import 'cart_item.dart';

/// A placed order. Created on checkout and kept in local history.
class Order {
  const Order({
    required this.id,
    required this.items,
    required this.total,
    required this.createdAt,
    required this.recipient,
    required this.address,
    this.paymentMethod = 'Visa **** 4242',
    this.status = OrderStatus.processing,
  });

  final String id;
  final List<CartItem> items;
  final double total;
  final DateTime createdAt;
  final String recipient;
  final String address;
  final String paymentMethod;
  final OrderStatus status;

  int get itemsCount =>
      items.fold(0, (int sum, CartItem item) => sum + item.quantity);

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'items': items.map((CartItem e) => e.toJson()).toList(growable: false),
    'total': total,
    'createdAt': createdAt.toIso8601String(),
    'recipient': recipient,
    'address': address,
    'paymentMethod': paymentMethod,
    'status': status.name,
  };

  factory Order.fromJson(Map<String, dynamic> json) {
    final List<dynamic> rawItems =
        (json['items'] as List<dynamic>?) ?? const <dynamic>[];
    return Order(
      id: '${json['id'] ?? ''}',
      items: rawItems
          .map(
            (dynamic e) =>
                CartItem.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList(growable: false),
      total: (json['total'] as num?)?.toDouble() ?? 0,
      createdAt:
          DateTime.tryParse('${json['createdAt']}') ?? DateTime.now(),
      recipient: (json['recipient'] ?? '') as String,
      address: (json['address'] ?? '') as String,
      paymentMethod: (json['paymentMethod'] ?? '') as String,
      status: OrderStatus.values.firstWhere(
        (OrderStatus s) => s.name == json['status'],
        orElse: () => OrderStatus.processing,
      ),
    );
  }
}

enum OrderStatus {
  processing('Processing'),
  shipped('In transit'),
  delivered('Delivered');

  const OrderStatus(this.label);

  final String label;
}
