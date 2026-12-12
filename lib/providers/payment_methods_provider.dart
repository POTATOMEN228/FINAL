import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/payment_card.dart';
import '../services/local_storage.dart';

/// Saved payment cards, grouped by the account that added them.
///
/// Nothing is seeded: a new account starts with no cards. Only masked card
/// data is persisted, and cards stay attached to their account when other
/// shoppers sign in on the same device.
class PaymentMethodsProvider extends ChangeNotifier {
  PaymentMethodsProvider() {
    _restore();
  }

  final List<PaymentCard> _cards = <PaymentCard>[];

  List<PaymentCard> get all => List<PaymentCard>.unmodifiable(_cards);

  List<PaymentCard> cardsFor(String accountKey) {
    if (accountKey.isEmpty) {
      return const <PaymentCard>[];
    }
    return _cards
        .where((PaymentCard card) => card.accountKey == accountKey)
        .toList(growable: false);
  }

  PaymentCard? byId(String id) {
    for (final PaymentCard card in _cards) {
      if (card.id == id) {
        return card;
      }
    }
    return null;
  }

  void add(PaymentCard card) {
    _cards.insert(0, card);
    notifyListeners();
    _persist();
  }

  void remove(String id) {
    final int before = _cards.length;
    _cards.removeWhere((PaymentCard card) => card.id == id);
    if (_cards.length == before) {
      return;
    }
    notifyListeners();
    _persist();
  }

  /// Used by tests and by a full local reset.
  void clear() {
    _cards.clear();
    notifyListeners();
    _persist();
  }

  void _persist() {
    LocalStorage.write(
      LocalStorage.cardsKey,
      jsonEncode(
        _cards.map((PaymentCard card) => card.toJson()).toList(growable: false),
      ),
    );
  }

  void _restore() {
    final String? raw = LocalStorage.read(LocalStorage.cardsKey);
    if (raw == null || raw.isEmpty) {
      return;
    }
    try {
      final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
      _cards
        ..clear()
        ..addAll(
          decoded.whereType<Map<dynamic, dynamic>>().map(
            (Map<dynamic, dynamic> e) =>
                PaymentCard.fromJson(Map<String, dynamic>.from(e)),
          ),
        );
    } on Object catch (error) {
      debugPrint('Cards restore failed: $error');
    }
  }
}
