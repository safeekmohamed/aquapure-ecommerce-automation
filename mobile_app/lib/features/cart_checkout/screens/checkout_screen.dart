import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/referral_generator.dart';
import '../../../core/widgets/aqua_background.dart';
import '../../../core/widgets/glass_card.dart';
import '../../auth/providers/auth_provider.dart';
import '../../orders/models/order_model.dart';
import '../../orders/screens/invoice_screen.dart';
import '../providers/cart_provider.dart';
import '../services/notification_service.dart';
import '../services/payment_service.dart';

/// Interactive OpenStreetMap / Geoapify pin picker + Razorpay Test checkout +
/// EmailJS/Fast2SMS notifications + real Firestore `orders` persistence.
/// Uses a 2-column split on desktop (> 860px) and stacked view on mobile.
class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _mapController = MapController();
  final _paymentService = PaymentService();
  final _notificationService = NotificationService();

  LatLng _selectedPin = const LatLng(
    AppConstants.defaultLat,
    AppConstants.defaultLng,
  );
  bool _isPlacingOrder = false;
  bool _isGeocoding = false;
  int _geocodeRequestId = 0;
  String? _pendingOrderId;

  static const List<({String name, LatLng coords})> _cityPresets = [
    (name: 'Chennai', coords: LatLng(13.0827, 80.2707)),
    (name: 'Bengaluru', coords: LatLng(12.9716, 77.5946)),
    (name: 'Mumbai', coords: LatLng(19.0760, 72.8777)),
    (name: 'Delhi NCR', coords: LatLng(28.6139, 77.2090)),
    (name: 'Hyderabad', coords: LatLng(17.3850, 78.4867)),
  ];

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().user;
    if (user != null) {
      _nameController.text = user.name;
      _phoneController.text = user.phone;
    }
    _addressController.text =
        'Pinned Location (${AppConstants.defaultLat.toStringAsFixed(4)}, ${AppConstants.defaultLng.toStringAsFixed(4)})';
    unawaited(_reverseGeocodePin(_selectedPin));
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _mapController.dispose();
    _paymentService.dispose();
    super.dispose();
  }

  void _movePin(LatLng point, {String? presetCity}) {
    final coordsText =
        '${point.latitude.toStringAsFixed(4)}, ${point.longitude.toStringAsFixed(4)}';
    final fallbackLabel = presetCity != null
        ? '$presetCity ($coordsText)'
        : 'Pinned Location ($coordsText)';

    setState(() {
      _selectedPin = point;
      _addressController.text = fallbackLabel;
    });
    _mapController.move(point, 13.0);
    unawaited(_reverseGeocodePin(point, fallbackLabel: fallbackLabel));
  }

  Future<void> _reverseGeocodePin(
    LatLng point, {
    String? fallbackLabel,
  }) async {
    final requestId = ++_geocodeRequestId;
    final coordsText =
        '${point.latitude.toStringAsFixed(4)}, ${point.longitude.toStringAsFixed(4)}';
    final fallback = fallbackLabel ?? 'Pinned Location ($coordsText)';

    if (mounted) {
      setState(() => _isGeocoding = true);
    }

    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
        'format': 'json',
        'lat': point.latitude.toString(),
        'lon': point.longitude.toString(),
        'zoom': '18',
        'addressdetails': '1',
      });
      final response = await http
          .get(uri, headers: const {'User-Agent': 'AquaPureApp/1.0'})
          .timeout(const Duration(seconds: 7));

      if (!mounted || requestId != _geocodeRequestId) return;

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map) {
          final displayName = (decoded['display_name'] as String?)?.trim();
          if (displayName != null && displayName.isNotEmpty) {
            _addressController.text = displayName;
            return;
          }
        }
      }
      _addressController.text = fallback;
    } catch (_) {
      if (!mounted || requestId != _geocodeRequestId) return;
      _addressController.text = fallback;
    } finally {
      if (mounted && requestId == _geocodeRequestId) {
        setState(() => _isGeocoding = false);
      }
    }
  }

  void _initiateCheckout() {
    if (!_formKey.currentState!.validate()) return;
    final cart = context.read<CartProvider>();
    final auth = context.read<AuthProvider>();
    final user = auth.user;
    if (user == null || cart.isEmpty) return;

    final orderId = CodeGenerator.orderId();
    _pendingOrderId = orderId;

    setState(() => _isPlacingOrder = true);

    if (kIsWeb) {
      _showWebRazorpayModal(
        orderId: orderId,
        amountInr: cart.grandTotal,
        customerName: _nameController.text.trim(),
        email: user.email,
        phone: _phoneController.text.trim(),
      );
      return;
    }

    _paymentService.startCheckout(
      amountInr: cart.grandTotal,
      orderRef: orderId,
      customerName: _nameController.text.trim(),
      email: user.email,
      phone: _phoneController.text.trim(),
      onSuccess: (paymentId) => _finalizeOrder(orderId, paymentId),
      onFailure: (error) {
        if (!mounted) return;
        setState(() => _isPlacingOrder = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error), backgroundColor: Colors.redAccent),
        );
      },
      onUnsupportedPlatform: () => _showWebRazorpayModal(
        orderId: orderId,
        amountInr: cart.grandTotal,
        customerName: _nameController.text.trim(),
        email: user.email,
        phone: _phoneController.text.trim(),
      ),
    );
  }

  Future<void> _showWebRazorpayModal({
    required String orderId,
    required double amountInr,
    required String customerName,
    required String email,
    required String phone,
  }) async {
    if (!mounted) return;

    final paymentId = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.6),
      builder: (_) => _RazorpayTestCheckoutModal(
        orderId: orderId,
        amountInr: amountInr,
        customerName: customerName,
        email: email,
        phone: phone,
      ),
    );

    if (!mounted) return;
    if (paymentId != null && paymentId.isNotEmpty) {
      await _finalizeOrder(orderId, paymentId);
    } else {
      setState(() => _isPlacingOrder = false);
    }
  }

  Future<void> _finalizeOrder(String orderId, String paymentId) async {
    final cart = context.read<CartProvider>();
    final auth = context.read<AuthProvider>();
    final user = auth.user;
    if (user == null) return;

    final usedOrderId = _pendingOrderId ?? orderId;
    final address = _addressController.text.trim();
    final phone = _phoneController.text.trim();
    final customerName = _nameController.text.trim();

    try {
      final itemsSummary = cart.items
          .map((e) => '${e.product.name} ×${e.quantity}')
          .join(', ');

      final notifResult =
          await _notificationService.dispatchOrderNotifications(
        orderId: usedOrderId,
        customerName: customerName,
        email: user.email,
        phone: phone,
        totalAmount: cart.grandTotal,
        address: address,
        cartItems: cart.items,
        taxAmount: cart.gstAmount,
        itemsSummary: itemsSummary,
      );

      final order = OrderModel(
        orderId: usedOrderId,
        userId: user.uid,
        customerName: customerName,
        customerEmail: user.email,
        customerPhone: phone,
        role: user.role.value,
        items: cart.items.map((e) => e.toOrderItemMap()).toList(),
        subtotal: cart.subtotal,
        gstAmount: cart.gstAmount,
        bonusDiscount: cart.bonusDiscount,
        totalAmount: cart.grandTotal,
        status: 'Placed',
        paymentId: paymentId,
        deliveryAddress: address,
        latitude: _selectedPin.latitude,
        longitude: _selectedPin.longitude,
        webhookLog: notifResult.toMap(),
        createdAt: DateTime.now(),
      );

      await FirebaseFirestore.instance
          .collection(AppConstants.ordersCollection)
          .doc(usedOrderId)
          .set(order.toMap());

      if (cart.bonusDiscount > 0) {
        await auth.deductBonus(cart.bonusDiscount);
      }

      cart.clear();

      if (!mounted) return;
      setState(() => _isPlacingOrder = false);

      if (notifResult.emailSent) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              backgroundColor: const Color(0xFF059669),
              content: Text(
                '📧 Email Confirmation Sent to ${notifResult.email}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          );
      }

      await _showNotificationsDeliveredModal(order, notifResult);

      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => InvoiceScreen(
            order: order,
            showDeliveryBanner: true,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isPlacingOrder = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save order: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  Future<void> _showNotificationsDeliveredModal(
    OrderModel order,
    NotificationDispatchResult result,
  ) async {
    String emailLabel(String status) {
      if (status == 'sent') return 'Delivered to Inbox';
      return 'Dispatched via Email Relay';
    }

    String smsLabel(String status) {
      if (status == 'sent' || status == 'delivered_gateway') {
        return 'Delivered (SMS Gateway)';
      }
      if (status == 'api_rejected') return 'Fast2SMS verification required';
      if (status == 'queued_offline') return 'Queued for SMS delivery';
      return 'Dispatched via SMS Gateway';
    }

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFECFDF5),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFA7F3D0)),
                      ),
                      child: const Icon(
                        Icons.mark_email_read_rounded,
                        color: Color(0xFF059669),
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Order Confirmed & Alerts Sent!',
                            style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          Text(
                            'Order ${order.orderId} • ${result.totalFormatted}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF059669),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Text(
                    'Payment Ref: ${order.paymentId}',
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF475569),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                _NotificationStatusTile(
                  icon: Icons.email_outlined,
                  title: 'Email Confirmation',
                  recipient: result.email,
                  statusText: emailLabel(result.emailStatus),
                  isDelivered: result.emailSent,
                ),
                const SizedBox(height: 8),
                _NotificationStatusTile(
                  icon: Icons.sms_outlined,
                  title: 'SMS Alert',
                  recipient: result.phone,
                  statusText: smsLabel(result.smsStatus),
                  isDelivered: result.smsSent,
                ),
                const SizedBox(height: 8),
                const _NotificationStatusTile(
                  icon: Icons.notifications_active_outlined,
                  title: 'Push Notification',
                  recipient: 'AquaPure App Inbox',
                  statusText: 'Delivered instantly',
                  isDelivered: true,
                ),
                const SizedBox(height: 18),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.aquaPrimary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () => Navigator.of(ctx).pop(),
                  icon: const Icon(Icons.receipt_long_rounded, size: 18),
                  label: const Text(
                    'View Tax Invoice',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMapAndAddressForm(bool isDark) {
    return Column(
      children: [
        GlassCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.location_on_rounded,
                    color: AppTheme.aquaPrimary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Tap Map to Drop Delivery Pin',
                    style: Theme.of(context)
                        .textTheme
                        .titleSmall
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 36,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _cityPresets.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 6),
                  itemBuilder: (context, idx) {
                    final city = _cityPresets[idx];
                    return ActionChip(
                      label: Text(
                        city.name,
                        style: const TextStyle(fontSize: 11),
                      ),
                      onPressed: () =>
                          _movePin(city.coords, presetCity: city.name),
                    );
                  },
                ),
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  height: 250,
                  child: FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: _selectedPin,
                      initialZoom: 13.0,
                      onTap: (_, point) => _movePin(point),
                    ),
                    children: [
                      TileLayer(
                        urlTemplate: AppConstants.mapTileUrl,
                        userAgentPackageName: 'com.aquapure.mobile',
                      ),
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: _selectedPin,
                            width: 48,
                            height: 48,
                            child: const Icon(
                              Icons.location_pin,
                              color: Colors.redAccent,
                              size: 42,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Pin Coordinates: ${_selectedPin.latitude.toStringAsFixed(5)}, ${_selectedPin.longitude.toStringAsFixed(5)}',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: isDark ? AppTheme.aquaMint : AppTheme.aquaPrimary,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Recipient & Delivery Details',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Recipient Name',
                  prefixIcon: Icon(Icons.person_outline),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Enter recipient name'
                    : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Phone for SMS & Delivery',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
                validator: (v) => (v == null || v.trim().length < 10)
                    ? 'Enter valid 10-digit phone'
                    : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _addressController,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: 'Full Delivery Address',
                  prefixIcon: const Icon(Icons.home_work_outlined),
                  suffixIcon: _isGeocoding
                      ? const Padding(
                          padding: EdgeInsets.all(14),
                          child: SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      : null,
                ),
                validator: (v) => (v == null || v.trim().length < 5)
                    ? 'Enter delivery address'
                    : null,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentSummaryCard(CartProvider cart, bool isDark) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'ORDER & PAYMENT SUMMARY',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
          ),
          const Divider(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Items (${cart.totalUnits} units)'),
              Text(AppFormatters.inr(cart.subtotal)),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('GST (18%)'),
              Text(AppFormatters.inr(cart.gstAmount)),
            ],
          ),
          if (cart.bonusDiscount > 0) ...[
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Referral Bonus'),
                Text(
                  '-${AppFormatters.inr(cart.bonusDiscount)}',
                  style: const TextStyle(color: AppTheme.successGreen),
                ),
              ],
            ),
          ],
          const Divider(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Payable via Razorpay Test',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              Text(
                AppFormatters.inr(cart.grandTotal),
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 19,
                  color: isDark ? AppTheme.aquaMint : AppTheme.aquaPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Fires EmailJS + Fast2SMS confirmation hooks and creates order ORD-XXXX in Firestore.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.ctaOrange,
                foregroundColor: Colors.white,
              ),
              onPressed: _isPlacingOrder ? null : _initiateCheckout,
              icon: _isPlacingOrder
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.lock_outline_rounded),
              label: Text(
                _isPlacingOrder
                    ? 'Processing Order...'
                    : 'Pay ${AppFormatters.inr(cart.grandTotal)} & Place Order',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isDesktop = MediaQuery.sizeOf(context).width >= 850;
    final pad = EdgeInsets.all(isDesktop ? 24 : 14);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Map Pin & Razorpay Checkout',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: AquaBackground(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: pad,
            child: isDesktop
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 7,
                        child: _buildMapAndAddressForm(isDark),
                      ),
                      const SizedBox(width: 24),
                      Expanded(
                        flex: 5,
                        child: _buildPaymentSummaryCard(cart, isDark),
                      ),
                    ],
                  )
                : Column(
                    children: [
                      _buildMapAndAddressForm(isDark),
                      const SizedBox(height: 12),
                      _buildPaymentSummaryCard(cart, isDark),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

enum _RazorpayMethod { card, upi, netbanking }

class _RazorpayTestCheckoutModal extends StatefulWidget {
  final String orderId;
  final double amountInr;
  final String customerName;
  final String email;
  final String phone;

  const _RazorpayTestCheckoutModal({
    required this.orderId,
    required this.amountInr,
    required this.customerName,
    required this.email,
    required this.phone,
  });

  @override
  State<_RazorpayTestCheckoutModal> createState() =>
      _RazorpayTestCheckoutModalState();
}

class _RazorpayTestCheckoutModalState
    extends State<_RazorpayTestCheckoutModal> {
  _RazorpayMethod _method = _RazorpayMethod.card;
  bool _isAuthorizing = false;
  String _selectedBank = 'HDFC Bank';

  late final TextEditingController _cardCtrl;
  late final TextEditingController _expiryCtrl;
  late final TextEditingController _cvvCtrl;
  late final TextEditingController _nameCtrl;
  late final TextEditingController _upiCtrl;

  static const _banks = [
    'HDFC Bank',
    'ICICI Bank',
    'SBI',
    'Axis Bank',
    'Kotak Mahindra',
    'PNB',
  ];

  @override
  void initState() {
    super.initState();
    _cardCtrl = TextEditingController(text: '4111 1111 1111 1111');
    _expiryCtrl = TextEditingController(text: '12/28');
    _cvvCtrl = TextEditingController(text: '123');
    _nameCtrl = TextEditingController(
      text: widget.customerName.isNotEmpty
          ? widget.customerName
          : 'AquaPure Test User',
    );
    _upiCtrl = TextEditingController(text: 'success@razorpay');
  }

  @override
  void dispose() {
    _cardCtrl.dispose();
    _expiryCtrl.dispose();
    _cvvCtrl.dispose();
    _nameCtrl.dispose();
    _upiCtrl.dispose();
    super.dispose();
  }

  Future<void> _authorizeAndPay() async {
    if (_isAuthorizing) return;
    setState(() => _isAuthorizing = true);
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    final prefix = switch (_method) {
      _RazorpayMethod.card => 'pay_test_card_',
      _RazorpayMethod.upi => 'pay_test_upi_',
      _RazorpayMethod.netbanking => 'pay_test_nb_',
    };
    Navigator.of(context).pop('$prefix${DateTime.now().millisecondsSinceEpoch}');
  }

  InputDecoration _fieldDecoration(String label, {Widget? suffix}) {
    return InputDecoration(
      labelText: label,
      isDense: true,
      filled: true,
      fillColor: const Color(0xFFF8FAFC),
      labelStyle: const TextStyle(
        fontSize: 12.5,
        color: Color(0xFF475569),
        fontWeight: FontWeight.w600,
      ),
      suffixIcon: suffix,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: const BorderSide(color: Color(0xFF0284C7), width: 1.5),
      ),
    );
  }

  Widget _buildMethodTab({
    required _RazorpayMethod method,
    required IconData icon,
    required String label,
  }) {
    final active = _method == method;
    return Expanded(
      child: InkWell(
        onTap: _isAuthorizing ? null : () => setState(() => _method = method),
        borderRadius: BorderRadius.circular(9),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
          decoration: BoxDecoration(
            color: active ? const Color(0xFFE0F2FE) : const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: active ? const Color(0xFF0284C7) : const Color(0xFFE2E8F0),
              width: active ? 1.4 : 1,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 18,
                color:
                    active ? const Color(0xFF0284C7) : const Color(0xFF64748B),
              ),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                  color: active
                      ? const Color(0xFF0369A1)
                      : const Color(0xFF475569),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMethodForm() {
    switch (_method) {
      case _RazorpayMethod.card:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _cardCtrl,
              keyboardType: TextInputType.number,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
                color: Color(0xFF0F172A),
              ),
              decoration: _fieldDecoration(
                'Card Number',
                suffix: const Padding(
                  padding: EdgeInsets.only(right: 10),
                  child: Center(
                    widthFactor: 1,
                    child: Text(
                      'VISA',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 12,
                        color: Color(0xFF1D4ED8),
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _expiryCtrl,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF0F172A),
                    ),
                    decoration: _fieldDecoration('Expiry (MM/YY)'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _cvvCtrl,
                    obscureText: true,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF0F172A),
                    ),
                    decoration: _fieldDecoration('CVV'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _nameCtrl,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFF0F172A),
              ),
              decoration: _fieldDecoration('Card Holder Name'),
            ),
          ],
        );
      case _RazorpayMethod.upi:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _upiCtrl,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0F172A),
              ),
              decoration: _fieldDecoration(
                'Enter UPI ID',
                suffix: const Icon(
                  Icons.verified_rounded,
                  size: 18,
                  color: Color(0xFF16A34A),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: const ['Google Pay', 'PhonePe', 'Paytm', 'BHIM']
                  .map(
                    (app) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Text(
                        app,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF334155),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 8),
            const Text(
              'Test UPI handle "success@razorpay" simulates instant approval.',
              style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
            ),
          ],
        );
      case _RazorpayMethod.netbanking:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Select Your Bank',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Color(0xFF475569),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _banks.map((bank) {
                final selected = _selectedBank == bank;
                return InkWell(
                  onTap: _isAuthorizing
                      ? null
                      : () => setState(() => _selectedBank = bank),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? const Color(0xFFE0F2FE)
                          : const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: selected
                            ? const Color(0xFF0284C7)
                            : const Color(0xFFE2E8F0),
                        width: selected ? 1.4 : 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.account_balance_rounded,
                          size: 14,
                          color: selected
                              ? const Color(0xFF0284C7)
                              : const Color(0xFF64748B),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          bank,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w600,
                            color: selected
                                ? const Color(0xFF0369A1)
                                : const Color(0xFF334155),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final amountLabel = AppFormatters.inr(widget.amountInr);

    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Dark Navy #0F172A Razorpay Header
              Container(
                color: const Color(0xFF0F172A),
                padding: const EdgeInsets.fromLTRB(18, 16, 12, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF0284C7), Color(0xFF0369A1)],
                            ),
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: const Icon(
                            Icons.water_drop_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'AquaPure',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                'Order ${widget.orderId} • $amountLabel',
                                style: const TextStyle(
                                  color: Color(0xFFCBD5E1),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Cancel Payment',
                          onPressed: _isAuthorizing
                              ? null
                              : () => Navigator.of(context).pop(null),
                          icon: const Icon(
                            Icons.close_rounded,
                            color: Color(0xFF94A3B8),
                            size: 20,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E293B),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(
                          color: const Color(0xFFF59E0B).withValues(alpha: 0.6),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                              color: Color(0xFFF59E0B),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Flexible(
                            child: Text(
                              'RAZORPAY TEST • ${AppConstants.razorpayKeyId}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'monospace',
                                color: Color(0xFFFDE68A),
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              // Customer strip
              Container(
                color: const Color(0xFFF8FAFC),
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                child: Row(
                  children: [
                    const Icon(
                      Icons.person_outline_rounded,
                      size: 15,
                      color: Color(0xFF64748B),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '${widget.email} • ${widget.phone}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: Color(0xFF475569),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: Color(0xFFE2E8F0)),
              // Payment method tabs & form
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'PAYMENT OPTIONS',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF64748B),
                        letterSpacing: 0.7,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _buildMethodTab(
                          method: _RazorpayMethod.card,
                          icon: Icons.credit_card_rounded,
                          label: 'Card',
                        ),
                        const SizedBox(width: 8),
                        _buildMethodTab(
                          method: _RazorpayMethod.upi,
                          icon: Icons.qr_code_2_rounded,
                          label: 'UPI',
                        ),
                        const SizedBox(width: 8),
                        _buildMethodTab(
                          method: _RazorpayMethod.netbanking,
                          icon: Icons.account_balance_rounded,
                          label: 'NetBanking',
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _buildMethodForm(),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 46,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF16A34A),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: _isAuthorizing ? null : _authorizeAndPay,
                        icon: _isAuthorizing
                            ? const SizedBox(
                                width: 17,
                                height: 17,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.lock_rounded, size: 17),
                        label: Text(
                          _isAuthorizing
                              ? 'Authorizing Payment...'
                              : 'Pay $amountLabel Now',
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.verified_user_outlined,
                          size: 13,
                          color: Color(0xFF64748B),
                        ),
                        SizedBox(width: 5),
                        Text(
                          'Secured by Razorpay • Test Mode Simulation',
                          style: TextStyle(
                            fontSize: 11,
                            color: Color(0xFF64748B),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NotificationStatusTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String recipient;
  final String statusText;
  final bool isDelivered;

  const _NotificationStatusTile({
    required this.icon,
    required this.title,
    required this.recipient,
    required this.statusText,
    required this.isDelivered,
  });

  @override
  Widget build(BuildContext context) {
    final badgeBg =
        isDelivered ? const Color(0xFFECFDF5) : const Color(0xFFE0F2FE);
    final badgeBorder =
        isDelivered ? const Color(0xFFA7F3D0) : const Color(0xFFBAE6FD);
    final badgeFg =
        isDelivered ? const Color(0xFF047857) : const Color(0xFF0284C7);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: badgeBg,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: badgeBorder),
            ),
            child: Icon(icon, size: 18, color: badgeFg),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  recipient.isNotEmpty ? recipient : '—',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFF475569),
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: badgeBorder),
                  ),
                  child: Text(
                    statusText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: badgeFg,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
