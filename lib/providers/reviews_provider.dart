import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../data/seed_reviews.dart';
import '../models/review.dart';
import '../services/local_storage.dart';

/// Reviews shown across the store.
///
/// Product pages get believable sample reviews from [seedReviews] plus the
/// reviews written on this device; only the latter are persisted. Reviews
/// written by the signed-in shopper carry their account key, which is what
/// Profile → Reviews filters on.
class ReviewsProvider extends ChangeNotifier {
  ReviewsProvider() {
    _restore();
  }

  final List<Review> _reviews = <Review>[];

  /// Reviews written on this device, newest first.
  List<Review> get all => List<Review>.unmodifiable(_reviews);

  /// Everything shown on [productId]: local reviews first, then samples.
  List<Review> forProduct(String productId) {
    final List<Review> local = _reviews
        .where((Review review) => review.productId == productId)
        .toList(growable: false);
    final List<Review> samples = seedReviews
        .where((Review review) => review.productId == productId)
        .toList(growable: false);
    return <Review>[...local, ...samples];
  }

  /// Only the reviews authored by [userKey], used by Profile → Reviews.
  /// Sample reviews have an empty key and are never returned here.
  List<Review> byUser(String userKey) {
    if (userKey.isEmpty) {
      return const <Review>[];
    }
    return _reviews
        .where((Review review) => review.userKey == userKey)
        .toList(growable: false);
  }

  int countForProduct(String productId) =>
      _reviews.where((Review review) => review.productId == productId).length +
      seedReviews.where((Review review) => review.productId == productId).length;

  int countByUser(String userKey) =>
      userKey.isEmpty
          ? 0
          : _reviews.where((Review review) => review.userKey == userKey).length;

  void add(Review review) {
    _reviews.insert(0, review);
    notifyListeners();
    _persist();
  }

  /// Used by tests and by a full local reset.
  void clear() {
    _reviews.clear();
    notifyListeners();
    _persist();
  }

  void _persist() {
    LocalStorage.write(
      LocalStorage.reviewsKey,
      jsonEncode(
        _reviews.map((Review review) => review.toJson()).toList(growable: false),
      ),
    );
  }

  void _restore() {
    final String? raw = LocalStorage.read(LocalStorage.reviewsKey);
    if (raw == null || raw.isEmpty) {
      return;
    }
    try {
      final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
      _reviews
        ..clear()
        ..addAll(
          decoded.whereType<Map<dynamic, dynamic>>().map(
            (Map<dynamic, dynamic> e) =>
                Review.fromJson(Map<String, dynamic>.from(e)),
          ),
        );
    } on Object catch (error) {
      debugPrint('Reviews restore failed: $error');
    }
  }
}
