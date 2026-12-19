import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/pinch_zoom_lightbox.dart';
import '../../../core/widgets/staggered_item.dart';
import '../../auth/models/app_user.dart';
import '../../auth/providers/auth_provider.dart';
import '../../catalog/screens/product_detail_screen.dart';
import '../models/cart_item.dart';
import '../providers/cart_provider.dart';
import 'checkout_screen.dart';

/// Full-Width Flipkart-Style Cart Screen:
/// - Desktop (`>= 800px`): `flex: 65` Left Column (Delivery Location bar,
///   Cart item cards with Zoom pill + `Qty: - N +` pill + `Save for later |
///   Remove | Buy this now`, Saved-for-later & Coupons) + `flex: 35` Right
///   Sticky Summary Panel (`PRICE DETAILS`, dashed divider, savings banner,
///   trust badge, and `Place Order` bar)
/// - Mobile (`< 800px`): Vertical stack with sticky bottom `Place Order` bar
class CartScreen extends StatefulWidget {
  final bool asPage;

  const CartScreen({super.key, this.asPage = false});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final _couponController = TextEditingController();
  final List<CartItem> _savedForLater = [];
  LatLng _selectedPin =
      const LatLng(AppConstants.defaultLat, AppConstants.defaultLng);
  String _selectedLocationLabel = 'Chennai • 600008';
  String? _couponMessage;

  @override
  void dispose() {
    _couponController.dispose();
    super.dispose();
  }

  void _applyCoupon(CartProvider cart, double bonusAvailable) {
    final code = _couponController.text.trim().toUpperCase();
    if (code.isEmpty) return;

    if (bonusAvailable > 0 &&
        (code.startsWith('AQUA') || code == 'BONUS' || code == 'REFERRAL')) {
      cart.toggleBonus(true);
      setState(() {
        _couponMessage =
            'Wallet bonus applied! Saving ${AppFormatters.inr(cart.bonusDiscount)}.';
      });
    } else {
      setState(() {
        _couponMessage =
            'Code "$code" checked. Use Referral Bonus toggle below for instant discount.';
      });
    }
  }

  void _saveForLater(CartProvider cart, CartItem item) {
    setState(() {
      _savedForLater.removeWhere((e) => e.product.id == item.product.id);
      _savedForLater.add(item);
    });
    cart.removeItem(item.product.id);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${item.product.name} saved for later.'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _moveToCart(CartProvider cart, CartItem item) {
    cart.addProduct(item.product, quantity: item.quantity);
    setState(() {
      _savedForLater.removeWhere((e) => e.product.id == item.product.id);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${item.product.name} moved to cart.'),
        backgroundColor: AppTheme.successGreen,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _openMapLocationPicker() async {
    LatLng tempPin = _selectedPin;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640, maxHeight: 520),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_rounded,
                        color: AppTheme.aquaPrimary,
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Select Delivery Map Pin',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Tap anywhere on the map to set your installation pin.',
                    style: TextStyle(fontSize: 12.5, color: Color(0xFF475569)),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: FlutterMap(
                        options: MapOptions(
                          initialCenter: tempPin,
                          initialZoom: 13.0,
                          onTap: (_, point) =>
                              setDialogState(() => tempPin = point),
                        ),
                        children: [
                          TileLayer(
                            urlTemplate: AppConstants.mapTileUrl,
                            userAgentPackageName: 'com.aquapure.mobile',
                          ),
                          MarkerLayer(
                            markers: [
                              Marker(
                                point: tempPin,
                                width: 44,
                                height: 44,
                                child: const Icon(
                                  Icons.location_pin,
                                  color: Colors.redAccent,
                                  size: 40,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Pin: ${tempPin.latitude.toStringAsFixed(4)}, ${tempPin.longitude.toStringAsFixed(4)}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.ctaOrange,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () {
                          setState(() {
                            _selectedPin = tempPin;
                            _selectedLocationLabel =
                                'Pinned (${tempPin.latitude.toStringAsFixed(3)}, ${tempPin.longitude.toStringAsFixed(3)})';
                          });
                          Navigator.of(ctx).pop();
                        },
                        child: const Text(
                          'Confirm Pin',
                          style: TextStyle(fontWeight: FontWeight.w900),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openCheckout() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const CheckoutScreen()),
    );
  }

  int _reviewCountFor(String id) {
    final base = id.codeUnits.fold<int>(0, (a, b) => a + b);
    return 420 + (base * 17) % 2800;
  }

  String _formatCount(int count) {
    final str = count.toString();
    if (str.length <= 3) return str;
    return '${str.substring(0, str.length - 3)},${str.substring(str.length - 3)}';
  }

  Widget _buildDeliveryBar(AppUser? user, CartProvider cart, bool isDark) {
    final deliverTitle = user != null
        ? 'Deliver to: ${user.name} • $_selectedLocationLabel'
        : 'Deliver to: $_selectedLocationLabel';

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkBgEnd : Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.12)
              : const Color(0xFFE2E8F0),
        ),
      ),
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_rounded,
                      size: 17,
                      color: AppTheme.aquaPrimary,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        deliverTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                  ],
                ),
                if (cart.isApprovedDealer) ...[
                  const SizedBox(height: 4),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppTheme.successGreen.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'APPROVED DEALER BULK PRICING (-30% • MIN QTY 5)',
                      style: TextStyle(
                        color: AppTheme.successGreen,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor:
                  isDark ? AppTheme.aquaMint : AppTheme.aquaPrimary,
              side: BorderSide(
                color: isDark ? Colors.white24 : const Color(0xFFE2E8F0),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
            onPressed: _openMapLocationPicker,
            icon: const Icon(Icons.pin_drop_outlined, size: 16),
            label: const Text(
              'Change / Map Pin',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCartItemCard(
    CartProvider cart,
    CartItem item,
    int index,
    bool isDark,
  ) {
    final p = item.product;
    final unitMrp = item.isApprovedDealer
        ? p.retailPrice
        : (p.retailPrice * 1.35).roundToDouble();
    final lineMrp = unitMrp * item.quantity;
    final discountPct = item.isApprovedDealer ? 30 : 26;
    final reviews = _formatCount(_reviewCountFor(p.id));
    final dividerColor = isDark
        ? Colors.white.withValues(alpha: 0.1)
        : const Color(0xFFE2E8F0);
    final heroTag = 'cart-hero-${p.id}';

    return StaggeredItem(
      index: index,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: isDark ? AppTheme.darkBgEnd : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: dividerColor),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Left: 90x90 Image + Zoom Pill + Qty Stepper Pill
                  SizedBox(
                    width: 98,
                    child: Column(
                      children: [
                        GestureDetector(
                          onTap: () => PinchZoomLightbox.open(
                            context,
                            imageUrl: p.imageUrl,
                            title: p.name,
                            category: p.category,
                            heroTag: heroTag,
                          ),
                          child: Container(
                            width: 90,
                            height: 90,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: const Color(0xFFE2E8F0)),
                            ),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.all(6),
                                  child: Hero(
                                    tag: heroTag,
                                    child: Image.network(
                                      p.imageUrl,
                                      fit: BoxFit.contain,
                                      errorBuilder: (_, __, ___) =>
                                          const Center(
                                        child: Icon(
                                          Icons.water_drop,
                                          size: 48,
                                          color: Color(0xFF0284C7),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  bottom: 4,
                                  left: 4,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 5,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          Colors.black.withValues(alpha: 0.65),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Text(
                                      '🔍 Zoom',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          height: 30,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: isDark
                                  ? Colors.white24
                                  : const Color(0xFFE2E8F0),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              InkWell(
                                onTap: () => cart.decrementQuantity(p.id),
                                child: const Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 6),
                                  child: Icon(Icons.remove_rounded, size: 15),
                                ),
                              ),
                              Text(
                                'Qty: ${item.quantity}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 11.5,
                                ),
                              ),
                              InkWell(
                                onTap: () => cart.incrementQuantity(p.id),
                                child: const Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 6),
                                  child: Icon(Icons.add_rounded, size: 15),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  // Right: Title, Specs, Rating + Assured, Discount/MRP/Price, Delivery
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        InkWell(
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => ProductDetailScreen(product: p),
                            ),
                          ),
                          child: Text(
                            p.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                              height: 1.25,
                            ),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${p.category} • ${p.stages}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: Color(0xFF475569),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: List.generate(
                                5,
                                (i) => Icon(
                                  i < p.rating.round()
                                      ? Icons.star_rounded
                                      : Icons.star_outline_rounded,
                                  size: 14.5,
                                  color: AppTheme.successGreen,
                                ),
                              ),
                            ),
                            Text(
                              '${p.rating.toStringAsFixed(1)} ($reviews)',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.successGreen,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.aquaPrimary
                                    .withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.verified_rounded,
                                    size: 12,
                                    color: AppTheme.aquaPrimary,
                                  ),
                                  SizedBox(width: 3),
                                  Text(
                                    'AquaPure Assured',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.aquaPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              '↓ $discountPct%',
                              style: const TextStyle(
                                color: AppTheme.successGreen,
                                fontWeight: FontWeight.w900,
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              AppFormatters.inr(lineMrp),
                              style: const TextStyle(
                                fontSize: 13.5,
                                decoration: TextDecoration.lineThrough,
                                color: Color(0xFF64748B),
                              ),
                            ),
                            Text(
                              AppFormatters.inr(item.lineTotal),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15.5,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Free Installation & Delivery by Tomorrow',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: isDark
                                ? AppTheme.aquaMint
                                : const Color(0xFF475569),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: dividerColor),
            // 3-Part Bottom Action Row
            SizedBox(
              height: 38,
              child: Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => _saveForLater(cart, item),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.archive_outlined, size: 16),
                          SizedBox(width: 6),
                          Text(
                            'Save for later',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  VerticalDivider(width: 1, color: dividerColor),
                  Expanded(
                    child: InkWell(
                      onTap: () => cart.removeItem(p.id),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.delete_outline_rounded, size: 16),
                          SizedBox(width: 6),
                          Text(
                            'Remove',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  VerticalDivider(width: 1, color: dividerColor),
                  Expanded(
                    child: InkWell(
                      onTap: _openCheckout,
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.flash_on_rounded,
                            size: 16,
                            color: AppTheme.ctaOrange,
                          ),
                          SizedBox(width: 5),
                          Text(
                            'Buy this now',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 12.5,
                              color: AppTheme.ctaOrange,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSavedForLaterSection(CartProvider cart, bool isDark) {
    if (_savedForLater.isEmpty) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkBgEnd : Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.12)
              : const Color(0xFFE2E8F0),
        ),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Saved for Later (${_savedForLater.length})',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
          ),
          const Divider(height: 16),
          ..._savedForLater.map(
            (saved) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${saved.product.name} (${AppFormatters.inr(saved.unitPrice)})',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  TextButton(
                    onPressed: () => _moveToCart(cart, saved),
                    child: const Text('Move to Cart'),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 18),
                    onPressed: () => setState(() {
                      _savedForLater.removeWhere(
                        (e) => e.product.id == saved.product.id,
                      );
                    }),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCouponCard(CartProvider cart, double bonusAvailable, bool isDark) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkBgEnd : Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.12)
              : const Color(0xFFE2E8F0),
        ),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _couponController,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    hintText: 'Referral / Coupon code',
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: () => _applyCoupon(cart, bonusAvailable),
                child: const Text('Apply'),
              ),
            ],
          ),
          if (_couponMessage != null) ...[
            const SizedBox(height: 6),
            Text(
              _couponMessage!,
              style: const TextStyle(
                fontSize: 11.5,
                color: AppTheme.aquaPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          if (bonusAvailable > 0)
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: Text(
                'Redeem Referral Bonus (${AppFormatters.inr(bonusAvailable)})',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                ),
              ),
              value: cart.applyBonus,
              onChanged: cart.toggleBonus,
            ),
        ],
      ),
    );
  }

  Widget _buildStickySummaryPanel(
    CartProvider cart,
    bool isDark, {
    bool showDesktopPlaceOrder = true,
  }) {
    final mrpTotal = cart.items.fold<double>(
      0.0,
      (sum, item) {
        final unitMrp = item.isApprovedDealer
            ? item.product.retailPrice
            : (item.product.retailPrice * 1.35).roundToDouble();
        return sum + (unitMrp * item.quantity);
      },
    );
    final productDiscount =
        (mrpTotal - cart.subtotal).clamp(0.0, double.infinity);
    final totalSavings = productDiscount + cart.bonusDiscount;
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.12)
        : const Color(0xFFE2E8F0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          decoration: BoxDecoration(
            color: isDark ? AppTheme.darkBgEnd : Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: borderColor),
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'PRICE DETAILS',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                  color: isDark
                      ? AppTheme.darkTextSecondary
                      : const Color(0xFF475569),
                ),
              ),
              const Divider(height: 20),
              _BillRow(
                'Price (${cart.totalUnits} ${cart.totalUnits == 1 ? 'item' : 'items'})',
                AppFormatters.inr(mrpTotal),
              ),
              _BillRow(
                'Product Discount',
                '- ${AppFormatters.inr(productDiscount)}',
                valueColor: AppTheme.successGreen,
              ),
              _BillRow('GST (18% Tax)', AppFormatters.inr(cart.gstAmount)),
              const _BillRow(
                'Free Installation & Delivery',
                'FREE',
                valueColor: AppTheme.successGreen,
              ),
              const _BillRow(
                'Platform / Protection Fee',
                '₹0 Free',
                valueColor: AppTheme.successGreen,
              ),
              if (cart.bonusDiscount > 0)
                _BillRow(
                  'Referral Bonus',
                  '- ${AppFormatters.inr(cart.bonusDiscount)}',
                  valueColor: AppTheme.successGreen,
                ),
              const SizedBox(height: 10),
              SizedBox(
                height: 1,
                width: double.infinity,
                child: CustomPaint(
                  painter: _DashedLinePainter(color: borderColor),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Total Amount',
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17),
                  ),
                  Text(
                    AppFormatters.inr(cart.grandTotal),
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 18.5,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF064E3B).withValues(alpha: 0.55)
                      : const Color(0xFFDCFCE7),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  "🎉 You'll save ${AppFormatters.inr(totalSavings)} on this order!",
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: isDark
                        ? const Color(0xFF6EE7B7)
                        : const Color(0xFF15803D),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Row(
            children: [
              Icon(
                Icons.verified_user_rounded,
                size: 20,
                color: isDark ? AppTheme.aquaMint : const Color(0xFF475569),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Safe and secure payments via Razorpay. 100% Genuine AquaPure Products.',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isDark
                        ? AppTheme.darkTextSecondary
                        : const Color(0xFF475569),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (showDesktopPlaceOrder) ...[
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: isDark ? AppTheme.darkBgEnd : Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: borderColor),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppFormatters.inr(cart.grandTotal),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        'Total Payable',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: isDark
                              ? AppTheme.darkTextSecondary
                              : const Color(0xFF475569),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  height: 46,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.ctaOrange,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 26),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: _openCheckout,
                    child: const Text(
                      'Place Order',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 14.5,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final cart = context.watch<CartProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bonusAvailable = user?.bonusBalance ?? 0.0;
    final isDesktop = MediaQuery.sizeOf(context).width >= 800;

    final body = cart.isEmpty
        ? Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        GlassCard(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.shopping_bag_outlined,
                                size: 64,
                                color: AppTheme.aquaPrimary,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Your AquaPure Cart is Empty',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                cart.isApprovedDealer
                                    ? 'Approved Dealer pricing (-30%) with minimum bulk qty 5 is active.'
                                    : 'Explore 52+ RO purifiers, filters, and genuine spares to add items.',
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        _buildSavedForLaterSection(cart, isDark),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          )
        : isDesktop
            ? Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 65,
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.only(right: 4, bottom: 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildDeliveryBar(user, cart, isDark),
                            const SizedBox(height: 12),
                            ...List.generate(
                              cart.items.length,
                              (idx) => _buildCartItemCard(
                                cart,
                                cart.items[idx],
                                idx,
                                isDark,
                              ),
                            ),
                            _buildSavedForLaterSection(cart, isDark),
                            _buildCouponCard(cart, bonusAvailable, isDark),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      flex: 35,
                      child: SingleChildScrollView(
                        child: _buildStickySummaryPanel(cart, isDark),
                      ),
                    ),
                  ],
                ),
              )
            : Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 14,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildDeliveryBar(user, cart, isDark),
                          const SizedBox(height: 12),
                          ...List.generate(
                            cart.items.length,
                            (idx) => _buildCartItemCard(
                              cart,
                              cart.items[idx],
                              idx,
                              isDark,
                            ),
                          ),
                          _buildSavedForLaterSection(cart, isDark),
                          _buildCouponCard(cart, bonusAvailable, isDark),
                          const SizedBox(height: 12),
                          _buildStickySummaryPanel(
                            cart,
                            isDark,
                            showDesktopPlaceOrder: false,
                          ),
                        ],
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                    decoration: BoxDecoration(
                      color: isDark ? AppTheme.darkBgEnd : Colors.white,
                      border: Border(
                        top: BorderSide(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.08)
                              : const Color(0xFFE2E8F0),
                        ),
                      ),
                    ),
                    child: SafeArea(
                      top: false,
                      child: Row(
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text(
                                'Total Amount',
                                style: TextStyle(fontSize: 11),
                              ),
                              Text(
                                AppFormatters.inr(cart.grandTotal),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 18,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: SizedBox(
                              height: 46,
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppTheme.ctaOrange,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                onPressed: _openCheckout,
                                child: const Text(
                                  'Place Order',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 14.5,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );

    if (widget.asPage) {
      return Scaffold(
        appBar: AppBar(
          title: Text('My Cart (${cart.totalUnits} items)'),
        ),
        body: body,
      );
    }

    return body;
  }
}

class _BillRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _BillRow(this.label, this.value, {this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  final Color color;

  _DashedLinePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    const dashWidth = 5.0;
    const dashSpace = 4.0;
    double x = 0;
    while (x < size.width) {
      canvas.drawLine(Offset(x, 0), Offset(x + dashWidth, 0), paint);
      x += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant _DashedLinePainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
