import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/delivery_address.dart';
import '../services/local_storage.dart';

/// Delivery addresses grouped by account, plus the account's current choice.
///
/// A new account starts with an empty list. All addresses and the selected
/// id are persisted locally so the choice survives restarts.
class AddressesProvider extends ChangeNotifier {
  AddressesProvider() {
    _restore();
  }

  final List<DeliveryAddress> _addresses = <DeliveryAddress>[];
  final Map<String, String> _selected = <String, String>{};

  List<DeliveryAddress> get all =>
      List<DeliveryAddress>.unmodifiable(_addresses);

  List<DeliveryAddress> forAccount(String accountKey) {
    if (accountKey.isEmpty) {
      return const <DeliveryAddress>[];
    }
    return _addresses
        .where((DeliveryAddress address) => _owner[address.id] == accountKey)
        .toList(growable: false);
  }

  /// The address pre-selected for checkout, or the most recently saved one.
  DeliveryAddress? selectedFor(String accountKey) {
    if (accountKey.isEmpty) {
      return null;
    }
    final List<DeliveryAddress> mine = forAccount(accountKey);
    if (mine.isEmpty) {
      return null;
    }
    final String? id = _selected[accountKey];
    for (final DeliveryAddress address in mine) {
      if (address.id == id) {
        return address;
      }
    }
    return mine.first;
  }

  /// Adds a new address or replaces the one with the same id, then selects it.
  void save(String accountKey, DeliveryAddress address) {
    if (accountKey.isEmpty) {
      return;
    }
    final int index = _addresses.indexWhere(
      (DeliveryAddress item) => item.id == address.id,
    );
    if (index >= 0) {
      _addresses[index] = address;
    } else {
      _addresses.insert(0, address);
    }
    _owner[address.id] = accountKey;
    _selected[accountKey] = address.id;
    notifyListeners();
    _persist();
  }

  void select(String accountKey, String id) {
    if (accountKey.isEmpty) {
      return;
    }
    if (!forAccount(accountKey).any((DeliveryAddress a) => a.id == id)) {
      return;
    }
    _selected[accountKey] = id;
    notifyListeners();
    _persist();
  }

  void remove(String accountKey, String id) {
    final int before = _addresses.length;
    _addresses.removeWhere(
      (DeliveryAddress address) =>
          address.id == id && _owner[address.id] == accountKey,
    );
    if (_addresses.length == before) {
      return;
    }
    _owner.remove(id);
    if (_selected[accountKey] == id) {
      final List<DeliveryAddress> rest = forAccount(accountKey);
      if (rest.isEmpty) {
        _selected.remove(accountKey);
      } else {
        _selected[accountKey] = rest.first.id;
      }
    }
    notifyListeners();
    _persist();
  }

  /// Used by tests and by a full local reset.
  void clear() {
    _addresses.clear();
    _owner.clear();
    _selected.clear();
    notifyListeners();
    _persist();
  }

  /// Owner account of each address, kept beside the address list.
  final Map<String, String> _owner = <String, String>{};

  void _persist() {
    LocalStorage.write(
      LocalStorage.addressesKey,
      jsonEncode(<String, dynamic>{
        'addresses': _addresses
            .map(
              (DeliveryAddress address) => <String, dynamic>{
                ...address.toJson(),
                'accountKey': _owner[address.id] ?? '',
              },
            )
            .toList(growable: false),
        'selected': _selected,
      }),
    );
  }

  void _restore() {
    final String? raw = LocalStorage.read(LocalStorage.addressesKey);
    if (raw == null || raw.isEmpty) {
      return;
    }
    try {
      final Map<String, dynamic> decoded = Map<String, dynamic>.from(
        jsonDecode(raw) as Map<dynamic, dynamic>,
      );
      final List<dynamic> list =
          decoded['addresses'] as List<dynamic>? ?? const <dynamic>[];
      for (final dynamic entry in list) {
        if (entry is! Map<dynamic, dynamic>) {
          continue;
        }
        final Map<String, dynamic> json = Map<String, dynamic>.from(entry);
        final String owner = '${json['accountKey'] ?? ''}';
        final DeliveryAddress address = DeliveryAddress.fromJson(json);
        if (address.id.isEmpty) {
          continue;
        }
        _addresses.add(address);
        if (owner.isNotEmpty) {
          _owner[address.id] = owner;
        }
      }
      final Map<dynamic, dynamic> selected =
          decoded['selected'] as Map<dynamic, dynamic>? ??
          const <dynamic, dynamic>{};
      selected.forEach((dynamic key, dynamic value) {
        _selected['$key'] = '$value';
      });
    } on Object catch (error) {
      debugPrint('Addresses restore failed: $error');
    }
  }
}
