import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../../core/constants/app_constants.dart';
import '../models/product.dart';
import '../services/product_seeder_service.dart';

enum ProductSortOption {
  popularity('Sort by Popularity'),
  priceLowToHigh('Price: Low to High'),
  priceHighToLow('Price: High to Low'),
  rating45Plus('Rating: 4.5★ & Above'),
  rating40Plus('Rating: 4.0★ & Above');

  final String label;
  const ProductSortOption(this.label);
}

/// Provides live Firestore products stream, category filters, search,
/// Flipkart-style sorting, and quick filter chips.
class CatalogProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final ProductSeederService _seeder = ProductSeederService();

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _productsSub;

  List<Product> _products = [];
  String _selectedCategory = 'All';
  String _searchQuery = '';
  ProductSortOption _sortOption = ProductSortOption.popularity;
  bool _inStockOnly = false;
  bool _dealerWholesaleOnly = false;
  bool _underTenThousand = false;
  bool _roUvCopperOnly = false;
  bool _isLoading = true;
  bool _seedAttempted = false;
  String? _error;

  static const List<String> categories = [
    'All',
    'RO Purifiers',
    'Copper RO',
    'Water Dispensers',
    'Booster Pumps',
    'Filters & Spares',
  ];

  CatalogProvider() {
    _initCatalog();
  }

  List<Product> get allProducts => _products;
  String get selectedCategory => _selectedCategory;
  String get searchQuery => _searchQuery;
  ProductSortOption get sortOption => _sortOption;
  bool get inStockOnly => _inStockOnly;
  bool get dealerWholesaleOnly => _dealerWholesaleOnly;
  bool get underTenThousand => _underTenThousand;
  bool get roUvCopperOnly => _roUvCopperOnly;
  bool get hasActiveFilters =>
      _inStockOnly ||
      _dealerWholesaleOnly ||
      _underTenThousand ||
      _roUvCopperOnly ||
      _sortOption != ProductSortOption.popularity;
  bool get isLoading => _isLoading;
  String? get error => _error;

  List<Product> get filteredProducts =>
      filteredProductsFor(isApprovedDealer: false);

  List<Product> filteredProductsFor({required bool isApprovedDealer}) {
    final q = _searchQuery.trim().toLowerCase();
    final list = _products.where((p) {
      final combined =
          '${p.name} ${p.stages} ${p.description} ${p.specs.join(' ')}'
              .toLowerCase();
      final isFilterKit = (p.category == 'Filters & Spares' ||
              p.category == 'Filters' ||
              p.category == 'Filter Kits') &&
          (p.name.toLowerCase().contains('kit') ||
              p.name.toLowerCase().contains('membrane') ||
              p.name.toLowerCase().contains('sediment') ||
              p.name.toLowerCase().contains('alkaline') ||
              p.name.toLowerCase().contains('duo') ||
              p.name.toLowerCase().contains('carbon') ||
              p.name.toLowerCase().contains('filter'));

      bool matchesCategory;
      switch (_selectedCategory) {
        case 'All':
          matchesCategory = true;
          break;
        case 'RO Purifiers':
          matchesCategory = p.category == 'RO Purifiers' ||
              p.category == 'RO+UV Systems' ||
              p.category == 'Water Purifiers';
          break;
        case 'UV+UF':
          matchesCategory = combined.contains('uv') || combined.contains('uf');
          break;
        case 'Copper RO':
          matchesCategory =
              p.category == 'Copper RO' || combined.contains('copper');
          break;
        case 'Dispensers':
        case 'Water Dispensers':
          matchesCategory = p.category == 'Water Dispensers' ||
              p.category == 'Dispensers';
          break;
        case 'Booster Pumps':
          matchesCategory = p.category == 'Booster Pumps';
          break;
        case 'Filter Kits':
          matchesCategory = isFilterKit;
          break;
        case 'Spares':
          matchesCategory = p.category == 'Spares' ||
              ((p.category == 'Filters & Spares' || p.category == 'Filters') &&
                  (!isFilterKit ||
                      p.name.toLowerCase().contains('tubing') ||
                      p.name.toLowerCase().contains('faucet')));
          break;
        case 'Filters & Spares':
          matchesCategory = p.category == 'Filters & Spares' ||
              p.category == 'Filters' ||
              p.category == 'Spares';
          break;
        default:
          matchesCategory = p.category == _selectedCategory;
      }

      final matchesQuery = q.isEmpty ||
          p.name.toLowerCase().contains(q) ||
          p.category.toLowerCase().contains(q) ||
          p.stages.toLowerCase().contains(q) ||
          p.description.toLowerCase().contains(q);

      if (!matchesCategory || !matchesQuery) return false;

      if (_inStockOnly && p.stock <= 0) return false;
      if (_dealerWholesaleOnly && p.stock < 20) return false;

      final price = p.effectivePrice(isApprovedDealer: isApprovedDealer);
      if (_underTenThousand && price > 10000) return false;

      if (_roUvCopperOnly) {
        final text =
            '${p.name} ${p.stages} ${p.description} ${p.specs.join(' ')}'
                .toLowerCase();
        if (!(text.contains('ro') &&
            text.contains('uv') &&
            text.contains('copper'))) {
          return false;
        }
      }

      if (_sortOption == ProductSortOption.rating45Plus && p.rating < 4.5) {
        return false;
      }
      if (_sortOption == ProductSortOption.rating40Plus && p.rating < 4.0) {
        return false;
      }

      return true;
    }).toList();

    switch (_sortOption) {
      case ProductSortOption.popularity:
        list.sort((a, b) => a.id.compareTo(b.id));
        break;
      case ProductSortOption.priceLowToHigh:
        list.sort((a, b) => a
            .effectivePrice(isApprovedDealer: isApprovedDealer)
            .compareTo(b.effectivePrice(isApprovedDealer: isApprovedDealer)));
        break;
      case ProductSortOption.priceHighToLow:
        list.sort((a, b) => b
            .effectivePrice(isApprovedDealer: isApprovedDealer)
            .compareTo(a.effectivePrice(isApprovedDealer: isApprovedDealer)));
        break;
      case ProductSortOption.rating45Plus:
      case ProductSortOption.rating40Plus:
        list.sort((a, b) => b.rating.compareTo(a.rating));
        break;
    }

    return list;
  }

  Future<void> _initCatalog() async {
    _isLoading = true;
    notifyListeners();

    final localItems = await ProductSeederService.loadSeedItems();
    final localUrlsById = <String, String>{
      for (final item in localItems)
        if ((item['id'] as String?) != null &&
            (item['imageUrl'] as String? ?? '').isNotEmpty)
          item['id'] as String: item['imageUrl'] as String,
    };

    if (localItems.isNotEmpty) {
      _products =
          localItems.map((e) => Product.fromMap(e)).toList(growable: false);
      _isLoading = false;
      notifyListeners();
    }

    try {
      if (!_seedAttempted) {
        _seedAttempted = true;
        await _seeder.seedIfEmpty(forceSync: true);
      }
    } catch (e) {
      _error = 'Could not sync Firestore catalog: $e';
      if (_products.isEmpty && localItems.isNotEmpty) {
        _products =
            localItems.map((e) => Product.fromMap(e)).toList(growable: false);
      }
    }

    _productsSub?.cancel();
    _productsSub = _firestore
        .collection(AppConstants.productsCollection)
        .snapshots()
        .listen(
      (snapshot) {
        if (snapshot.docs.isEmpty && _products.isEmpty) {
          _products = localItems
              .map((e) => Product.fromMap(e))
              .toList(growable: false);
        } else if (snapshot.docs.isNotEmpty) {
          _products = snapshot.docs.map((doc) {
            final data = Map<String, dynamic>.from(doc.data());
            final rawUrl = (data['imageUrl'] as String?) ?? '';
            final freshAssetUrl = localUrlsById[doc.id];
            if (freshAssetUrl != null &&
                !rawUrl.contains('aquapure_flipkart_52')) {
              data['imageUrl'] = freshAssetUrl;
            }
            return Product.fromMap(data, docId: doc.id);
          }).toList(growable: false);
          _products.sort((a, b) => a.id.compareTo(b.id));
        }
        _isLoading = false;
        _error = null;
        notifyListeners();
      },
      onError: (Object err) {
        _error = 'Catalog sync warning: $err';
        if (_products.isEmpty) {
          _products = localItems
              .map((e) => Product.fromMap(e))
              .toList(growable: false);
        }
        _isLoading = false;
        notifyListeners();
      },
    );
  }

  Future<void> refreshAndReseed() async {
    _seedAttempted = false;
    await _initCatalog();
  }

  void setCategory(String category) {
    if (_selectedCategory == category) return;
    _selectedCategory = category;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setSortOption(ProductSortOption option) {
    if (_sortOption == option) return;
    _sortOption = option;
    notifyListeners();
  }

  void toggleInStockOnly() {
    _inStockOnly = !_inStockOnly;
    notifyListeners();
  }

  void toggleDealerWholesaleOnly() {
    _dealerWholesaleOnly = !_dealerWholesaleOnly;
    notifyListeners();
  }

  void toggleUnderTenThousand() {
    _underTenThousand = !_underTenThousand;
    notifyListeners();
  }

  void toggleRoUvCopperOnly() {
    _roUvCopperOnly = !_roUvCopperOnly;
    notifyListeners();
  }

  void clearAllFilters() {
    _selectedCategory = 'All';
    _searchQuery = '';
    _sortOption = ProductSortOption.popularity;
    _inStockOnly = false;
    _dealerWholesaleOnly = false;
    _underTenThousand = false;
    _roUvCopperOnly = false;
    notifyListeners();
  }

  /// Recommends purifier units whose supported TDS range covers [tds].
  List<Product> recommendForTds(int tds, {String? waterSource}) {
    final purifierCategories = {
      'RO Purifiers',
      'Copper RO',
      'RO+UV Systems',
      'Water Purifiers',
    };
    final candidates = _products.where((p) {
      if (!purifierCategories.contains(p.category)) return false;
      if (!p.matchesTds(tds)) return false;

      if (waterSource == 'Borewell' && tds >= 300) {
        return p.category == 'RO Purifiers' ||
            p.category == 'Copper RO' ||
            p.category == 'RO+UV Systems';
      }
      return true;
    }).toList();

    candidates.sort((a, b) {
      if (tds > 300 && a.category != b.category) {
        final aIsRo =
            a.category == 'RO Purifiers' || a.category == 'RO+UV Systems';
        final bIsRo =
            b.category == 'RO Purifiers' || b.category == 'RO+UV Systems';
        if (aIsRo != bIsRo) return aIsRo ? -1 : 1;
      }
      return b.rating.compareTo(a.rating);
    });

    return candidates;
  }

  @override
  void dispose() {
    _productsSub?.cancel();
    super.dispose();
  }
}
