import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/staggered_item.dart';
import '../../auth/providers/auth_provider.dart';
import '../../catalog/models/product.dart';
import '../../catalog/providers/catalog_provider.dart';
import '../../catalog/screens/product_detail_screen.dart';
import '../models/order_model.dart';
import '../widgets/order_tracking_stepper.dart';
import 'invoice_screen.dart';

/// 100% Full-Width Flipkart-Style "My Orders" Screen:
/// - Desktop/Tablet (`>= 850px`): `flex: 26` Left Filter & Warranty Summary
///   Sidebar + `flex: 74` Right Orders Feed with Search Bar and wide horizontal
///   Order Cards (`82x82` photo, 3-step live tracker + status description,
///   price, `Digital Invoice` & `Reorder / View Product`)
/// - Mobile (`< 850px`): Horizontal status filter pills + stacked order cards
class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedStatus = 'All Orders';
  String _selectedTime = 'All Time';
  String _searchQuery = '';

  static const List<String> _statusFilters = [
    'All Orders',
    'Placed',
    'Dispatched',
    'Delivered',
  ];

  static const List<String> _timeFilters = [
    'Last 30 Days',
    '2026',
    'All Time',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Product _resolveOrderedProduct(
    CatalogProvider catalog,
    Map<String, dynamic> itemMap,
  ) {
    final pid = (itemMap['productId'] as String?) ?? '';
    final name = (itemMap['name'] as String?) ?? 'AquaPure Product';
    final category = (itemMap['category'] as String?) ?? 'RO Purifiers';
    for (final p in catalog.allProducts) {
      if ((pid.isNotEmpty && p.id == pid) || p.name == name) {
        return p;
      }
    }
    final price = ((itemMap['unitPrice'] as num?) ?? 12990).toDouble();
    return Product(
      id: pid.isNotEmpty ? pid : 'order-item',
      name: name,
      category: category,
      retailPrice: price,
      wholesalePrice: (price * 0.7).roundToDouble(),
      minTds: 0,
      maxTds: 2000,
      stages: 'Multi-Stage Purification',
      capacityLiters: 10.0,
      warrantyMonths: 12,
      rating: 4.7,
      stock: 15,
      imageUrl: (itemMap['imageUrl'] as String?) ?? '',
      description: 'Ordered $name from AquaPure.',
      specs: const ['Verified AquaPure Original', '12 Months Warranty'],
    );
  }

  void _openProductDetail(
    BuildContext context,
    CatalogProvider catalog,
    Map<String, dynamic> itemMap,
  ) {
    final product = _resolveOrderedProduct(catalog, itemMap);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProductDetailScreen(product: product),
      ),
    );
  }

  String _statusHeadline(OrderModel order) {
    switch (order.status) {
      case 'Delivered':
        return 'Delivered & installed successfully';
      case 'Dispatched':
        return 'Dispatched • Out with AquaPure courier partner';
      default:
        return 'Confirmed & packed at Chennai warehouse';
    }
  }

  Color _statusColor(OrderModel order) {
    switch (order.status) {
      case 'Delivered':
        return AppTheme.successGreen;
      case 'Dispatched':
        return AppTheme.ctaOrange;
      default:
        return AppTheme.aquaPrimary;
    }
  }

  List<OrderModel> _applyFilters(List<OrderModel> allOrders) {
    final now = DateTime.now();
    final q = _searchQuery.trim().toLowerCase();

    return allOrders.where((o) {
      if (_selectedStatus != 'All Orders' && o.status != _selectedStatus) {
        return false;
      }
      if (_selectedTime == 'Last 30 Days') {
        if (now.difference(o.createdAt).inDays > 30) return false;
      } else if (_selectedTime == '2026') {
        if (o.createdAt.year != 2026) return false;
      }
      if (q.isNotEmpty) {
        final itemNames = o.items
            .map((e) => ((e['name'] as String?) ?? '').toLowerCase())
            .join(' ');
        final matchesId = o.orderId.toLowerCase().contains(q);
        final matchesAddr = o.deliveryAddress.toLowerCase().contains(q);
        final matchesItem = itemNames.contains(q);
        if (!matchesId && !matchesAddr && !matchesItem) return false;
      }
      return true;
    }).toList();
  }

  Widget _buildLeftSidebar(
    List<OrderModel> allOrders,
    bool isApprovedDealer,
    bool isDark,
  ) {
    final counts = <String, int>{
      'All Orders': allOrders.length,
      'Placed': allOrders.where((o) => o.status == 'Placed').length,
      'Dispatched': allOrders.where((o) => o.status == 'Dispatched').length,
      'Delivered': allOrders.where((o) => o.status == 'Delivered').length,
    };

    final totalSpend =
        allOrders.fold<double>(0.0, (sum, o) => sum + o.totalAmount);
    final estimatedSavings = (totalSpend * 0.28).roundToDouble();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassCard(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.filter_list_rounded,
                    color: AppTheme.aquaPrimary,
                    size: 18,
                  ),
                  SizedBox(width: 6),
                  Text(
                    'Filter Orders',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                  ),
                ],
              ),
              const Divider(height: 22),
              const Text(
                'ORDER STATUS',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                  color: Color(0xFF475569),
                ),
              ),
              const SizedBox(height: 8),
              ..._statusFilters.map((status) {
                final selected = _selectedStatus == status;
                return InkWell(
                  onTap: () => setState(() => _selectedStatus = status),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    margin: const EdgeInsets.only(bottom: 4),
                    decoration: BoxDecoration(
                      color: selected
                          ? AppTheme.aquaPrimary
                              .withValues(alpha: isDark ? 0.28 : 0.10)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          selected
                              ? Icons.check_box_rounded
                              : Icons.check_box_outline_blank_rounded,
                          size: 18,
                          color: selected
                              ? (isDark
                                  ? AppTheme.aquaMint
                                  : AppTheme.aquaPrimary)
                              : const Color(0xFF64748B),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            status,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight:
                                  selected ? FontWeight.w800 : FontWeight.w600,
                              color: selected
                                  ? (isDark
                                      ? AppTheme.aquaMint
                                      : AppTheme.aquaPrimary)
                                  : null,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: isDark
                                ? Colors.white10
                                : const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '${counts[status] ?? 0}',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
              const Divider(height: 22),
              const Text(
                'ORDER TIME',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                  color: Color(0xFF475569),
                ),
              ),
              const SizedBox(height: 8),
              ..._timeFilters.map((timeLabel) {
                final selected = _selectedTime == timeLabel;
                return InkWell(
                  onTap: () => setState(() => _selectedTime = timeLabel),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    margin: const EdgeInsets.only(bottom: 4),
                    decoration: BoxDecoration(
                      color: selected
                          ? AppTheme.aquaPrimary
                              .withValues(alpha: isDark ? 0.28 : 0.10)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          selected
                              ? Icons.radio_button_checked_rounded
                              : Icons.radio_button_off_rounded,
                          size: 18,
                          color: selected
                              ? (isDark
                                  ? AppTheme.aquaMint
                                  : AppTheme.aquaPrimary)
                              : const Color(0xFF64748B),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          timeLabel,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight:
                                selected ? FontWeight.w800 : FontWeight.w600,
                            color: selected
                                ? (isDark
                                    ? AppTheme.aquaMint
                                    : AppTheme.aquaPrimary)
                                : null,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 14),
        // Member Savings & Active Warranty Badge Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF0F172A), Color(0xFF0284C7)],
            ),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.brandYellow,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.verified_user_rounded,
                      color: Color(0xFF0F172A),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      isApprovedDealer
                          ? 'Dealer Partner Shield'
                          : 'Member Savings & Warranty',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 14.5,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                '${AppFormatters.inr(estimatedSavings)} Saved',
                style: const TextStyle(
                  color: AppTheme.brandYellow,
                  fontWeight: FontWeight.w900,
                  fontSize: 22,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${allOrders.length} active AquaPure order(s) covered with onsite manufacturer warranty & free AMC checkups.',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSearchOrdersBar(bool isDark) {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkBgEnd : Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.14)
              : const Color(0xFFE2E8F0),
        ),
      ),
      child: Row(
        children: [
          const SizedBox(width: 14),
          const Icon(
            Icons.search_rounded,
            color: AppTheme.aquaPrimary,
            size: 22,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _searchController,
              onChanged: (v) => setState(() => _searchQuery = v),
              decoration: const InputDecoration(
                hintText:
                    'Search your orders by Order ID (ORD-XXXX), product name, or address...',
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          if (_searchQuery.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.close_rounded, size: 18),
              onPressed: () {
                _searchController.clear();
                setState(() => _searchQuery = '');
              },
            ),
        ],
      ),
    );
  }

  Widget _buildWideOrderCard(
    OrderModel order,
    int index,
    CatalogProvider catalog,
    bool isDark,
    bool isDesktop,
  ) {
    final firstItem = order.items.isNotEmpty
        ? order.items.first
        : const <String, dynamic>{};
    final firstResolved = _resolveOrderedProduct(catalog, firstItem);
    final firstImageUrl =
        (firstItem['imageUrl'] as String?)?.trim().isNotEmpty == true
            ? firstItem['imageUrl'] as String
            : firstResolved.imageUrl;
    final statusColor = _statusColor(order);
    final itemSummary = order.items.isEmpty
        ? 'AquaPure Order'
        : order.items
            .map((e) => '${e['quantity'] ?? 1}x ${e['name'] ?? 'Item'}')
            .join(', ');

    final leftSection = InkWell(
      onTap: order.items.isNotEmpty
          ? () => _openProductDetail(context, catalog, firstItem)
          : null,
      borderRadius: BorderRadius.circular(10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 82,
            height: 82,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            padding: const EdgeInsets.all(6),
            child: Hero(
              tag: 'order-art-${order.orderId}',
              child: Image.network(
                firstImageUrl,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const Center(
                  child: Icon(
                    Icons.water_drop,
                    size: 40,
                    color: Color(0xFF0284C7),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      order.orderId,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                        color: isDark
                            ? AppTheme.aquaMint
                            : AppTheme.aquaPrimary,
                      ),
                    ),
                    Text(
                      AppFormatters.dateTime(order.createdAt),
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            fontSize: 12,
                            color: isDark
                                ? const Color(0xFFE2E8F0)
                                : const Color(0xFF475569),
                          ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  itemSummary,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      size: 15,
                      color: isDark
                          ? const Color(0xFFE2E8F0)
                          : const Color(0xFF475569),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        order.deliveryAddress,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontSize: 12.5,
                              color: isDark
                                  ? const Color(0xFFE2E8F0)
                                  : const Color(0xFF475569),
                            ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );

    final centerStepperSection = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OrderTrackingStepper(currentStep: order.statusStepIndex),
        const SizedBox(height: 8),
        Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: statusColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                _statusHeadline(order),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: statusColor,
                ),
              ),
            ),
          ],
        ),
      ],
    );

    final rightActionsSection = Column(
      crossAxisAlignment:
          isDesktop ? CrossAxisAlignment.end : CrossAxisAlignment.stretch,
      children: [
        Text(
          AppFormatters.inr(order.totalAmount),
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 15.5,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment:
              isDesktop ? WrapAlignment.end : WrapAlignment.spaceBetween,
          children: [
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => InvoiceScreen(order: order),
                ),
              ),
              icon: const Icon(Icons.receipt_outlined, size: 16),
              label: const Text(
                'Digital Invoice',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.ctaOrange,
                foregroundColor: Colors.white,
                elevation: 0,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
              onPressed: () =>
                  _openProductDetail(context, catalog, firstItem),
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text(
                'Reorder / View Product',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w900),
              ),
            ),
          ],
        ),
      ],
    );

    return StaggeredItem(
      index: index,
      child: GlassCard(
        margin: const EdgeInsets.only(bottom: 18),
        padding: EdgeInsets.all(isDesktop ? 20 : 16),
        child: isDesktop
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(flex: 4, child: leftSection),
                  const SizedBox(width: 24),
                  Expanded(flex: 4, child: centerStepperSection),
                  const SizedBox(width: 24),
                  Expanded(flex: 3, child: rightActionsSection),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  leftSection,
                  const Divider(height: 24),
                  centerStepperSection,
                  const SizedBox(height: 16),
                  rightActionsSection,
                ],
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final catalog = context.watch<CatalogProvider>();
    final isApprovedDealer = user?.isApprovedDealer ?? false;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isDesktop = MediaQuery.sizeOf(context).width >= 850;
    final pad = EdgeInsets.all(isDesktop ? 24 : 14);

    if (user == null) {
      return const Center(child: Text('Sign in to view your orders.'));
    }

    final stream = FirebaseFirestore.instance
        .collection(AppConstants.ordersCollection)
        .where('userId', isEqualTo: user.uid)
        .snapshots();

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Padding(
            padding: pad,
            child: GlassCard(
              child: Text('Unable to load orders: ${snapshot.error}'),
            ),
          );
        }

        final allOrders = (snapshot.data?.docs ?? const [])
            .map((doc) => OrderModel.fromMap(doc.data(), docId: doc.id))
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

        final filteredOrders = _applyFilters(allOrders);

        final ordersFeed = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildSearchOrdersBar(isDark),
            if (!isDesktop) ...[
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _statusFilters.map((status) {
                    final selected = _selectedStatus == status;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(
                          status,
                          style: TextStyle(
                            fontWeight:
                                selected ? FontWeight.w800 : FontWeight.w600,
                          ),
                        ),
                        selected: selected,
                        onSelected: (_) =>
                            setState(() => _selectedStatus = status),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
            const SizedBox(height: 16),
            if (allOrders.isEmpty)
              GlassCard(
                padding: const EdgeInsets.all(28),
                child: Column(
                  children: [
                    const Icon(
                      Icons.local_shipping_outlined,
                      size: 54,
                      color: AppTheme.aquaPrimary,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'No Orders Yet',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Placed orders appear here with live tracking from Placed → Dispatched → Delivered.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              )
            else if (filteredOrders.isEmpty)
              GlassCard(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const Icon(Icons.search_off_rounded, size: 44),
                    const SizedBox(height: 8),
                    const Text('No orders match your selected filters.'),
                    const SizedBox(height: 8),
                    ElevatedButton(
                      onPressed: () {
                        _searchController.clear();
                        setState(() {
                          _selectedStatus = 'All Orders';
                          _selectedTime = 'All Time';
                          _searchQuery = '';
                        });
                      },
                      child: const Text('Reset Filters'),
                    ),
                  ],
                ),
              )
            else
              ...List.generate(
                filteredOrders.length,
                (idx) => _buildWideOrderCard(
                  filteredOrders[idx],
                  idx,
                  catalog,
                  isDark,
                  isDesktop,
                ),
              ),
          ],
        );

        return SingleChildScrollView(
          padding: pad,
          child: isDesktop
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 26,
                      child: _buildLeftSidebar(
                        allOrders,
                        isApprovedDealer,
                        isDark,
                      ),
                    ),
                    const SizedBox(width: 24),
                    Expanded(flex: 74, child: ordersFeed),
                  ],
                )
              : ordersFeed,
        );
      },
    );
  }
}
