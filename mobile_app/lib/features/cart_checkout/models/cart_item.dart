import '../../catalog/models/product.dart';

/// Represents a single line item in the AquaPure shopping cart.
class CartItem {
  final Product product;
  final int quantity;
  final bool isApprovedDealer;

  const CartItem({
    required this.product,
    required this.quantity,
    required this.isApprovedDealer,
  });

  double get unitPrice =>
      product.effectivePrice(isApprovedDealer: isApprovedDealer);

  int get minQuantity =>
      product.minOrderQty(isApprovedDealer: isApprovedDealer);

  double get lineTotal => unitPrice * quantity;

  CartItem copyWith({
    int? quantity,
    bool? isApprovedDealer,
  }) {
    return CartItem(
      product: product,
      quantity: quantity ?? this.quantity,
      isApprovedDealer: isApprovedDealer ?? this.isApprovedDealer,
    );
  }

  Map<String, dynamic> toOrderItemMap() {
    return {
      'productId': product.id,
      'name': product.name,
      'category': product.category,
      'imageUrl': product.imageUrl,
      'quantity': quantity,
      'unitPrice': unitPrice,
      'lineTotal': lineTotal,
      'pricingTier': isApprovedDealer ? 'wholesale' : 'retail',
    };
  }
}
