import 'package:flutter/material.dart';
import '../../../core/constants/app_constants.dart';
import '../../catalog/models/product.dart';
import '../models/cart_item.dart';

/// Manages shopping cart items, Dealer bulk minimum qty = 5 enforcement,
/// referral bonus redemption, and GST/Total calculation.
class CartProvider extends ChangeNotifier {
  final Map<String, CartItem> _items = {};
  bool _isApprovedDealer = false;
  bool _applyBonus = false;
  double _availableBonus = 0.0;

  List<CartItem> get items => _items.values.toList(growable: false);
  bool get isEmpty => _items.isEmpty;
  int get itemCount => _items.length;
  int get totalUnits =>
      _items.values.fold<int>(0, (sum, item) => sum + item.quantity);
  bool get isApprovedDealer => _isApprovedDealer;
  bool get applyBonus => _applyBonus;

  void syncUserContext({
    required bool isApprovedDealer,
    required double availableBonus,
  }) {
    var changed = false;
    if (_isApprovedDealer != isApprovedDealer) {
      _isApprovedDealer = isApprovedDealer;
      for (final key in _items.keys.toList()) {
        final item = _items[key]!;
        final minQty =
            isApprovedDealer ? AppConstants.dealerMinBulkQty : 1;
        _items[key] = item.copyWith(
          isApprovedDealer: isApprovedDealer,
          quantity: item.quantity < minQty ? minQty : item.quantity,
        );
      }
      changed = true;
    }
    if (_availableBonus != availableBonus) {
      _availableBonus = availableBonus;
      if (_availableBonus <= 0) {
        _applyBonus = false;
      }
      changed = true;
    }
    if (changed) notifyListeners();
  }

  double get totalMrp => _items.values.fold<double>(0.0, (sum, item) {
        final unitMrp = item.isApprovedDealer
            ? item.product.retailPrice
            : (item.product.retailPrice * 1.25).roundToDouble();
        return sum + (unitMrp * item.quantity);
      });

  double get mrpSavings =>
      (totalMrp - subtotal).clamp(0.0, double.infinity);

  double get subtotal =>
      _items.values.fold<double>(0.0, (sum, item) => sum + item.lineTotal);

  double get gstAmount => subtotal * AppConstants.gstRate;

  double get preBonusTotal => subtotal + gstAmount;

  double get bonusDiscount {
    if (!_applyBonus || _availableBonus <= 0 || preBonusTotal <= 0) {
      return 0.0;
    }
    // Cap wallet bonus discount at 50% of order total or available balance.
    final cap = preBonusTotal * 0.50;
    return _availableBonus < cap ? _availableBonus : cap;
  }

  double get grandTotal => (preBonusTotal - bonusDiscount).clamp(0.0, double.infinity);

  void toggleBonus(bool value) {
    _applyBonus = value && _availableBonus > 0;
    notifyListeners();
  }

  /// Adds [product] respecting Dealer bulk minimum quantity (5) when approved.
  int addProduct(Product product, {int? quantity}) {
    final minQty = product.minOrderQty(isApprovedDealer: _isApprovedDealer);
    final existing = _items[product.id];

    if (existing != null) {
      final addQty = quantity ?? 1;
      final nextQty = existing.quantity + addQty;
      _items[product.id] = existing.copyWith(
        quantity: nextQty < minQty ? minQty : nextQty,
      );
      notifyListeners();
      return _items[product.id]!.quantity;
    }

    final initialQty = quantity != null && quantity >= minQty ? quantity : minQty;
    _items[product.id] = CartItem(
      product: product,
      quantity: initialQty,
      isApprovedDealer: _isApprovedDealer,
    );
    notifyListeners();
    return initialQty;
  }

  void incrementQuantity(String productId) {
    final item = _items[productId];
    if (item == null) return;
    _items[productId] = item.copyWith(quantity: item.quantity + 1);
    notifyListeners();
  }

  /// Decrements quantity; removes item if dropping below minimum bulk qty.
  void decrementQuantity(String productId) {
    final item = _items[productId];
    if (item == null) return;
    final nextQty = item.quantity - 1;
    if (nextQty < item.minQuantity) {
      _items.remove(productId);
    } else {
      _items[productId] = item.copyWith(quantity: nextQty);
    }
    notifyListeners();
  }

  void removeItem(String productId) {
    if (_items.remove(productId) != null) {
      notifyListeners();
    }
  }

  void clear() {
    _items.clear();
    _applyBonus = false;
    notifyListeners();
  }
}
