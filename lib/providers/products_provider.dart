import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/product.dart';
import '../services/catalog_repository.dart';
import '../services/connectivity_service.dart';
import '../services/local_storage.dart';

enum CatalogStatus { idle, loading, success, error }

enum CatalogSort {
  popular('Popular'),
  priceAsc('Price: low to high'),
  priceDesc('Price: high to low'),
  rating('Top rated');

  const CatalogSort(this.label);

  final String label;
}

/// Fetches the catalog and owns every filter/search field.
///
/// Screen state contract:
///   idle/loading -> spinner
///   error        -> message + Retry
///   success      -> feed (possibly empty -> empty state)
class ProductsProvider extends ChangeNotifier {
  ProductsProvider({
    CatalogRepository? repository,
    this.connectivity,
  }) : _repository = repository ?? CatalogRepository() {
    connectivity?.addListener(_handleConnectivityChange);
  }

  final CatalogRepository _repository;
  final ConnectivityService? connectivity;

  bool _disposed = false;

  CatalogStatus _status = CatalogStatus.idle;
  String? _errorMessage;
  List<Product> _products = const <Product>[];
  bool _fromCache = false;

  String _searchText = '';
  String _query = '';
  ProductCategory? _category;
  String? _brand;
  CatalogSort _sort = CatalogSort.popular;
  Timer? _debounce;

  CatalogStatus get status => _status;
  String? get errorMessage => _errorMessage;
  bool get fromCache => _fromCache;

  String get searchText => _searchText;
  String get query => _query;
  ProductCategory? get category => _category;
  String? get brand => _brand;
  CatalogSort get sort => _sort;

  bool get isLoading => _status == CatalogStatus.loading;
  bool get hasData => _products.isNotEmpty;

  List<String> get brands {
    final Set<String> values = _products.map((Product p) => p.brand).toSet()
      ..remove('');
    return values.toList(growable: false)..sort();
  }

  /// Products after search + filters + sort.
  List<Product> get visibleProducts {
    final String q = _query.trim().toLowerCase();
    Iterable<Product> result = _products;

    if (_category != null) {
      result = result.where((Product p) => p.category == _category);
    }
    if (_brand != null) {
      result = result.where((Product p) => p.brand == _brand);
    }
    if (q.isNotEmpty) {
      result = result.where((Product p) {
        final String haystack =
            '${p.title} ${p.brand} ${p.category.label} ${p.specs.join(' ')}'
                .toLowerCase();
        return haystack.contains(q);
      });
    }

    final List<Product> list = result.toList(growable: false);
    switch (_sort) {
      case CatalogSort.priceAsc:
        list.sort((Product a, Product b) => a.price.compareTo(b.price));
      case CatalogSort.priceDesc:
        list.sort((Product a, Product b) => b.price.compareTo(a.price));
      case CatalogSort.rating:
        list.sort((Product a, Product b) => b.rating.compareTo(a.rating));
      case CatalogSort.popular:
        list.sort((Product a, Product b) => b.soldCount.compareTo(a.soldCount));
    }
    return list;
  }

  List<Product> get featured {
    final List<Product> list = List<Product>.from(_products)
      ..sort((Product a, Product b) {
        final int rank = a.featuredRank.compareTo(b.featuredRank);
        return rank == 0 ? b.rating.compareTo(a.rating) : rank;
      });
    return list.take(5).toList(growable: false);
  }

  List<Product> get saleProducts =>
      _products.where((Product p) => p.isSale).toList(growable: false);

  List<Product> byCategory(ProductCategory category, {int limit = 6}) => _products
      .where((Product p) => p.category == category)
      .take(limit)
      .toList(growable: false);

  List<Product> similarTo(Product product, {int limit = 6}) {
    final List<Product> same = _products
        .where((Product p) => p.id != product.id && p.category == product.category)
        .toList(growable: false);
    if (same.isNotEmpty) {
      return same.take(limit).toList(growable: false);
    }
    return _products
        .where((Product p) => p.id != product.id)
        .take(limit)
        .toList(growable: false);
  }

  Product? byId(String id) {
    for (final Product product in _products) {
      if (product.id == id) {
        return product;
      }
    }
    return null;
  }

  /// Loads the catalog. Uses the on-disk cache for an instant first frame,
  /// then optionally refreshes over the network.
  Future<void> load({bool force = false}) async {
    if (_status == CatalogStatus.loading) {
      return;
    }

    if (_products.isEmpty) {
      final CatalogSnapshot? cached = _repository.cached();
      if (cached != null) {
        _apply(cached, fromCache: true);
      }
    }

    if (_products.isNotEmpty && !force) {
      return;
    }

    _status = _products.isEmpty ? CatalogStatus.loading : _status;
    _errorMessage = null;
    notifyListeners();

    if (connectivity != null) {
      final bool online = await connectivity!.ensureChecked();
      if (!online) {
        _fromCache = _products.isNotEmpty;
        if (_products.isEmpty) {
          _status = CatalogStatus.error;
          _errorMessage =
              'No internet connection. Check your network and try again.';
        } else {
          _status = CatalogStatus.success;
          _errorMessage = 'No internet connection. Showing saved catalog.';
        }
        notifyListeners();
        return;
      }
    }

    try {
      final CatalogSnapshot snapshot = await _repository.fetch();
      _apply(snapshot, fromCache: false);
    } on CatalogException catch (error) {
      _errorMessage = error.message;
      if (_products.isEmpty) {
        _fromCache = false;
        _status = CatalogStatus.error;
      } else {
        // Keep the cached products usable, but mark them as saved/stale so the
        // UI never presents them as freshly loaded live content.
        _fromCache = true;
        _status = CatalogStatus.success;
      }
      notifyListeners();
    } finally {
      if (_status == CatalogStatus.loading) {
        _status = CatalogStatus.success;
      }
      notifyListeners();
    }
  }

  void _handleConnectivityChange() {
    if (_disposed || connectivity == null) {
      return;
    }
    if (connectivity!.isOnline &&
        (_status == CatalogStatus.error ||
            (_products.isNotEmpty && (_fromCache || _errorMessage != null)))) {
      unawaited(load(force: true));
    }
  }

  Future<void> retry() => load(force: true);

  // Filters ---------------------------------------------------------------
  void setCategory(ProductCategory? category) {
    _category = _category == category ? null : category;
    notifyListeners();
  }

  void setBrand(String? brand) {
    _brand = _brand == brand ? null : brand;
    notifyListeners();
  }

  void setSort(CatalogSort sort) {
    _sort = sort;
    notifyListeners();
  }

  /// Debounced live search (350 ms) — the UI updates as you type.
  void onSearchChanged(String value) {
    _searchText = value;
    notifyListeners();
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      _query = value;
      notifyListeners();
      if (value.trim().length > 1) {
        LocalStorage.addRecentSearch(value);
      }
    });
  }

  void clearFilters() {
    _category = null;
    _brand = null;
    _sort = CatalogSort.popular;
    notifyListeners();
  }

  /// Leaves the search screen without leaving a hidden query behind.
  void clearSearch() {
    _debounce?.cancel();
    _searchText = '';
    _query = '';
    notifyListeners();
  }

  bool get hasActiveFilters =>
      _category != null || _brand != null || _query.trim().isNotEmpty;

  int get activeFilterCount =>
      (_category == null ? 0 : 1) +
      (_brand == null ? 0 : 1) +
      (_query.trim().isEmpty ? 0 : 1);

  void _apply(CatalogSnapshot snapshot, {required bool fromCache}) {
    _products = snapshot.products;
    _fromCache = fromCache;
    _status = CatalogStatus.success;
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    connectivity?.removeListener(_handleConnectivityChange);
    _debounce?.cancel();
    super.dispose();
  }
}
