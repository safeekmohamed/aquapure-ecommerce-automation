import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../auth/models/app_user.dart';
import '../../auth/providers/auth_provider.dart';
import '../../orders/models/order_model.dart';
import '../../service_desk/models/service_booking.dart';
import '../services/cloudinary_upload_service.dart';
import '../widgets/admin_product_modal.dart';

enum _AdminNavTab {
  overview(
    label: 'Overview',
    subtitle:
        'Real-time KPIs, incoming orders, dealer approvals & service desk.',
    icon: Icons.dashboard_outlined,
  ),
  catalog(
    label: 'Product Catalog',
    subtitle:
        'Add, edit, delete products and upload photos directly to Cloudinary.',
    icon: Icons.shopping_bag_outlined,
  ),
  orders(
    label: 'Live Orders',
    subtitle: 'Instant Firestore stream synced with the AquaPure mobile app.',
    icon: Icons.inventory_2_outlined,
  ),
  dealers(
    label: 'Dealer Approvals',
    subtitle: 'Review dealer registrations and toggle wholesale pricing access.',
    icon: Icons.group_outlined,
  ),
  service(
    label: 'Service & AMC',
    subtitle:
        'Manage installation, repair, filter replacement, and AMC requests.',
    icon: Icons.build_outlined,
  );

  final String label;
  final String subtitle;
  final IconData icon;

  const _AdminNavTab({
    required this.label,
    required this.subtitle,
    required this.icon,
  });
}

class _AdminProductEntry {
  final String docId;
  final Map<String, dynamic> data;

  const _AdminProductEntry({required this.docId, required this.data});

  String get name => (data['name'] as String?) ?? 'AquaPure Product';
  String get brand =>
      ((data['brand'] as String?)?.trim().isNotEmpty ?? false)
          ? (data['brand'] as String).trim()
          : 'AquaPure';
  String get rawCategory => (data['category'] as String?) ?? 'Purifiers';
  String get category => normalizeAdminCategory(rawCategory);
  String get description => (data['description'] as String?) ?? '';
  String get imageUrl => (data['imageUrl'] as String?) ?? '';
  double get retailPrice => ((data['retailPrice'] as num?) ?? 0).toDouble();
  double get mrp => ((data['mrp'] as num?) ?? 0).toDouble();
  double get wholesalePrice =>
      ((data['wholesalePrice'] as num?) ?? (retailPrice * 0.70)).toDouble();
  int get stock => ((data['stock'] as num?) ?? 0).toInt();
  List<String> get specs {
    final raw = data['specs'];
    if (raw is List) return raw.map((e) => e.toString()).toList();
    return const [];
  }
}

class _AdminAlert {
  final String id;
  final String title;
  final String subtitle;
  final DateTime timestamp;
  final _AdminNavTab targetTab;
  final String tag;
  final IconData icon;
  final Color iconBg;
  final Color iconBorder;
  final Color iconColor;

  const _AdminAlert({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.timestamp,
    required this.targetTab,
    required this.tag,
    required this.icon,
    required this.iconBg,
    required this.iconBorder,
    required this.iconColor,
  });
}

/// Complete Enterprise SaaS Admin Panel matching `admin_panel/src/`
/// (`#0F172A` sidebar, `#F8FAFC` canvas, `#2563EB` Royal Blue accents).
class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final TextEditingController _searchCtrl = TextEditingController();
  final DateFormat _shortDateFmt = DateFormat('dd MMM, hh:mm a');

  late final Stream<QuerySnapshot<Map<String, dynamic>>> _ordersStream;
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _productsStream;
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _dealersStream;
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _ticketsStream;

  _AdminNavTab _activeTab = _AdminNavTab.overview;
  String _search = '';

  // Per-module filters
  String _orderStatusFilter = 'All';
  String _catalogCategoryFilter = 'All';
  bool _catalogGridView = true;
  String _dealerFilter = 'All';
  String _ticketFilter = 'All';

  // Read notification alert IDs
  final Set<String> _readAlertIds = {};

  @override
  void initState() {
    super.initState();
    final fs = FirebaseFirestore.instance;
    _ordersStream = fs.collection(AppConstants.ordersCollection).snapshots();
    _productsStream = fs.collection(AppConstants.productsCollection).snapshots();
    _dealersStream = fs
        .collection(AppConstants.usersCollection)
        .where('role', isEqualTo: 'dealer')
        .snapshots();
    _ticketsStream =
        fs.collection(AppConstants.serviceBookingsCollection).snapshots();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<_AdminAlert> _buildLiveAlerts({
    required List<({String docId, OrderModel order})> orderEntries,
    required List<AppUser> dealers,
    required List<({String docId, ServiceBooking ticket})> ticketEntries,
  }) {
    final alerts = <_AdminAlert>[];

    for (final e in orderEntries.take(15)) {
      final o = e.order;
      alerts.add(
        _AdminAlert(
          id: 'order-${e.docId}',
          title:
              'New Order • ${o.orderId.isNotEmpty ? o.orderId : e.docId}',
          subtitle:
              '${o.customerName.isNotEmpty ? o.customerName : 'Customer'} · ${AppFormatters.inr(o.totalAmount)} (${o.status.isNotEmpty ? o.status : 'Placed'})',
          timestamp: o.createdAt,
          targetTab: _AdminNavTab.orders,
          tag: 'Live Orders',
          icon: Icons.inventory_2_outlined,
          iconBg: AdminColors.blueBg,
          iconBorder: AdminColors.blueBorder,
          iconColor: AdminColors.primary,
        ),
      );
    }

    for (final d in dealers) {
      if (!d.isApproved) {
        alerts.add(
          _AdminAlert(
            id: 'dealer-${d.uid}',
            title: 'Pending Dealer Approval',
            subtitle:
                '${d.name}${(d.shopName?.isNotEmpty ?? false) ? ' · ${d.shopName!}' : ''}',
            timestamp: d.createdAt,
            targetTab: _AdminNavTab.dealers,
            tag: 'Dealer Approvals',
            icon: Icons.storefront_outlined,
            iconBg: AdminColors.amberBg,
            iconBorder: AdminColors.amberBorder,
            iconColor: AdminColors.amberText,
          ),
        );
      }
    }

    for (final e in ticketEntries) {
      final t = e.ticket;
      if (t.status.toLowerCase() != 'completed') {
        alerts.add(
          _AdminAlert(
            id: 'ticket-${e.docId}',
            title:
                'Service Request • ${t.issueType.isNotEmpty ? t.issueType : 'General'}',
            subtitle:
                '${t.customerName}${t.preferredDate.isNotEmpty ? ' · Slot: ${t.preferredDate}' : ''}',
            timestamp: t.createdAt,
            targetTab: _AdminNavTab.service,
            tag: 'Service & AMC',
            icon: Icons.build_outlined,
            iconBg: AdminColors.indigoBg,
            iconBorder: const Color(0xFFA7F3D0),
            iconColor: AdminColors.indigoText,
          ),
        );
      }
    }

    alerts.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return alerts;
  }

  Future<void> _openNotificationsPanel(List<_AdminAlert> alerts) async {
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Dismiss notifications',
      barrierColor: Colors.black.withValues(alpha: 0.08),
      transitionDuration: const Duration(milliseconds: 160),
      pageBuilder: (dialogCtx, _, __) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            final unreadCount = alerts
                .where((a) => !_readAlertIds.contains(a.id))
                .length;
            final screenWidth = MediaQuery.sizeOf(ctx).width;
            final isNarrow = screenWidth < 500;

            return SafeArea(
              child: Align(
                alignment: Alignment.topRight,
                child: Padding(
                  padding: EdgeInsets.only(
                    top: 60,
                    right: isNarrow ? 12 : 24,
                    left: isNarrow ? 12 : 0,
                  ),
                  child: Material(
                    color: Colors.white,
                    elevation: 10,
                    shadowColor: Colors.black.withValues(alpha: 0.16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: const BorderSide(color: AdminColors.border),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: SizedBox(
                      width: isNarrow ? screenWidth - 24 : 376,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Panel Header
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            decoration: const BoxDecoration(
                              border: Border(
                                bottom: BorderSide(color: AdminColors.border),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Text(
                                  'Live Notifications',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: AdminColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                if (unreadCount > 0)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AdminColors.roseBg,
                                      borderRadius: BorderRadius.circular(99),
                                      border: Border.all(
                                        color: AdminColors.roseBorder,
                                      ),
                                    ),
                                    child: Text(
                                      '$unreadCount new',
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: AdminColors.roseText,
                                      ),
                                    ),
                                  )
                                else
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AdminColors.emeraldBg,
                                      borderRadius: BorderRadius.circular(99),
                                      border: Border.all(
                                        color: AdminColors.emeraldBorder,
                                      ),
                                    ),
                                    child: const Text(
                                      'All read',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: AdminColors.emeraldText,
                                      ),
                                    ),
                                  ),
                                const Spacer(),
                                TextButton.icon(
                                  style: TextButton.styleFrom(
                                    foregroundColor: AdminColors.primary,
                                    disabledForegroundColor:
                                        const Color(0xFF64748B),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    minimumSize: Size.zero,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  onPressed: unreadCount == 0
                                      ? null
                                      : () {
                                          setState(() {
                                            _readAlertIds.addAll(
                                              alerts.map((a) => a.id),
                                            );
                                          });
                                          setDialogState(() {});
                                          _showToast(
                                            'All notifications marked as read',
                                          );
                                        },
                                  icon: const Icon(
                                    Icons.done_all_rounded,
                                    size: 14,
                                  ),
                                  label: const Text(
                                    'Mark all read',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // Dynamic Alerts List
                          if (alerts.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 34,
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.notifications_none_rounded,
                                    size: 28,
                                    color: Color(0xFF64748B),
                                  ),
                                  SizedBox(height: 8),
                                  Text(
                                    'All caught up',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: AdminColors.textPrimary,
                                    ),
                                  ),
                                  SizedBox(height: 3),
                                  Text(
                                    'New orders, pending dealers & service requests appear live here.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: AdminColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxHeight: 360),
                              child: ListView.separated(
                                shrinkWrap: true,
                                padding: EdgeInsets.zero,
                                itemCount: alerts.length,
                                separatorBuilder: (_, __) => const Divider(
                                  height: 1,
                                  color: Color(0xFFF8FAFC),
                                ),
                                itemBuilder: (_, idx) {
                                  final alert = alerts[idx];
                                  final unread =
                                      !_readAlertIds.contains(alert.id);
                                  return Material(
                                    color: unread
                                        ? AdminColors.blueBg
                                            .withValues(alpha: 0.45)
                                        : Colors.white,
                                    child: InkWell(
                                      onTap: () {
                                        setState(() {
                                          _readAlertIds.add(alert.id);
                                          _activeTab = alert.targetTab;
                                        });
                                        Navigator.of(dialogCtx).pop();
                                      },
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 12,
                                        ),
                                        child: Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Container(
                                              width: 34,
                                              height: 34,
                                              decoration: BoxDecoration(
                                                color: alert.iconBg,
                                                borderRadius:
                                                    BorderRadius.circular(9),
                                                border: Border.all(
                                                  color: alert.iconBorder,
                                                ),
                                              ),
                                              child: Icon(
                                                alert.icon,
                                                size: 16,
                                                color: alert.iconColor,
                                              ),
                                            ),
                                            const SizedBox(width: 11),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Row(
                                                    children: [
                                                      Expanded(
                                                        child: Text(
                                                          alert.title,
                                                          maxLines: 1,
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                          style: TextStyle(
                                                            fontSize: 12.5,
                                                            fontWeight: unread
                                                                ? FontWeight
                                                                    .w800
                                                                : FontWeight
                                                                    .w600,
                                                            color: AdminColors
                                                                .textPrimary,
                                                          ),
                                                        ),
                                                      ),
                                                      if (unread) ...[
                                                        const SizedBox(
                                                          width: 6,
                                                        ),
                                                        Container(
                                                          width: 7,
                                                          height: 7,
                                                          decoration:
                                                              const BoxDecoration(
                                                            color: AdminColors
                                                                .primary,
                                                            shape:
                                                                BoxShape.circle,
                                                          ),
                                                        ),
                                                      ],
                                                    ],
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    alert.subtitle,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      fontSize: 11,
                                                      color:
                                                          AdminColors.textMuted,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Row(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment
                                                            .spaceBetween,
                                                    children: [
                                                      Text(
                                                        'View ${alert.tag} →',
                                                        style: const TextStyle(
                                                          fontSize: 10.5,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          color: AdminColors
                                                              .primary,
                                                        ),
                                                      ),
                                                      Text(
                                                        _shortDateFmt.format(
                                                          alert.timestamp,
                                                        ),
                                                        style: const TextStyle(
                                                          fontSize: 10,
                                                          color: Color(
                                                            0xFF64748B,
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
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),

                          // Panel Footer
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 9,
                            ),
                            decoration: const BoxDecoration(
                              color: AdminColors.canvas,
                              border: Border(
                                top: BorderSide(color: AdminColors.border),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _LiveDot(),
                                    SizedBox(width: 6),
                                    Text(
                                      'Real-time Firestore feed',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        color: AdminColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                                InkWell(
                                  onTap: () => Navigator.of(dialogCtx).pop(),
                                  child: const Text(
                                    'Close',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: AdminColors.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
      transitionBuilder: (ctx, anim, _, child) => FadeTransition(
        opacity: anim,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, -0.03),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOut)),
          child: child,
        ),
      ),
    );
  }

  void _showToast(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor:
              isError ? AdminColors.roseSolid : AdminColors.sidebar,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          margin: const EdgeInsets.all(16),
          content: Row(
            children: [
              Icon(
                isError
                    ? Icons.error_outline_rounded
                    : Icons.check_circle_rounded,
                size: 18,
                color: isError ? Colors.white : const Color(0xFF34D399),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }

  Future<void> _updateOrderStatus(String docId, String orderId, String next) async {
    try {
      await FirebaseFirestore.instance
          .collection(AppConstants.ordersCollection)
          .doc(docId)
          .update({
        'status': next,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      _showToast('Order $orderId → $next');
    } catch (e) {
      _showToast('Failed to update order status: $e', isError: true);
    }
  }

  Future<void> _toggleDealerApproval(AppUser dealer, bool approve) async {
    try {
      await FirebaseFirestore.instance
          .collection(AppConstants.usersCollection)
          .doc(dealer.uid)
          .update({
        'dealerApproved': approve,
        'isApproved': approve,
      });
      _showToast(
        '${dealer.name} ${approve ? 'approved for wholesale pricing' : 'approval revoked'}',
      );
    } catch (e) {
      _showToast('Failed to update dealer status: $e', isError: true);
    }
  }

  Future<void> _completeTicket(String docId, String bookingId) async {
    try {
      await FirebaseFirestore.instance
          .collection(AppConstants.serviceBookingsCollection)
          .doc(docId)
          .update({
        'status': 'Completed',
        'completedAt': FieldValue.serverTimestamp(),
      });
      _showToast('Ticket $bookingId marked Completed');
    } catch (e) {
      _showToast('Failed to complete ticket: $e', isError: true);
    }
  }

  Future<void> _openProductModal({_AdminProductEntry? existing}) async {
    await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AdminProductModal(
        initialData: existing?.data,
        docId: existing?.docId,
        onSave: (payload) async {
          final col = FirebaseFirestore.instance
              .collection(AppConstants.productsCollection);
          if (existing != null) {
            await col.doc(existing.docId).update({
              ...payload,
              'updatedAt': FieldValue.serverTimestamp(),
            });
            _showToast('Updated "${payload['name']}" in Firestore');
          } else {
            final id = 'aqua-${DateTime.now().millisecondsSinceEpoch}';
            await col.doc(id).set({
              'id': id,
              ...payload,
              'minTds': 0,
              'maxTds': 2000,
              'stages': 'Multi-Stage Purification',
              'capacityLiters': 12.0,
              'warrantyMonths': 12,
              'rating': 4.8,
              'createdAt': FieldValue.serverTimestamp(),
              'updatedAt': FieldValue.serverTimestamp(),
            });
            _showToast('Added "${payload['name']}" to catalog');
          }
        },
      ),
    );
  }

  Future<void> _confirmDeleteProduct(_AdminProductEntry product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AdminColors.border),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AdminColors.roseBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.warning_amber_rounded,
                color: AdminColors.roseSolid,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'Delete product?',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AdminColors.textPrimary,
              ),
            ),
          ],
        ),
        content: Text(
          '"${product.name}" will be permanently deleted from Firestore and removed from the store immediately.',
          style: const TextStyle(
            fontSize: 13,
            color: AdminColors.textSecondary,
          ),
        ),
        actions: [
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: AdminColors.textSecondary,
              side: const BorderSide(color: AdminColors.border),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AdminColors.roseSolid,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(
              'Delete Product',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    try {
      await FirebaseFirestore.instance
          .collection(AppConstants.productsCollection)
          .doc(product.docId)
          .delete();
      _showToast('Deleted "${product.name}"');
    } catch (e) {
      _showToast('Failed to delete product: $e', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isDesktop = screenWidth >= 850;
    final currentUser = context.watch<AuthProvider>().user;

    return Theme(
      data: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        scaffoldBackgroundColor: AdminColors.canvas,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AdminColors.primary,
          surface: AdminColors.surface,
        ),
        fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily,
      ),
      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _ordersStream,
        builder: (context, orderSnap) {
          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _productsStream,
            builder: (context, productSnap) {
              return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _dealersStream,
                builder: (context, dealerSnap) {
                  return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: _ticketsStream,
                    builder: (context, ticketSnap) {
                      final orderEntries = (orderSnap.data?.docs ?? const [])
                          .map((d) => (
                                docId: d.id,
                                order: OrderModel.fromMap(
                                  d.data(),
                                  docId: d.id,
                                ),
                              ))
                          .toList()
                        ..sort(
                          (a, b) =>
                              b.order.createdAt.compareTo(a.order.createdAt),
                        );

                      final products = (productSnap.data?.docs ?? const [])
                          .map((d) => _AdminProductEntry(
                                docId: d.id,
                                data: d.data(),
                              ))
                          .toList()
                        ..sort(
                          (a, b) => a.name
                              .toLowerCase()
                              .compareTo(b.name.toLowerCase()),
                        );

                      final dealers = (dealerSnap.data?.docs ?? const [])
                          .map((d) => AppUser.fromMap(d.data(), d.id))
                          .toList()
                        ..sort(
                          (a, b) => b.createdAt.compareTo(a.createdAt),
                        );

                      final ticketEntries = (ticketSnap.data?.docs ?? const [])
                          .map((d) => (
                                docId: d.id,
                                ticket: ServiceBooking.fromMap(
                                  d.data(),
                                  docId: d.id,
                                ),
                              ))
                          .toList()
                        ..sort(
                          (a, b) =>
                              b.ticket.createdAt.compareTo(a.ticket.createdAt),
                        );

                      final totalRevenue = orderEntries.fold<double>(
                        0.0,
                        (acc, e) => acc + e.order.totalAmount,
                      );
                      final placedOrders = orderEntries
                          .where((e) =>
                              e.order.status.isEmpty ||
                              e.order.status == 'Placed')
                          .length;
                      final dispatchedOrders = orderEntries
                          .where((e) => e.order.status == 'Dispatched')
                          .length;
                      final approvedDealers =
                          dealers.where((d) => d.isApproved).length;
                      final pendingDealers = dealers.length - approvedDealers;
                      final openTickets = ticketEntries
                          .where((e) =>
                              e.ticket.status.toLowerCase() != 'completed')
                          .length;

                      final sidebarWidget = _buildSidebar(
                        isMobile: !isDesktop,
                        currentUser: currentUser,
                        orderCount: orderEntries.length,
                        productCount: products.length,
                        pendingDealerCount: pendingDealers,
                        openTicketCount: openTickets,
                      );

                      final isSplitDesktop = screenWidth >= 1150;
                      final activeBody = switch (_activeTab) {
                        _AdminNavTab.overview => Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildOrdersModule(
                                orderEntries,
                                isDesktop: isDesktop,
                                isLoading: orderSnap.connectionState ==
                                        ConnectionState.waiting &&
                                    !orderSnap.hasData,
                              ),
                              const SizedBox(height: 20),
                              if (isSplitDesktop)
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: _buildDealersModule(
                                        dealers,
                                        isDesktop: false,
                                        isLoading: dealerSnap.connectionState ==
                                                ConnectionState.waiting &&
                                            !dealerSnap.hasData,
                                      ),
                                    ),
                                    const SizedBox(width: 20),
                                    Expanded(
                                      child: _buildServiceModule(
                                        ticketEntries,
                                        isLoading: ticketSnap.connectionState ==
                                                ConnectionState.waiting &&
                                            !ticketSnap.hasData,
                                      ),
                                    ),
                                  ],
                                )
                              else ...[
                                _buildDealersModule(
                                  dealers,
                                  isDesktop: isDesktop,
                                  isLoading: dealerSnap.connectionState ==
                                          ConnectionState.waiting &&
                                      !dealerSnap.hasData,
                                ),
                                const SizedBox(height: 20),
                                _buildServiceModule(
                                  ticketEntries,
                                  isLoading: ticketSnap.connectionState ==
                                          ConnectionState.waiting &&
                                      !ticketSnap.hasData,
                                ),
                              ],
                            ],
                          ),
                        _AdminNavTab.orders => _buildOrdersModule(
                            orderEntries,
                            isDesktop: isDesktop,
                            isLoading: orderSnap.connectionState ==
                                    ConnectionState.waiting &&
                                !orderSnap.hasData,
                          ),
                        _AdminNavTab.catalog => _buildCatalogModule(
                            products,
                            screenWidth: screenWidth,
                            isLoading: productSnap.connectionState ==
                                    ConnectionState.waiting &&
                                !productSnap.hasData,
                          ),
                        _AdminNavTab.dealers => _buildDealersModule(
                            dealers,
                            isDesktop: isDesktop,
                            isLoading: dealerSnap.connectionState ==
                                    ConnectionState.waiting &&
                                !dealerSnap.hasData,
                          ),
                        _AdminNavTab.service => _buildServiceModule(
                            ticketEntries,
                            isLoading: ticketSnap.connectionState ==
                                    ConnectionState.waiting &&
                                !ticketSnap.hasData,
                          ),
                      };

                      final syncError = orderSnap.error ??
                          productSnap.error ??
                          dealerSnap.error ??
                          ticketSnap.error;

                      final liveAlerts = _buildLiveAlerts(
                        orderEntries: orderEntries,
                        dealers: dealers,
                        ticketEntries: ticketEntries,
                      );
                      final unreadAlerts = liveAlerts
                          .where((a) => !_readAlertIds.contains(a.id))
                          .length;
                      final showKpis = _activeTab == _AdminNavTab.overview ||
                          _activeTab == _AdminNavTab.orders;

                      return Scaffold(
                        key: _scaffoldKey,
                        backgroundColor: AdminColors.canvas,
                        drawer: isDesktop
                            ? null
                            : Drawer(
                                width: 240,
                                backgroundColor: AdminColors.sidebar,
                                child: SafeArea(child: sidebarWidget),
                              ),
                        body: Row(
                          children: [
                            if (isDesktop)
                              SizedBox(width: 240, child: sidebarWidget),
                            Expanded(
                              child: Column(
                                children: [
                                  _buildTopBar(
                                    isDesktop: isDesktop,
                                    currentUser: currentUser,
                                    unreadAlerts: unreadAlerts,
                                    liveAlerts: liveAlerts,
                                  ),
                                  Expanded(
                                    child: SingleChildScrollView(
                                      padding: EdgeInsets.all(
                                        isDesktop ? 28 : 16,
                                      ),
                                      child: Center(
                                        child: ConstrainedBox(
                                          constraints: const BoxConstraints(
                                            maxWidth: 1440,
                                          ),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.stretch,
                                            children: [
                                              if (syncError != null) ...[
                                                _buildSyncErrorBanner(
                                                  syncError.toString(),
                                                ),
                                                const SizedBox(height: 16),
                                              ],
                                              if (showKpis) ...[
                                                _buildKpiGrid(
                                                  screenWidth: screenWidth,
                                                  totalRevenue: totalRevenue,
                                                  liveOrders:
                                                      orderEntries.length,
                                                  placedOrders: placedOrders,
                                                  dispatchedOrders:
                                                      dispatchedOrders,
                                                  approvedDealers:
                                                      approvedDealers,
                                                  pendingDealers:
                                                      pendingDealers,
                                                  totalDealers: dealers.length,
                                                  openTickets: openTickets,
                                                  totalTickets:
                                                      ticketEntries.length,
                                                ),
                                                const SizedBox(height: 24),
                                              ],
                                              activeBody,
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildSidebar({
    required bool isMobile,
    required AppUser? currentUser,
    required int orderCount,
    required int productCount,
    required int pendingDealerCount,
    required int openTicketCount,
  }) {
    int? badgeFor(_AdminNavTab tab) {
      return switch (tab) {
        _AdminNavTab.overview => null,
        _AdminNavTab.catalog => productCount > 0 ? productCount : null,
        _AdminNavTab.orders => orderCount > 0 ? orderCount : null,
        _AdminNavTab.dealers =>
          pendingDealerCount > 0 ? pendingDealerCount : null,
        _AdminNavTab.service => openTicketCount > 0 ? openTicketCount : null,
      };
    }

    Color badgeBgFor(_AdminNavTab tab, bool active) {
      if (active) return Colors.white.withValues(alpha: 0.20);
      return switch (tab) {
        _AdminNavTab.dealers => const Color(0xFF0284C7).withValues(alpha: 0.22),
        _AdminNavTab.service => const Color(0xFF0EA5E9).withValues(alpha: 0.22),
        _ => const Color(0xFF1E293B),
      };
    }

    Color badgeTextFor(_AdminNavTab tab, bool active) {
      if (active) return Colors.white;
      return switch (tab) {
        _AdminNavTab.dealers => const Color(0xFFBAE6FD),
        _AdminNavTab.service => const Color(0xFFBAE6FD),
        _ => const Color(0xFFE2E8F0),
      };
    }

    final initial = (currentUser?.email.isNotEmpty ?? false)
        ? currentUser!.email[0].toUpperCase()
        : 'A';

    return Container(
      decoration: const BoxDecoration(
        color: AdminColors.sidebar,
        border: Border(
          right: BorderSide(color: AdminColors.sidebarBorder),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Brand Header
          Container(
            height: 68,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: AdminColors.sidebarBorder),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: AdminColors.primary,
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: [
                      BoxShadow(
                        color: AdminColors.primary.withValues(alpha: 0.32),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.water_drop_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'AquaPure',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                        ),
                      ),
                      Text(
                        'Admin Console',
                        style: TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isMobile)
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 19),
                    color: const Color(0xFF64748B),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
              ],
            ),
          ),

          // Nav List + Live Sync Pill
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(12, 0, 12, 8),
                  child: Text(
                    'WORKSPACE',
                    style: TextStyle(
                      color: Color(0xFF475569),
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.0,
                    ),
                  ),
                ),
                ..._AdminNavTab.values.map((tab) {
                  final active = _activeTab == tab;
                  final badge = badgeFor(tab);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Material(
                      color: active ? AdminColors.primary : Colors.transparent,
                      borderRadius: BorderRadius.circular(9),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(9),
                        hoverColor: active
                            ? AdminColors.primaryHover
                            : Colors.white.withValues(alpha: 0.06),
                        onTap: () {
                          setState(() => _activeTab = tab);
                          if (isMobile) Navigator.of(context).pop();
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 11,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                tab.icon,
                                size: 18,
                                color: active
                                    ? Colors.white
                                    : const Color(0xFF64748B),
                              ),
                              const SizedBox(width: 11),
                              Expanded(
                                child: Text(
                                  tab.label,
                                  style: TextStyle(
                                    color: active
                                        ? Colors.white
                                        : const Color(0xFFE2E8F0),
                                    fontSize: 13.5,
                                    fontWeight: active
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                                ),
                              ),
                              if (badge != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: badgeBgFor(tab, active),
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: Text(
                                    '$badge',
                                    style: TextStyle(
                                      color: badgeTextFor(tab, active),
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 18),
                // Live Firebase Sync Pill
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AdminColors.sidebarCard,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AdminColors.sidebarBorder),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _LiveDot(),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Live Sync Active',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Color(0xFFE2E8F0),
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Firebase',
                            style: TextStyle(
                              color: Color(0xFF64748B),
                              fontSize: 11,
                            ),
                          ),
                          Text(
                            'aquapure-16fa3',
                            style: TextStyle(
                              color: Color(0xFFE2E8F0),
                              fontSize: 11,
                              fontFamily: 'monospace',
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Cloudinary',
                            style: TextStyle(
                              color: Color(0xFF64748B),
                              fontSize: 11,
                            ),
                          ),
                          Text(
                            CloudinaryUploadService.cloudName,
                            style: TextStyle(
                              color: Color(0xFFE2E8F0),
                              fontSize: 11,
                              fontFamily: 'monospace',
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

          // Admin Profile Footer (matches Sidebar.jsx)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              border: Border(
                top: BorderSide(color: AdminColors.sidebarBorder),
              ),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: AdminColors.primary.withValues(alpha: 0.25),
                  child: Text(
                    initial,
                    style: const TextStyle(
                      color: Color(0xFFBAE6FD),
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        currentUser?.name ?? 'AquaPure Admin',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        currentUser?.email ?? AppConstants.adminEmail,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 10.5,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Back to Store',
                  icon: const Icon(Icons.logout_rounded, size: 17),
                  color: const Color(0xFF64748B),
                  hoverColor: const Color(0xFF1E293B),
                  onPressed: () {
                    if (isMobile) Navigator.of(context).pop();
                    Navigator.of(context).maybePop();
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar({
    required bool isDesktop,
    required AppUser? currentUser,
    required int unreadAlerts,
    required List<_AdminAlert> liveAlerts,
  }) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AdminColors.border)),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Container(
              height: 64,
              padding: EdgeInsets.symmetric(horizontal: isDesktop ? 28 : 14),
              child: Row(
                children: [
                  if (!isDesktop) ...[
                    Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: AdminColors.border),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: 'Open Menu',
                        icon: const Icon(
                          Icons.menu_rounded,
                          size: 20,
                          color: AdminColors.textSecondary,
                        ),
                        onPressed: () =>
                            _scaffoldKey.currentState?.openDrawer(),
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _activeTab.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: isDesktop ? 18 : 16,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                            color: AdminColors.textPrimary,
                          ),
                        ),
                        if (isDesktop)
                          Text(
                            _activeTab.subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AdminColors.textMuted,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (isDesktop) ...[
                    SizedBox(
                      width: 260,
                      height: 36,
                      child: _buildSearchInput(),
                    ),
                    const SizedBox(width: 10),
                  ],
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AdminColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: EdgeInsets.symmetric(
                        horizontal: isDesktop ? 14 : 10,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: () => _openProductModal(),
                    icon: const Icon(Icons.add_rounded, size: 16),
                    label: Text(
                      isDesktop ? 'Add Product' : 'Add',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Tooltip(
                    message: unreadAlerts > 0
                        ? '$unreadAlerts unread alert(s)'
                        : 'All caught up',
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () => _openNotificationsPanel(liveAlerts),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AdminColors.border),
                            ),
                            child: const Icon(
                              Icons.notifications_none_rounded,
                              size: 18,
                              color: AdminColors.textSecondary,
                            ),
                          ),
                          if (unreadAlerts > 0)
                            Positioned(
                              right: -4,
                              top: -4,
                              child: Container(
                                constraints: const BoxConstraints(
                                  minWidth: 16,
                                  minHeight: 16,
                                ),
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 4),
                                decoration: const BoxDecoration(
                                  color: AdminColors.roseSolid,
                                  borderRadius:
                                      BorderRadius.all(Radius.circular(99)),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  unreadAlerts > 9 ? '9+' : '$unreadAlerts',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (!isDesktop)
              Container(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
                child: SizedBox(height: 36, child: _buildSearchInput()),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchInput() {
    return TextField(
      controller: _searchCtrl,
      onChanged: (val) => setState(() => _search = val),
      style: const TextStyle(fontSize: 12.5, color: AdminColors.textPrimary),
      decoration: InputDecoration(
        hintText: 'Search orders, products, dealers...',
        hintStyle: const TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
        prefixIcon: const Icon(
          Icons.search_rounded,
          size: 17,
          color: Color(0xFF64748B),
        ),
        suffixIcon: _search.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.close_rounded, size: 16),
                color: const Color(0xFF64748B),
                onPressed: () {
                  _searchCtrl.clear();
                  setState(() => _search = '');
                },
              )
            : null,
        filled: true,
        fillColor: AdminColors.canvas,
        contentPadding: const EdgeInsets.symmetric(horizontal: 10),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AdminColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AdminColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AdminColors.primary, width: 1.5),
        ),
      ),
    );
  }

  Widget _buildSyncErrorBanner(String message) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AdminColors.amberBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AdminColors.amberBorder),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            size: 18,
            color: AdminColors.amberText,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Firestore sync warning: $message',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AdminColors.amberText,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKpiGrid({
    required double screenWidth,
    required double totalRevenue,
    required int liveOrders,
    required int placedOrders,
    required int dispatchedOrders,
    required int approvedDealers,
    required int pendingDealers,
    required int totalDealers,
    required int openTickets,
    required int totalTickets,
  }) {
    final cards = [
      _KpiCardData(
        label: 'Total Revenue',
        value: AppFormatters.inr(totalRevenue),
        meta: '$liveOrders total order${liveOrders == 1 ? '' : 's'}',
        icon: Icons.currency_rupee_rounded,
        iconBg: AdminColors.blueBg,
        iconBorder: AdminColors.blueBorder,
        iconColor: AdminColors.primary,
      ),
      _KpiCardData(
        label: 'Live Orders Count',
        value: '$liveOrders',
        meta: '$placedOrders placed · $dispatchedOrders dispatched',
        icon: Icons.inventory_2_outlined,
        iconBg: AdminColors.indigoBg,
        iconBorder: const Color(0xFFA7F3D0),
        iconColor: AdminColors.indigoText,
      ),
      _KpiCardData(
        label: 'Approved Dealers',
        value: '$approvedDealers',
        meta: pendingDealers > 0
            ? '$pendingDealers awaiting approval'
            : 'All $totalDealers verified',
        icon: Icons.verified_user_outlined,
        iconBg: AdminColors.emeraldBg,
        iconBorder: AdminColors.emeraldBorder,
        iconColor: AdminColors.emeraldSolid,
      ),
      _KpiCardData(
        label: 'Open Service Tickets',
        value: '$openTickets',
        meta: '$totalTickets total booking${totalTickets == 1 ? '' : 's'}',
        icon: Icons.build_outlined,
        iconBg: AdminColors.amberBg,
        iconBorder: AdminColors.amberBorder,
        iconColor: AdminColors.amberText,
      ),
    ];

    final columns = screenWidth >= 1150
        ? 4
        : (screenWidth >= 600 ? 2 : 1);

    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = 14.0;
        final itemWidth =
            (constraints.maxWidth - (spacing * (columns - 1))) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: cards
              .map((card) => SizedBox(width: itemWidth, child: _KpiCard(card)))
              .toList(),
        );
      },
    );
  }

  // ──────────────────────────────────────────────────────────────────────────
  // 1. LIVE ORDERS MODULE
  // ──────────────────────────────────────────────────────────────────────────

  Widget _buildOrdersModule(
    List<({String docId, OrderModel order})> entries, {
    required bool isDesktop,
    required bool isLoading,
  }) {
    final q = _search.trim().toLowerCase();
    const statuses = ['Placed', 'Dispatched', 'Delivered'];

    final filtered = entries.where((e) {
      final o = e.order;
      final normStatus = statuses.contains(o.status) ? o.status : 'Placed';
      if (_orderStatusFilter != 'All' && normStatus != _orderStatusFilter) {
        return false;
      }
      if (q.isEmpty) return true;
      final itemsText =
          o.items.map((item) => item['name']?.toString() ?? '').join(' ');
      return [
        o.orderId,
        e.docId,
        o.customerName,
        o.customerEmail,
        o.customerPhone,
        o.role,
        o.deliveryAddress,
        normStatus,
        itemsText,
      ].join(' ').toLowerCase().contains(q);
    }).toList();

    return _SectionCard(
      header: Wrap(
        spacing: 12,
        runSpacing: 10,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Live Orders Command Center',
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  color: AdminColors.textPrimary,
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: AdminColors.emeraldBg,
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: AdminColors.emeraldBorder),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.sensors_rounded,
                      size: 13,
                      color: AdminColors.emeraldText,
                    ),
                    SizedBox(width: 4),
                    Text(
                      'Real-Time',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AdminColors.emeraldText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          _FilterPillGroup(
            options: const ['All', 'Placed', 'Dispatched', 'Delivered'],
            selected: _orderStatusFilter,
            onSelect: (val) => setState(() => _orderStatusFilter = val),
          ),
        ],
      ),
      child: isLoading
          ? const _LoadingState()
          : filtered.isEmpty
              ? const _EmptyState(
                  icon: Icons.inventory_2_outlined,
                  title: 'No orders found',
                  subtitle:
                      'New orders placed on the mobile app appear here instantly without refreshing.',
                )
              : isDesktop
                  ? SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minWidth: 880),
                        child: DataTable(
                          headingRowColor: WidgetStateProperty.all(
                            AdminColors.canvas,
                          ),
                          headingTextStyle: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                            color: AdminColors.textMuted,
                          ),
                          dataRowMinHeight: 72,
                          dataRowMaxHeight: 96,
                          horizontalMargin: 20,
                          columnSpacing: 22,
                          dividerThickness: 0.7,
                          columns: const [
                            DataColumn(label: Text('ORDER ID')),
                            DataColumn(label: Text('CUSTOMER / DEALER')),
                            DataColumn(label: Text('ITEMS & ADDRESS')),
                            DataColumn(label: Text('TOTAL (₹)')),
                            DataColumn(label: Text('PLACED')),
                            DataColumn(label: Text('STATUS')),
                          ],
                          rows: filtered.map((e) {
                            final o = e.order;
                            final status = statuses.contains(o.status)
                                ? o.status
                                : 'Placed';
                            final isDealer =
                                o.role.toLowerCase() == 'dealer';
                            final itemSummary = o.items.isEmpty
                                ? 'No item details'
                                : o.items.map((item) {
                                    final qty =
                                        item['qty'] ?? item['quantity'] ?? 1;
                                    return '${item['name'] ?? 'Item'} ×$qty';
                                  }).join(', ');

                            return DataRow(
                              cells: [
                                DataCell(
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AdminColors.blueBg,
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(
                                        color: AdminColors.blueBorder,
                                      ),
                                    ),
                                    child: Text(
                                      o.orderId.isNotEmpty
                                          ? o.orderId
                                          : e.docId,
                                      style: const TextStyle(
                                        fontFamily: 'monospace',
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
                                        color: AdminColors.primary,
                                      ),
                                    ),
                                  ),
                                ),
                                DataCell(
                                  Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            o.customerName.isNotEmpty
                                                ? o.customerName
                                                : 'Customer',
                                            style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                              color: AdminColors.textPrimary,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          _RoleTag(isDealer: isDealer),
                                        ],
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        o.customerEmail.isNotEmpty
                                            ? o.customerEmail
                                            : '—',
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          color: AdminColors.textMuted,
                                        ),
                                      ),
                                      if (o.customerPhone.isNotEmpty)
                                        Text(
                                          o.customerPhone,
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: Color(0xFF64748B),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                DataCell(
                                  SizedBox(
                                    width: 240,
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          itemSummary,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: AdminColors.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Row(
                                          children: [
                                            const Icon(
                                              Icons.location_on_outlined,
                                              size: 13,
                                              color: Color(0xFF64748B),
                                            ),
                                            const SizedBox(width: 3),
                                            Expanded(
                                              child: Text(
                                                o.deliveryAddress.isNotEmpty
                                                    ? o.deliveryAddress
                                                    : 'Address not provided',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                  color: AdminColors.textMuted,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                DataCell(
                                  Text(
                                    AppFormatters.inr(o.totalAmount),
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                      color: AdminColors.textPrimary,
                                    ),
                                  ),
                                ),
                                DataCell(
                                  Text(
                                    _shortDateFmt.format(o.createdAt),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AdminColors.textMuted,
                                    ),
                                  ),
                                ),
                                DataCell(
                                  _OrderStatusDropdown(
                                    value: status,
                                    onChanged: (next) {
                                      if (next != null && next != status) {
                                        _updateOrderStatus(
                                          e.docId,
                                          o.orderId.isNotEmpty
                                              ? o.orderId
                                              : e.docId,
                                          next,
                                        );
                                      }
                                    },
                                  ),
                                ),
                              ],
                            );
                          }).toList(),
                        ),
                      ),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) =>
                          const Divider(height: 1, color: AdminColors.border),
                      itemBuilder: (context, idx) {
                        final e = filtered[idx];
                        final o = e.order;
                        final status = statuses.contains(o.status)
                            ? o.status
                            : 'Placed';
                        final isDealer = o.role.toLowerCase() == 'dealer';
                        final itemSummary = o.items.isEmpty
                            ? 'No item details'
                            : o.items.map((item) {
                                final qty =
                                    item['qty'] ?? item['quantity'] ?? 1;
                                return '${item['name'] ?? 'Item'} ×$qty';
                              }).join(', ');
                        return Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      o.orderId.isNotEmpty
                                          ? o.orderId
                                          : e.docId,
                                      style: const TextStyle(
                                        fontFamily: 'monospace',
                                        fontWeight: FontWeight.w800,
                                        fontSize: 12.5,
                                        color: AdminColors.primary,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    AppFormatters.inr(o.totalAmount),
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      color: AdminColors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      o.customerName.isNotEmpty
                                          ? o.customerName
                                          : 'Customer',
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  _RoleTag(isDealer: isDealer),
                                ],
                              ),
                              Text(
                                '${o.customerEmail}${o.customerPhone.isNotEmpty ? ' · ${o.customerPhone}' : ''}',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AdminColors.textMuted,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                itemSummary,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AdminColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                o.deliveryAddress.isNotEmpty
                                    ? o.deliveryAddress
                                    : 'Address not provided',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AdminColors.textMuted,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  _OrderStatusBadge(status),
                                  const Spacer(),
                                  _OrderStatusDropdown(
                                    value: status,
                                    onChanged: (next) {
                                      if (next != null && next != status) {
                                        _updateOrderStatus(
                                          e.docId,
                                          o.orderId.isNotEmpty
                                              ? o.orderId
                                              : e.docId,
                                          next,
                                        );
                                      }
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
    );
  }

  // ──────────────────────────────────────────────────────────────────────────
  // 2. PRODUCT CATALOG MODULE
  // ──────────────────────────────────────────────────────────────────────────

  Widget _buildCatalogModule(
    List<_AdminProductEntry> products, {
    required double screenWidth,
    required bool isLoading,
  }) {
    final q = _search.trim().toLowerCase();
    final filtered = products.where((p) {
      if (_catalogCategoryFilter != 'All' &&
          p.category != _catalogCategoryFilter) {
        return false;
      }
      if (q.isEmpty) return true;
      return [
        p.name,
        p.brand,
        p.category,
        p.rawCategory,
        p.description,
        p.specs.join(' '),
      ].join(' ').toLowerCase().contains(q);
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Header Toolbar
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AdminColors.border),
          ),
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Product Catalog Manager',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: AdminColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${products.length} live product${products.length == 1 ? '' : 's'} in Firestore · Direct Cloudinary CDN uploads',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AdminColors.textMuted,
                    ),
                  ),
                ],
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AdminColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed: () => _openProductModal(),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text(
                  '+ Add New Product',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Category Filter Pills + Grid/List Toggle
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AdminColors.border),
          ),
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _FilterPillGroup(
                options: const ['All', ...kAdminProductCategories],
                selected: _catalogCategoryFilter,
                onSelect: (val) =>
                    setState(() => _catalogCategoryFilter = val),
              ),
              Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: AdminColors.canvas,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AdminColors.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _ViewToggleBtn(
                      icon: Icons.grid_view_rounded,
                      active: _catalogGridView,
                      tooltip: 'Grid View',
                      onTap: () => setState(() => _catalogGridView = true),
                    ),
                    _ViewToggleBtn(
                      icon: Icons.view_list_rounded,
                      active: !_catalogGridView,
                      tooltip: 'List View',
                      onTap: () => setState(() => _catalogGridView = false),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        if (isLoading)
          const _SectionCard(child: _LoadingState())
        else if (filtered.isEmpty)
          _SectionCard(
            child: _EmptyState(
              icon: Icons.image_search_rounded,
              title: 'No matching products',
              subtitle:
                  'Try adjusting your search or category filter, or add a new product.',
              action: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AdminColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed: () => _openProductModal(),
                icon: const Icon(Icons.add_rounded, size: 17),
                label: const Text('Add New Product'),
              ),
            ),
          )
        else if (_catalogGridView)
          LayoutBuilder(
            builder: (context, constraints) {
              const spacing = 14.0;
              final cols = constraints.maxWidth >= 1100
                  ? 4
                  : (constraints.maxWidth >= 780
                      ? 3
                      : (constraints.maxWidth >= 480 ? 2 : 1));
              final cardWidth =
                  (constraints.maxWidth - (spacing * (cols - 1))) / cols;
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: filtered
                    .map(
                      (p) => SizedBox(
                        width: cardWidth,
                        child: _buildProductCard(p),
                      ),
                    )
                    .toList(),
              );
            },
          )
        else
          _SectionCard(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 780),
                child: DataTable(
                  headingRowColor: WidgetStateProperty.all(AdminColors.canvas),
                  headingTextStyle: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                    color: AdminColors.textMuted,
                  ),
                  dataRowMinHeight: 68,
                  dataRowMaxHeight: 78,
                  horizontalMargin: 18,
                  columnSpacing: 20,
                  columns: const [
                    DataColumn(label: Text('PRODUCT')),
                    DataColumn(label: Text('CATEGORY')),
                    DataColumn(label: Text('RETAIL')),
                    DataColumn(label: Text('DEALER')),
                    DataColumn(label: Text('STOCK')),
                    DataColumn(label: Text('ACTIONS')),
                  ],
                  rows: filtered.map((p) {
                    return DataRow(
                      cells: [
                        DataCell(
                          Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: AdminColors.canvas,
                                  borderRadius: BorderRadius.circular(8),
                                  border:
                                      Border.all(color: AdminColors.border),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: p.imageUrl.isNotEmpty
                                    ? Image.network(
                                        p.imageUrl,
                                        fit: BoxFit.contain,
                                        errorBuilder: (_, __, ___) =>
                                            const Icon(
                                          Icons.image_not_supported_outlined,
                                          size: 18,
                                          color: Color(0xFF64748B),
                                        ),
                                      )
                                    : const Icon(
                                        Icons.image_outlined,
                                        size: 18,
                                        color: Color(0xFF64748B),
                                      ),
                              ),
                              const SizedBox(width: 10),
                              SizedBox(
                                width: 210,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      p.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: AdminColors.textPrimary,
                                      ),
                                    ),
                                    Text(
                                      p.brand,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AdminColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        DataCell(
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AdminColors.canvas,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: AdminColors.border),
                            ),
                            child: Text(
                              p.category,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: AdminColors.textSecondary,
                              ),
                            ),
                          ),
                        ),
                        DataCell(
                          Text(
                            AppFormatters.inr(p.retailPrice),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AdminColors.textPrimary,
                            ),
                          ),
                        ),
                        DataCell(
                          Text(
                            AppFormatters.inr(p.wholesalePrice),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AdminColors.emeraldText,
                            ),
                          ),
                        ),
                        DataCell(
                          Text(
                            '${p.stock}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              color: AdminColors.textSecondary,
                            ),
                          ),
                        ),
                        DataCell(
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AdminColors.textSecondary,
                                  side: const BorderSide(
                                    color: AdminColors.border,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 8,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                onPressed: () =>
                                    _openProductModal(existing: p),
                                icon:
                                    const Icon(Icons.edit_outlined, size: 14),
                                label: const Text(
                                  'Edit / Photo',
                                  style: TextStyle(fontSize: 12),
                                ),
                              ),
                              const SizedBox(width: 6),
                              IconButton(
                                tooltip: 'Delete Product',
                                style: IconButton.styleFrom(
                                  side: const BorderSide(
                                    color: AdminColors.border,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  size: 17,
                                  color: AdminColors.roseText,
                                ),
                                onPressed: () => _confirmDeleteProduct(p),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildProductCard(_AdminProductEntry product) {
    final retail = product.retailPrice;
    final wholesale = product.wholesalePrice;
    final mrp = product.mrp;
    final discountPct = retail > 0
        ? (((retail - wholesale) / retail) * 100).round().clamp(0, 100)
        : 0;
    final inGoodStock = product.stock > 5;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AdminColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Image Preview Header
          Container(
            height: 158,
            decoration: const BoxDecoration(
              color: AdminColors.canvas,
              border: Border(bottom: BorderSide(color: AdminColors.border)),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (product.imageUrl.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.all(10),
                    child: Image.network(
                      product.imageUrl,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.broken_image_outlined,
                        size: 32,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  )
                else
                  const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.image_outlined,
                        size: 32,
                        color: Color(0xFF64748B),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'No Photo',
                        style: TextStyle(
                          fontSize: 11,
                          color: AdminColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                Positioned(
                  left: 10,
                  top: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.95),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: AdminColors.border),
                    ),
                    child: Text(
                      product.category,
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AdminColors.textSecondary,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: 10,
                  top: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: inGoodStock
                          ? AdminColors.emeraldBg
                          : AdminColors.roseBg,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: inGoodStock
                            ? AdminColors.emeraldBorder
                            : AdminColors.roseBorder,
                      ),
                    ),
                    child: Text(
                      '${product.stock} in stock',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: inGoodStock
                            ? AdminColors.emeraldText
                            : AdminColors.roseText,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Content
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.brand,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 2),
                SizedBox(
                  height: 38,
                  child: Text(
                    product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      height: 1.3,
                      color: AdminColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AdminColors.canvas,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFF8FAFC)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Retail Price',
                              style: TextStyle(
                                fontSize: 10,
                                color: AdminColors.textMuted,
                              ),
                            ),
                            Text(
                              AppFormatters.inr(retail),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: AdminColors.textPrimary,
                              ),
                            ),
                            if (mrp > retail)
                              Text(
                                'MRP ${AppFormatters.inr(mrp)}',
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: Color(0xFF64748B),
                                  decoration: TextDecoration.lineThrough,
                                ),
                              ),
                          ],
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 32,
                        color: AdminColors.border,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Dealer Price',
                              style: TextStyle(
                                fontSize: 10,
                                color: AdminColors.textMuted,
                              ),
                            ),
                            Text(
                              AppFormatters.inr(wholesale),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: AdminColors.emeraldText,
                              ),
                            ),
                            Text(
                              '-$discountPct%',
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: AdminColors.emeraldSolid,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AdminColors.textSecondary,
                          backgroundColor: Colors.white,
                          side: const BorderSide(color: AdminColors.border),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        onPressed: () => _openProductModal(existing: product),
                        icon: const Icon(Icons.edit_outlined, size: 14),
                        label: const Text(
                          'Edit / Photo',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 36,
                      height: 36,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          padding: EdgeInsets.zero,
                          foregroundColor: AdminColors.roseText,
                          side: const BorderSide(color: AdminColors.border),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        onPressed: () => _confirmDeleteProduct(product),
                        child: const Icon(
                          Icons.delete_outline_rounded,
                          size: 16,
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
  }

  // ──────────────────────────────────────────────────────────────────────────
  // 3. DEALER APPROVALS MODULE
  // ──────────────────────────────────────────────────────────────────────────

  Widget _buildDealersModule(
    List<AppUser> dealers, {
    required bool isDesktop,
    required bool isLoading,
  }) {
    final q = _search.trim().toLowerCase();
    final filtered = dealers.where((d) {
      if (_dealerFilter == 'Pending' && d.isApproved) return false;
      if (_dealerFilter == 'Approved' && !d.isApproved) return false;
      if (q.isEmpty) return true;
      return [
        d.name,
        d.shopName ?? '',
        d.gstin ?? '',
        d.email,
        d.phone,
        d.referralCode,
      ].join(' ').toLowerCase().contains(q);
    }).toList();

    final approvedCount = dealers.where((d) => d.isApproved).length;
    final pendingCount = dealers.length - approvedCount;

    return _SectionCard(
      header: Wrap(
        spacing: 12,
        runSpacing: 10,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Dealer Partner Approvals',
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  color: AdminColors.textPrimary,
                ),
              ),
              SizedBox(height: 2),
              Text(
                'Updates dealerApproved in Firestore instantly to unlock 30% wholesale pricing.',
                style: TextStyle(
                  fontSize: 12,
                  color: AdminColors.textMuted,
                ),
              ),
            ],
          ),
          _FilterPillGroup(
            options: [
              'All (${dealers.length})',
              'Pending ($pendingCount)',
              'Approved ($approvedCount)',
            ],
            selected: _dealerFilter == 'All'
                ? 'All (${dealers.length})'
                : _dealerFilter == 'Pending'
                    ? 'Pending ($pendingCount)'
                    : 'Approved ($approvedCount)',
            onSelect: (val) {
              if (val.startsWith('Pending')) {
                setState(() => _dealerFilter = 'Pending');
              } else if (val.startsWith('Approved')) {
                setState(() => _dealerFilter = 'Approved');
              } else {
                setState(() => _dealerFilter = 'All');
              }
            },
          ),
        ],
      ),
      child: isLoading
          ? const _LoadingState()
          : filtered.isEmpty
              ? const _EmptyState(
                  icon: Icons.storefront_outlined,
                  title: 'No dealer accounts found',
                  subtitle:
                      'Registered dealer partners (role == "dealer") appear here in real time.',
                )
              : isDesktop
                  ? SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minWidth: 820),
                        child: DataTable(
                          headingRowColor: WidgetStateProperty.all(
                            AdminColors.canvas,
                          ),
                          headingTextStyle: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                            color: AdminColors.textMuted,
                          ),
                          dataRowMinHeight: 68,
                          dataRowMaxHeight: 80,
                          horizontalMargin: 20,
                          columnSpacing: 22,
                          columns: const [
                            DataColumn(label: Text('DEALER NAME')),
                            DataColumn(label: Text('SHOP / AGENCY')),
                            DataColumn(label: Text('GSTIN')),
                            DataColumn(label: Text('EMAIL & PHONE')),
                            DataColumn(label: Text('STATUS')),
                            DataColumn(label: Text('ACTION')),
                          ],
                          rows: filtered.map((d) {
                            return DataRow(
                              cells: [
                                DataCell(
                                  Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        d.name,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: AdminColors.textPrimary,
                                        ),
                                      ),
                                      Text(
                                        'Ref: ${d.referralCode}',
                                        style: const TextStyle(
                                          fontFamily: 'monospace',
                                          fontSize: 10.5,
                                          color: Color(0xFF64748B),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                DataCell(
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.business_outlined,
                                        size: 14,
                                        color: Color(0xFF64748B),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        (d.shopName?.isNotEmpty ?? false)
                                            ? d.shopName!
                                            : '—',
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                          color: AdminColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                DataCell(
                                  Text(
                                    (d.gstin?.isNotEmpty ?? false)
                                        ? d.gstin!
                                        : '—',
                                    style: const TextStyle(
                                      fontFamily: 'monospace',
                                      fontSize: 12,
                                      color: AdminColors.textSecondary,
                                    ),
                                  ),
                                ),
                                DataCell(
                                  Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        d.email,
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                          color: AdminColors.textPrimary,
                                        ),
                                      ),
                                      Text(
                                        d.phone.isNotEmpty ? d.phone : '—',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: Color(0xFF64748B),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                DataCell(_DealerStatusPill(d.isApproved)),
                                DataCell(
                                  _DealerActionButton(
                                    approved: d.isApproved,
                                    onPressed: () =>
                                        _toggleDealerApproval(d, !d.isApproved),
                                  ),
                                ),
                              ],
                            );
                          }).toList(),
                        ),
                      ),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) =>
                          const Divider(height: 1, color: AdminColors.border),
                      itemBuilder: (context, idx) {
                        final d = filtered[idx];
                        return Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      d.name,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                        color: AdminColors.textPrimary,
                                      ),
                                    ),
                                  ),
                                  _DealerStatusPill(d.isApproved),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${d.shopName?.isNotEmpty == true ? d.shopName! : 'No Shop Name'} · GSTIN: ${d.gstin?.isNotEmpty == true ? d.gstin! : '—'}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AdminColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${d.email}${d.phone.isNotEmpty ? ' · ${d.phone}' : ''}',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AdminColors.textMuted,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Align(
                                alignment: Alignment.centerRight,
                                child: _DealerActionButton(
                                  approved: d.isApproved,
                                  onPressed: () =>
                                      _toggleDealerApproval(d, !d.isApproved),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
    );
  }

  // ──────────────────────────────────────────────────────────────────────────
  // 4. SERVICE DESK MODULE
  // ──────────────────────────────────────────────────────────────────────────

  Widget _buildServiceModule(
    List<({String docId, ServiceBooking ticket})> entries, {
    required bool isLoading,
  }) {
    final q = _search.trim().toLowerCase();
    final filtered = entries.where((e) {
      final t = e.ticket;
      final completed = t.status.toLowerCase() == 'completed';
      if (_ticketFilter == 'Open' && completed) return false;
      if (_ticketFilter == 'Completed' && !completed) return false;
      if (q.isEmpty) return true;
      return [
        t.id,
        e.docId,
        t.customerName,
        t.phone,
        t.productName,
        t.issueType,
        t.address,
        t.preferredDate,
      ].join(' ').toLowerCase().contains(q);
    }).toList();

    final completedCount = entries
        .where((e) => e.ticket.status.toLowerCase() == 'completed')
        .length;
    final openCount = entries.length - completedCount;

    return _SectionCard(
      header: Wrap(
        spacing: 12,
        runSpacing: 10,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Service & AMC Desk',
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  color: AdminColors.textPrimary,
                ),
              ),
              SizedBox(height: 2),
              Text(
                'Live customer installation, filter change, TDS check & AMC bookings from Firestore.',
                style: TextStyle(
                  fontSize: 12,
                  color: AdminColors.textMuted,
                ),
              ),
            ],
          ),
          _FilterPillGroup(
            options: [
              'All (${entries.length})',
              'Open ($openCount)',
              'Completed ($completedCount)',
            ],
            selected: _ticketFilter == 'All'
                ? 'All (${entries.length})'
                : _ticketFilter == 'Open'
                    ? 'Open ($openCount)'
                    : 'Completed ($completedCount)',
            onSelect: (val) {
              if (val.startsWith('Open')) {
                setState(() => _ticketFilter = 'Open');
              } else if (val.startsWith('Completed')) {
                setState(() => _ticketFilter = 'Completed');
              } else {
                setState(() => _ticketFilter = 'All');
              }
            },
          ),
        ],
      ),
      child: isLoading
          ? const _LoadingState()
          : filtered.isEmpty
              ? const _EmptyState(
                  icon: Icons.build_outlined,
                  title: 'No service requests found',
                  subtitle:
                      'Customer bookings submitted via Service Desk will show up live here.',
                )
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) =>
                      const Divider(height: 1, color: AdminColors.border),
                  itemBuilder: (context, idx) {
                    final e = filtered[idx];
                    final t = e.ticket;
                    final isCompleted = t.status.toLowerCase() == 'completed';

                    return Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 16,
                      ),
                      child: Wrap(
                        spacing: 14,
                        runSpacing: 12,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 680),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(
                                      t.id.isNotEmpty ? t.id : e.docId,
                                      style: const TextStyle(
                                        fontFamily: 'monospace',
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: AdminColors.primary,
                                      ),
                                    ),
                                    Text(
                                      t.issueType,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: AdminColors.textPrimary,
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isCompleted
                                            ? AdminColors.emeraldBg
                                            : AdminColors.blueBg,
                                        borderRadius: BorderRadius.circular(99),
                                        border: Border.all(
                                          color: isCompleted
                                              ? AdminColors.emeraldBorder
                                              : AdminColors.blueBorder,
                                        ),
                                      ),
                                      child: Text(
                                        t.status.isNotEmpty
                                            ? t.status
                                            : 'Scheduled',
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700,
                                          color: isCompleted
                                              ? AdminColors.emeraldText
                                              : AdminColors.primary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 12,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(
                                      '${t.customerName}${t.phone.isNotEmpty ? ' · ${t.phone}' : ''}',
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: AdminColors.textSecondary,
                                      ),
                                    ),
                                    if (t.productName.isNotEmpty)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 7,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFF8FAFC),
                                          borderRadius:
                                              BorderRadius.circular(5),
                                        ),
                                        child: Text(
                                          t.productName,
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: AdminColors.textSecondary,
                                          ),
                                        ),
                                      ),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.event_available_outlined,
                                          size: 13.5,
                                          color: Color(0xFF64748B),
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          'Slot: ${t.preferredDate.isNotEmpty ? t.preferredDate : 'Not specified'}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AdminColors.textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                if (t.address.isNotEmpty) ...[
                                  const SizedBox(height: 5),
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Icon(
                                        Icons.location_on_outlined,
                                        size: 14,
                                        color: Color(0xFF64748B),
                                      ),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          t.address,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AdminColors.textMuted,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                                if (t.notes.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    'Note: ${t.notes}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontStyle: FontStyle.italic,
                                      color: Color(0xFF64748B),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          if (isCompleted)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: AdminColors.emeraldBg,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: AdminColors.emeraldBorder,
                                ),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.check_circle_rounded,
                                    size: 15,
                                    color: AdminColors.emeraldText,
                                  ),
                                  SizedBox(width: 6),
                                  Text(
                                    'Completed',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: AdminColors.emeraldText,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AdminColors.primary,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              onPressed: () => _completeTicket(
                                e.docId,
                                t.id.isNotEmpty ? t.id : e.docId,
                              ),
                              icon: const Icon(
                                Icons.check_circle_outline_rounded,
                                size: 15,
                              ),
                              label: const Text(
                                'Mark Completed',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SHARED ENTERPRISE SAAS UI PRIMITIVES
// ─────────────────────────────────────────────────────────────────────────────

class _LiveDot extends StatelessWidget {
  const _LiveDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 8,
      height: 8,
      decoration: const BoxDecoration(
        color: Color(0xFF34D399),
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Color(0x8034D399),
            blurRadius: 6,
            spreadRadius: 1,
          ),
        ],
      ),
    );
  }
}

class _KpiCardData {
  final String label;
  final String value;
  final String meta;
  final IconData icon;
  final Color iconBg;
  final Color iconBorder;
  final Color iconColor;

  const _KpiCardData({
    required this.label,
    required this.value,
    required this.meta,
    required this.icon,
    required this.iconBg,
    required this.iconBorder,
    required this.iconColor,
  });
}

class _KpiCard extends StatelessWidget {
  final _KpiCardData data;
  const _KpiCard(this.data);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AdminColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A0F172A),
            blurRadius: 4,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data.label,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AdminColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      data.value,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                        color: AdminColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: data.iconBg,
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: data.iconBorder),
                ),
                child: Icon(data.icon, size: 19, color: data.iconColor),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            data.meta,
            style: const TextStyle(
              fontSize: 11.5,
              color: AdminColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final Widget? header;
  final Widget child;

  const _SectionCard({this.header, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AdminColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A0F172A),
            blurRadius: 4,
            offset: Offset(0, 1),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (header != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: AdminColors.border)),
              ),
              child: header,
            ),
          child,
        ],
      ),
    );
  }
}

class _FilterPillGroup extends StatelessWidget {
  final List<String> options;
  final String selected;
  final ValueChanged<String> onSelect;

  const _FilterPillGroup({
    required this.options,
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: options.map((opt) {
        final active = opt == selected;
        return InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => onSelect(opt),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(
              color: active ? AdminColors.sidebar : AdminColors.canvas,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: active ? AdminColors.sidebar : AdminColors.border,
              ),
            ),
            child: Text(
              opt,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: active ? Colors.white : AdminColors.textSecondary,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _ViewToggleBtn extends StatelessWidget {
  final IconData icon;
  final bool active;
  final String tooltip;
  final VoidCallback onTap;

  const _ViewToggleBtn({
    required this.icon,
    required this.active,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: active ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
            boxShadow: active
                ? const [
                    BoxShadow(
                      color: Color(0x140F172A),
                      blurRadius: 2,
                      offset: Offset(0, 1),
                    ),
                  ]
                : null,
          ),
          child: Icon(
            icon,
            size: 16,
            color: active ? AdminColors.primary : const Color(0xFF64748B),
          ),
        ),
      ),
    );
  }
}

class _OrderStatusBadge extends StatelessWidget {
  final String status;
  const _OrderStatusBadge(this.status);

  @override
  Widget build(BuildContext context) {
    final (bg, border, fg) = switch (status) {
      'Delivered' => (
          AdminColors.emeraldBg,
          AdminColors.emeraldBorder,
          AdminColors.emeraldText,
        ),
      'Dispatched' => (
          AdminColors.blueBg,
          AdminColors.blueBorder,
          AdminColors.primary,
        ),
      _ => (
          AdminColors.amberBg,
          AdminColors.amberBorder,
          AdminColors.amberText,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: border),
      ),
      child: Text(
        status,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}

class _OrderStatusDropdown extends StatelessWidget {
  final String value;
  final ValueChanged<String?> onChanged;

  const _OrderStatusDropdown({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final (bg, border, fg) = switch (value) {
      'Delivered' => (
          AdminColors.emeraldBg,
          AdminColors.emeraldBorder,
          AdminColors.emeraldText,
        ),
      'Dispatched' => (
          AdminColors.blueBg,
          AdminColors.blueBorder,
          AdminColors.primary,
        ),
      _ => (
          AdminColors.amberBg,
          AdminColors.amberBorder,
          AdminColors.amberText,
        ),
    };

    return Container(
      height: 34,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isDense: true,
          dropdownColor: Colors.white,
          iconEnabledColor: fg,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: fg,
          ),
          items: const ['Placed', 'Dispatched', 'Delivered']
              .map(
                (s) => DropdownMenuItem<String>(
                  value: s,
                  child: Text(
                    s,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AdminColors.textPrimary,
                    ),
                  ),
                ),
              )
              .toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}

class _RoleTag extends StatelessWidget {
  final bool isDealer;
  const _RoleTag({required this.isDealer});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
      decoration: BoxDecoration(
        color: isDealer ? AdminColors.indigoBg : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        isDealer ? 'DEALER' : 'CUSTOMER',
        style: TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
          color: isDealer ? AdminColors.indigoText : AdminColors.textSecondary,
        ),
      ),
    );
  }
}

class _DealerStatusPill extends StatelessWidget {
  final bool approved;
  const _DealerStatusPill(this.approved);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: approved ? AdminColors.emeraldBg : AdminColors.amberBg,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(
          color: approved ? AdminColors.emeraldBorder : AdminColors.amberBorder,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            approved
                ? Icons.check_circle_rounded
                : Icons.pending_actions_rounded,
            size: 13,
            color: approved ? AdminColors.emeraldText : AdminColors.amberText,
          ),
          const SizedBox(width: 4),
          Text(
            approved ? 'Approved' : 'Pending',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: approved ? AdminColors.emeraldText : AdminColors.amberText,
            ),
          ),
        ],
      ),
    );
  }
}

class _DealerActionButton extends StatelessWidget {
  final bool approved;
  final VoidCallback onPressed;

  const _DealerActionButton({
    required this.approved,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    if (approved) {
      return OutlinedButton(
        style: OutlinedButton.styleFrom(
          backgroundColor: AdminColors.roseBg,
          foregroundColor: AdminColors.roseText,
          side: const BorderSide(color: AdminColors.roseBorder),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        onPressed: onPressed,
        child: const Text(
          'Revoke',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
        ),
      );
    }

    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: AdminColors.emeraldSolid,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
      onPressed: onPressed,
      child: const Text(
        'Approve',
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(48),
      child: Center(
        child: CircularProgressIndicator(color: AdminColors.primary),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? action;

  const _EmptyState({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 24, color: const Color(0xFF64748B)),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AdminColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              color: AdminColors.textMuted,
            ),
          ),
          if (action != null) ...[
            const SizedBox(height: 14),
            action!,
          ],
        ],
      ),
    );
  }
}
