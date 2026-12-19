import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/aqua_background.dart';
import '../../../core/widgets/glass_card.dart';
import '../models/order_model.dart';

/// Digital Tax Invoice view centered inside maxWidth 920px with GST
/// breakdown, payment ID, and delivery coordinates.
class InvoiceScreen extends StatelessWidget {
  final OrderModel order;
  final bool showDeliveryBanner;

  const InvoiceScreen({
    super.key,
    required this.order,
    this.showDeliveryBanner = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Invoice • ${order.orderId}',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: 'Copy Order ID',
            icon: const Icon(Icons.copy_rounded),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: order.orderId));
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Copied ${order.orderId}')),
              );
            },
          ),
        ],
      ),
      body: AquaBackground(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(
            MediaQuery.sizeOf(context).width >= 850 ? 24 : 14,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (showDeliveryBanner) ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFECFDF5),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFA7F3D0)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.verified_rounded,
                        color: Color(0xFF059669),
                        size: 22,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Email + SMS + Push Alert Delivered',
                              style: TextStyle(
                                color: Color(0xFF065F46),
                                fontWeight: FontWeight.w800,
                                fontSize: 13.5,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Email: ${order.customerEmail} (${order.webhookLog['emailStatus'] ?? 'sent'}) • SMS: ${order.customerPhone} (${order.webhookLog['smsStatus'] ?? 'processed'}) • Push: ${order.webhookLog['pushStatus'] ?? 'delivered'}',
                              style: const TextStyle(
                                color: Color(0xFF047857),
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],
              GlassCard(
            padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppTheme.aquaPrimary.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.water_drop_rounded,
                            color: AppTheme.aquaPrimary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${AppConstants.appName} Digital Tax Invoice',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                              Text(
                                AppFormatters.dateTime(order.createdAt),
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF059669)
                                .withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            order.status.toUpperCase(),
                            style: const TextStyle(
                              color: Color(0xFF059669),
                              fontWeight: FontWeight.w800,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 24),
                    _InfoLine('Order Reference', order.orderId),
                    _InfoLine('Payment Ref', order.paymentId),
                    _InfoLine(
                      'Billed To',
                      '${order.customerName} (${order.role.toUpperCase()})',
                    ),
                    _InfoLine(
                      'Email / Phone',
                      '${order.customerEmail} • ${order.customerPhone}',
                    ),
                    _InfoLine('Delivery Address', order.deliveryAddress),
                    _InfoLine(
                      'Map Pin',
                      '${order.latitude.toStringAsFixed(5)}, ${order.longitude.toStringAsFixed(5)}',
                    ),
                    const Divider(height: 24),
                    Text(
                      'Line Items',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 8),
                    ...order.items.map((item) {
                      final qty = (item['quantity'] as num?)?.toInt() ?? 1;
                      final unit =
                          ((item['unitPrice'] as num?) ?? 0).toDouble();
                      final line =
                          ((item['lineTotal'] as num?) ?? 0).toDouble();
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    (item['name'] as String?) ?? 'Item',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    '$qty × ${AppFormatters.inr(unit)} (${item['pricingTier'] ?? 'retail'})',
                                    style:
                                        Theme.of(context).textTheme.labelSmall,
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              AppFormatters.inr(line),
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      );
                    }),
                    const Divider(height: 24),
                    _AmountRow('Subtotal', AppFormatters.inr(order.subtotal)),
                    _AmountRow('GST (18%)', AppFormatters.inr(order.gstAmount)),
                    if (order.bonusDiscount > 0)
                      _AmountRow(
                        'Referral Bonus Applied',
                        '-${AppFormatters.inr(order.bonusDiscount)}',
                        color: const Color(0xFF059669),
                      ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Grand Total (Paid)',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          AppFormatters.inr(order.totalAmount),
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 20,
                            color: isDark
                                ? AppTheme.aquaMint
                                : AppTheme.aquaPrimary,
                          ),
                        ),
                      ],
                    ),
                    if (order.webhookLog.isNotEmpty) ...[
                      const Divider(height: 24),
                      Text(
                        'Notification Hooks: Email (${order.webhookLog['emailStatus'] ?? 'n/a'}) • SMS (${order.webhookLog['smsStatus'] ?? 'n/a'}) • Push (${order.webhookLog['pushStatus'] ?? 'delivered'})',
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ],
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

class _InfoLine extends StatelessWidget {
  final String label;
  final String value;

  const _InfoLine(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}

class _AmountRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? color;

  const _AmountRow(this.label, this.value, {this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          Text(
            value,
            style: TextStyle(fontWeight: FontWeight.w700, color: color),
          ),
        ],
      ),
    );
  }
}
