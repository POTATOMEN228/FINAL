import 'package:flutter/foundation.dart';

/// Store sections. Kept as an enum so the catalog, filters and the API
/// mapper all speak the same language.
enum ProductCategory {
  tablets('tablets', 'Планшеты'),
  stylus('stylus', 'Стилусы'),
  nibs('nibs', 'Нибсы'),
  accessories('accessories', 'Аксессуары');

  const ProductCategory(this.slug, this.label);

  final String slug;
  final String label;

  static ProductCategory fromSlug(String? slug) {
    return ProductCategory.values.firstWhere(
      (ProductCategory c) => c.slug == slug,
      orElse: () => ProductCategory.tablets,
    );
  }
}

/// A store product. Mirrors `GET /products` from the catalog API.
@immutable
class Product {
  const Product({
    required this.id,
    required this.title,
    required this.category,
    required this.price,
    required this.image,
    this.subtitle = '',
    this.brand = 'XP-Pen',
    this.oldPrice,
    this.rating = 0,
    this.reviewsCount = 0,
    this.soldCount = 0,
    this.description = '',
    this.specs = const <String>[],
    this.isSale = false,
    this.featuredRank = 99,
  });

  final String id;
  final String title;
  final String subtitle;
  final String brand;
  final ProductCategory category;
  final double price;
  final double? oldPrice;
  final String image;
  final double rating;
  final int reviewsCount;
  final int soldCount;
  final String description;
  final List<String> specs;
  final bool isSale;

  /// Lower value = shown earlier in the home hero carousel.
  final int featuredRank;

  double get discountPercent {
    final double? old = oldPrice;
    if (old == null || old <= 0 || old <= price) {
      return 0;
    }
    return ((old - price) / old * 100).roundToDouble();
  }

  bool get hasDiscount => oldPrice != null && oldPrice! > price;

  /// Type-safe parsing: every field is defensive, price uses the
  /// `(json['price'] as num).toDouble()` pattern.
  factory Product.fromJson(Map<String, dynamic> json) {
    final Object? rawPrice = json['price'];
    final double parsedPrice = rawPrice is num
        ? rawPrice.toDouble()
        : double.tryParse('$rawPrice') ?? 0;

    final Object? rawOldPrice = json['oldPrice'] ?? json['old_price'];
    final double? parsedOldPrice = rawOldPrice is num
        ? rawOldPrice.toDouble()
        : double.tryParse('${rawOldPrice ?? ''}');

    final Object? rawRating = json['rating'];
    final List<dynamic> rawSpecs =
        (json['specs'] as List<dynamic>?) ?? const <dynamic>[];

    return Product(
      id: '${json['id'] ?? ''}',
      title: (json['title'] ?? '') as String,
      subtitle: (json['subtitle'] ?? '') as String,
      brand: (json['brand'] ?? 'XP-Pen') as String,
      category: ProductCategory.fromSlug(json['category'] as String?),
      price: parsedPrice,
      oldPrice: parsedOldPrice,
      image: (json['image'] ?? 'hero_deco') as String,
      rating: rawRating is num ? rawRating.toDouble() : 0,
      reviewsCount: (json['reviewsCount'] as num?)?.toInt() ?? 0,
      soldCount: (json['soldCount'] as num?)?.toInt() ?? 0,
      description: (json['description'] ?? '') as String,
      specs: rawSpecs.map((dynamic e) => '$e').toList(growable: false),
      isSale: json['isSale'] == true,
      featuredRank: (json['featured'] as num?)?.toInt() ?? 99,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'title': title,
    'subtitle': subtitle,
    'brand': brand,
    'category': category.slug,
    'price': price,
    'oldPrice': oldPrice,
    'image': image,
    'rating': rating,
    'reviewsCount': reviewsCount,
    'soldCount': soldCount,
    'description': description,
    'specs': specs,
    'isSale': isSale,
    'featured': featuredRank,
  };

  Product copyWith({double? price, double? oldPrice, bool? isSale}) {
    return Product(
      id: id,
      title: title,
      subtitle: subtitle,
      brand: brand,
      category: category,
      price: price ?? this.price,
      oldPrice: oldPrice ?? this.oldPrice,
      image: image,
      rating: rating,
      reviewsCount: reviewsCount,
      soldCount: soldCount,
      description: description,
      specs: specs,
      isSale: isSale ?? this.isSale,
      featuredRank: featuredRank,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is Product && other.id == id);

  @override
  int get hashCode => id.hashCode;
}
