import 'product.dart';

/// One line inside the cart or inside an order.
class CartItem {
  const CartItem({
    required this.product,
    this.quantity = 1,
    this.selected = true,
  });

  final Product product;
  final int quantity;
  final bool selected;

  double get lineTotal => product.price * quantity;

  CartItem copyWith({int? quantity, bool? selected}) => CartItem(
    product: product,
    quantity: quantity ?? this.quantity,
    selected: selected ?? this.selected,
  );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'product': product.toJson(),
    'quantity': quantity,
  };

  factory CartItem.fromJson(Map<String, dynamic> json) => CartItem(
    product: Product.fromJson(
      Map<String, dynamic>.from(json['product'] as Map<dynamic, dynamic>),
    ),
    quantity: (json['quantity'] as num?)?.toInt() ?? 1,
  );
}
