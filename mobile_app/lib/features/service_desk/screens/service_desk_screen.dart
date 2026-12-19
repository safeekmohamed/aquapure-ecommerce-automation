import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/referral_generator.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/staggered_item.dart';
import '../../auth/models/app_user.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/service_booking.dart';

/// 100% Full-Width Service & AMC Screen:
/// - TOP: Full-width Express Technician & AMC Booking Form
/// - MIDDLE: Redesigned AMC Care Plans Pricing & Feature Comparison Table
///   (Silver / Gold / Platinum side-by-side) with 1-click `Select Plan`
/// - BOTTOM: Full-width 2-column Live Service Tickets Tracker
class ServiceDeskScreen extends StatefulWidget {
  final bool asPage;

  const ServiceDeskScreen({super.key, this.asPage = false});

  @override
  State<ServiceDeskScreen> createState() => _ServiceDeskScreenState();
}

class _ServiceDeskScreenState extends State<ServiceDeskScreen> {
  final _scrollController = ScrollController();
  final _formKey = GlobalKey<FormState>();
  final _productController =
      TextEditingController(text: 'AquaPure Grand+ RO+UV+UF+TDS');
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _notesController = TextEditingController();

  String _issueType = 'RO Filter Replacement';
  String _selectedSlot = '9 AM – 12 PM';
  String? _selectedPlanName;
  DateTime _preferredDate = DateTime.now().add(const Duration(days: 1));
  bool _isSubmitting = false;

  static const List<({String label, IconData icon, Color color})> _serviceOptions = [
    (
      label: 'RO Filter Replacement',
      icon: Icons.filter_alt_rounded,
      color: AppTheme.aquaPrimary,
    ),
    (
      label: 'Annual AMC Plan',
      icon: Icons.verified_user_rounded,
      color: AppTheme.successGreen,
    ),
    (
      label: 'RO Membrane Service',
      icon: Icons.layers_rounded,
      color: Color(0xFF0284C7),
    ),
    (
      label: 'Booster Pump / Leakage Repair',
      icon: Icons.build_rounded,
      color: AppTheme.ctaOrange,
    ),
    (
      label: 'New Purifier Installation',
      icon: Icons.plumbing_rounded,
      color: Color(0xFF0EA5E9),
    ),
    (
      label: 'TDS Calibration',
      icon: Icons.science_rounded,
      color: Color(0xFF0369A1),
    ),
  ];

  static const List<String> _timeSlots = [
    '9 AM – 12 PM',
    '12 PM – 3 PM',
    '3 PM – 6 PM',
    '6 PM – 8 PM',
  ];

  static const List<_AmcTierMeta> _amcTiers = [
    _AmcTierMeta(
      title: 'Silver 1-Yr Care',
      price: '₹1,499',
      tag: 'ESSENTIAL',
      accent: Color(0xFF475569),
    ),
    _AmcTierMeta(
      title: 'Gold RO+UV Shield',
      price: '₹2,499',
      tag: 'MOST POPULAR',
      accent: AppTheme.aquaPrimary,
    ),
    _AmcTierMeta(
      title: 'Platinum Copper Care',
      price: '₹3,499',
      tag: 'ALL-INCLUSIVE',
      accent: Color(0xFF0369A1),
    ),
  ];

  static const List<_ComparisonFeatureRow> _comparisonRows = [
    _ComparisonFeatureRow(
      feature: 'Scheduled Preventive Visits',
      silver: '2 Visits / Yr',
      gold: '3 Visits / Yr',
      platinum: '4 Visits (Quarterly)',
    ),
    _ComparisonFeatureRow(
      feature: 'Sediment & Pre-Carbon Filters',
      silver: 'Included',
      gold: 'Included',
      platinum: 'Included',
      isCheck: true,
    ),
    _ComparisonFeatureRow(
      feature: 'RO Membrane Replacement',
      silver: 'Pay Per Part',
      gold: '1 Membrane / Yr',
      platinum: 'Unlimited (1 Yr)',
    ),
    _ComparisonFeatureRow(
      feature: 'UV Lamp & Booster Pump',
      silver: 'Inspection Only',
      gold: 'UV Lamp Covered',
      platinum: 'Pump + SMPS + UV',
    ),
    _ComparisonFeatureRow(
      feature: 'Copper & Alkaline Cartridge',
      silver: 'Not Included',
      gold: '20% Discount',
      platinum: 'Free Replacement',
    ),
    _ComparisonFeatureRow(
      feature: 'Emergency Breakdown SLA',
      silver: 'Within 24 Hours',
      gold: '4-Hour Express',
      platinum: '90-Min VIP Priority',
    ),
  ];

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().user;
    if (user != null) {
      _phoneController.text = user.phone;
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _productController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _preferredDate,
      firstDate: now,
      lastDate: now.add(const Duration(days: 60)),
    );
    if (picked != null) {
      setState(() => _preferredDate = picked);
    }
  }

  void _selectAmcPlan(_AmcTierMeta plan) {
    setState(() {
      _selectedPlanName = plan.title;
      _issueType = 'Annual AMC Plan';
      _notesController.text =
          'Selected ${plan.title} (${plan.price}) • Slot: $_selectedSlot';
    });
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${plan.title} (${plan.price}) applied to booking form above.'),
        backgroundColor: AppTheme.aquaPrimary,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _submitBooking() async {
    if (!_formKey.currentState!.validate()) return;
    final user = context.read<AuthProvider>().user;
    if (user == null) return;

    setState(() => _isSubmitting = true);
    try {
      final bookingId =
          CodeGenerator.orderId().replaceFirst('ORD-', 'SRV-');
      final combinedNotes = [
        'Slot: $_selectedSlot',
        if (_notesController.text.trim().isNotEmpty)
          _notesController.text.trim(),
      ].join(' • ');

      final booking = ServiceBooking(
        id: bookingId,
        userId: user.uid,
        customerName: user.name,
        phone: _phoneController.text.trim(),
        productName: _productController.text.trim(),
        issueType: _issueType,
        preferredDate: AppFormatters.dateOnly(_preferredDate),
        address: _addressController.text.trim(),
        notes: combinedNotes,
        status: 'Scheduled',
        createdAt: DateTime.now(),
      );

      await FirebaseFirestore.instance
          .collection(AppConstants.serviceBookingsCollection)
          .doc(bookingId)
          .set(booking.toMap());

      if (!mounted) return;
      _notesController.clear();
      setState(() => _selectedPlanName = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Service ticket $bookingId scheduled!'),
          backgroundColor: AppTheme.successGreen,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not schedule service: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Widget _buildTopBookingSection(bool isDark, bool isDesktop) {
    return GlassCard(
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Royal Blue Express Technician Banner
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: isDesktop ? 18 : 14,
                vertical: 12,
              ),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF0F172A), Color(0xFF0284C7)],
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.brandYellow,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.engineering_rounded,
                      color: Colors.white,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Book Technician & AMC Service',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 15.5,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          '90-Min Express Doorstep Technician • Certified Engineers',
                          style: TextStyle(
                            color: Color(0xFFF8FAFC),
                            fontWeight: FontWeight.w500,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isDesktop)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.successGreen,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.flash_on_rounded,
                            color: Colors.white,
                            size: 15,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Engineers Available Today',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.all(isDesktop ? 16 : 12),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 10,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Text(
                          'Select Service Type:',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13.5,
                          ),
                        ),
                        if (_selectedPlanName != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  AppTheme.brandYellow.withValues(alpha: 0.35),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'Plan: $_selectedPlanName',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final showDesktopChips =
                            MediaQuery.sizeOf(context).width >= 700;
                        if (showDesktopChips) {
                          return Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: _serviceOptions.map((opt) {
                              final selected = _issueType == opt.label;
                              return ChoiceChip(
                                avatar: Icon(
                                  opt.icon,
                                  size: 16,
                                  color: selected
                                      ? (isDark
                                          ? AppTheme.aquaMint
                                          : AppTheme.aquaPrimary)
                                      : opt.color,
                                ),
                                label: Text(
                                  opt.label,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: selected
                                        ? FontWeight.w700
                                        : FontWeight.w600,
                                    color: selected
                                        ? (isDark
                                            ? AppTheme.aquaMint
                                            : AppTheme.aquaPrimary)
                                        : null,
                                  ),
                                ),
                                selected: selected,
                                selectedColor: AppTheme.aquaPrimary
                                    .withValues(alpha: isDark ? 0.35 : 0.14),
                                onSelected: (_) =>
                                    setState(() => _issueType = opt.label),
                              );
                            }).toList(),
                          );
                        }

                        return DropdownButtonFormField<String>(
                          key: ValueKey(_issueType),
                          initialValue: _issueType,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Select Service Type',
                            labelStyle: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                            prefixIcon: Icon(Icons.handyman_rounded),
                          ),
                          items: _serviceOptions
                              .map(
                                (opt) => DropdownMenuItem<String>(
                                  value: opt.label,
                                  child: Row(
                                    children: [
                                      Icon(
                                        opt.icon,
                                        size: 19,
                                        color: opt.color,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          opt.label,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                            fontSize: 15.5,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() => _issueType = val);
                            }
                          },
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    if (isDesktop) ...[
                      Row(
                        children: [
                          Expanded(
                            flex: 5,
                            child: TextFormField(
                              controller: _productController,
                              decoration: const InputDecoration(
                                labelText: 'Purifier / System Model',
                                labelStyle: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                                prefixIcon: Icon(Icons.water_drop_outlined),
                              ),
                              validator: (v) => (v == null || v.trim().isEmpty)
                                  ? 'Enter product model'
                                  : null,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            flex: 3,
                            child: InkWell(
                              onTap: _pickDate,
                              borderRadius: BorderRadius.circular(12),
                              child: InputDecorator(
                                decoration: const InputDecoration(
                                  labelText: 'Preferred Visit Date',
                                  labelStyle: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  prefixIcon:
                                      Icon(Icons.calendar_today_outlined),
                                ),
                                child: Text(
                                  AppFormatters.dateOnly(_preferredDate),
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            flex: 4,
                            child: DropdownButtonFormField<String>(
                              initialValue: _selectedSlot,
                              decoration: const InputDecoration(
                                labelText: 'Time Slot',
                                labelStyle: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                                prefixIcon: Icon(Icons.schedule_rounded),
                              ),
                              items: _timeSlots
                                  .map((s) => DropdownMenuItem(
                                        value: s,
                                        child: Text(
                                          s,
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ))
                                  .toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() => _selectedSlot = val);
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            flex: 4,
                            child: TextFormField(
                              controller: _phoneController,
                              keyboardType: TextInputType.phone,
                              decoration: const InputDecoration(
                                labelText: 'Contact Phone',
                                labelStyle: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                                prefixIcon: Icon(Icons.phone_outlined),
                              ),
                              validator: (v) =>
                                  (v == null || v.trim().length < 10)
                                      ? 'Enter valid 10-digit phone'
                                      : null,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            flex: 8,
                            child: TextFormField(
                              controller: _addressController,
                              decoration: const InputDecoration(
                                labelText: 'Full Visit Address',
                                labelStyle: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                                prefixIcon: Icon(Icons.location_on_outlined),
                              ),
                              validator: (v) =>
                                  (v == null || v.trim().length < 5)
                                      ? 'Enter service address'
                                      : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            flex: 8,
                            child: TextFormField(
                              controller: _notesController,
                              decoration: const InputDecoration(
                                labelText: 'Issue Notes / Selected Plan (Optional)',
                                labelStyle: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                                prefixIcon: Icon(Icons.notes_rounded),
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            flex: 4,
                            child: SizedBox(
                              height: 52,
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppTheme.brandYellow,
                                  foregroundColor: const Color(0xFF0F172A),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                onPressed:
                                    _isSubmitting ? null : _submitBooking,
                                icon: _isSubmitting
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Color(0xFF0F172A),
                                        ),
                                      )
                                    : const Icon(Icons.send_rounded),
                                label: Text(
                                  _isSubmitting
                                      ? 'Scheduling...'
                                      : 'Confirm Service Booking',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 14.5,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ] else ...[
                      TextFormField(
                        controller: _productController,
                        decoration: const InputDecoration(
                          labelText: 'Purifier / System Model',
                          labelStyle: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                          prefixIcon: Icon(Icons.water_drop_outlined),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Enter product model'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final dateField = InkWell(
                            onTap: _pickDate,
                            borderRadius: BorderRadius.circular(12),
                            child: InputDecorator(
                              decoration: const InputDecoration(
                                labelText: 'Visit Date',
                                labelStyle: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                                prefixIcon:
                                    Icon(Icons.calendar_today_outlined),
                              ),
                              child: Text(
                                AppFormatters.dateOnly(_preferredDate),
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          );
                          final slotField = DropdownButtonFormField<String>(
                            initialValue: _selectedSlot,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Slot',
                              labelStyle: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                              prefixIcon: Icon(Icons.schedule_rounded),
                            ),
                            items: _timeSlots
                                .map((s) => DropdownMenuItem(
                                      value: s,
                                      child: Text(
                                        s,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ))
                                .toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setState(() => _selectedSlot = val);
                              }
                            },
                          );

                          if (constraints.maxWidth < 460) {
                            return Column(
                              children: [
                                dateField,
                                const SizedBox(height: 12),
                                slotField,
                              ],
                            );
                          }
                          return Row(
                            children: [
                              Expanded(child: dateField),
                              const SizedBox(width: 10),
                              Expanded(child: slotField),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Contact Phone',
                          labelStyle: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                          prefixIcon: Icon(Icons.phone_outlined),
                        ),
                        validator: (v) => (v == null || v.trim().length < 10)
                            ? 'Enter valid 10-digit phone'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _addressController,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Visit Address',
                          labelStyle: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                          prefixIcon: Icon(Icons.location_on_outlined),
                        ),
                        validator: (v) => (v == null || v.trim().length < 5)
                            ? 'Enter service address'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _notesController,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Issue Notes (Optional)',
                          labelStyle: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                          prefixIcon: Icon(Icons.notes_rounded),
                        ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        height: 40,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.ctaOrange,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          onPressed: _isSubmitting ? null : _submitBooking,
                          icon: _isSubmitting
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.send_rounded, size: 16),
                          label: Text(
                            _isSubmitting
                                ? 'Scheduling Technician...'
                                : 'Confirm Service Booking',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAmcComparisonMatrix(bool isDark) {
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.12)
        : const Color(0xFFE2E8F0);
    final headerTint = isDark
        ? Colors.white.withValues(alpha: 0.05)
        : const Color(0xFFF8FAFC);

    Widget buildTierHeader(_AmcTierMeta tier) {
      final isSelected = _selectedPlanName == tier.title;
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.brandYellow.withValues(alpha: isDark ? 0.18 : 0.22)
              : tier.accent.withValues(alpha: isDark ? 0.20 : 0.07),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
              decoration: BoxDecoration(
                color: tier.accent,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                tier.tag,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              tier.title,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '${tier.price} / year',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 15.5,
                color: isDark ? AppTheme.brandYellow : tier.accent,
              ),
            ),
          ],
        ),
      );
    }

    Widget buildTierCell(String value, bool isPositiveHighlight) {
      final isNotCovered =
          value == 'Not Included' || value == 'Pay Per Part';
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Icon(
              isNotCovered
                  ? Icons.remove_circle_outline_rounded
                  : Icons.check_circle_rounded,
              size: 16,
              color: isNotCovered
                  ? (isDark ? Colors.white54 : Colors.grey.shade600)
                  : (isPositiveHighlight
                      ? AppTheme.successGreen
                      : AppTheme.aquaPrimary),
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                value,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: isNotCovered ? FontWeight.w500 : FontWeight.w700,
                  color: isNotCovered
                      ? (isDark
                          ? AppTheme.darkTextSecondary
                          : const Color(0xFF475569))
                      : null,
                ),
              ),
            ),
          ],
        ),
      );
    }

    Widget buildSelectCell(_AmcTierMeta tier) {
      final selected = _selectedPlanName == tier.title;
      return Padding(
        padding: const EdgeInsets.all(12),
        child: SizedBox(
          height: 38,
          width: double.infinity,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: selected ? AppTheme.brandYellow : tier.accent,
              foregroundColor:
                  selected ? const Color(0xFF0F172A) : Colors.white,
              padding: EdgeInsets.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () => _selectAmcPlan(tier),
            child: Text(
              selected ? 'Selected ✓' : 'Select Plan',
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 12.5,
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.verified_user_rounded,
              color: AppTheme.aquaPrimary,
              size: 22,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'AMC Care Plans • Side-by-Side Comparison',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                      fontSize: 17.5,
                    ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Tap "Select Plan" to apply directly to the booking form above',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 12),
        GlassCard(
          padding: EdgeInsets.zero,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final tableWidget = ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Table(
                  border: TableBorder.all(color: borderColor),
                  columnWidths: const {
                    0: FlexColumnWidth(2.6),
                    1: FlexColumnWidth(2.2),
                    2: FlexColumnWidth(2.4),
                    3: FlexColumnWidth(2.4),
                  },
                  defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                  children: [
                    // Header row
                    TableRow(
                      children: [
                        Container(
                          color: headerTint,
                          padding: const EdgeInsets.all(16),
                          child: const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                               Text(
                                'Coverage & Benefits',
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 16,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Genuine AquaPure parts with warranty',
                                style: TextStyle(fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                        buildTierHeader(_amcTiers[0]),
                        buildTierHeader(_amcTiers[1]),
                        buildTierHeader(_amcTiers[2]),
                      ],
                    ),
                    // Feature comparison rows
                    ...List.generate(_comparisonRows.length, (i) {
                      final row = _comparisonRows[i];
                      final zebraBg = i.isEven
                          ? (isDark
                              ? Colors.white.withValues(alpha: 0.03)
                              : const Color(0xFFF8FAFC))
                          : Colors.transparent;
                      return TableRow(
                        decoration: BoxDecoration(color: zebraBg),
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            child: Text(
                              row.feature,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14.5,
                              ),
                            ),
                          ),
                          buildTierCell(row.silver, row.isCheck),
                          buildTierCell(row.gold, true),
                          buildTierCell(row.platinum, true),
                        ],
                      );
                    }),
                    // Action row
                    TableRow(
                      decoration: BoxDecoration(color: headerTint),
                      children: [
                        const Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          child: Text(
                            'Choose Annual Plan',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14.5,
                            ),
                          ),
                        ),
                        buildSelectCell(_amcTiers[0]),
                        buildSelectCell(_amcTiers[1]),
                        buildSelectCell(_amcTiers[2]),
                      ],
                    ),
                  ],
                ),
              );

              if (constraints.maxWidth >= 720) {
                return tableWidget;
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.aquaPrimary.withValues(alpha: 0.08),
                      border: Border(bottom: BorderSide(color: borderColor)),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Icon(
                          Icons.swipe_left_rounded,
                          size: 14,
                          color: AppTheme.aquaPrimary,
                        ),
                        SizedBox(width: 5),
                        Text(
                          'Swipe horizontally to compare Silver / Gold / Platinum →',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.aquaPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Scrollbar(
                    thumbVisibility: true,
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      child: SizedBox(width: 720, child: tableWidget),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildTicketsList(AppUser? user, bool isDark, bool isDesktop) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.support_agent_rounded,
              color: AppTheme.aquaPrimary,
              size: 22,
            ),
            const SizedBox(width: 8),
            Text(
              'Live Service Tickets Tracker',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (user == null)
          const GlassCard(
            child: Text(
              'Sign in to view tickets.',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
          )
        else
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection(AppConstants.serviceBookingsCollection)
                .where('userId', isEqualTo: user.uid)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: CircularProgressIndicator(),
                  ),
                );
              }
              final bookings = (snapshot.data?.docs ?? const [])
                  .map((d) => ServiceBooking.fromMap(d.data(), docId: d.id))
                  .toList()
                ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

              if (bookings.isEmpty) {
                return const GlassCard(
                  child: Text(
                    'No service bookings submitted yet. Select an AMC plan or submit the booking form above to dispatch an engineer.',
                    style: TextStyle(fontSize: 15, height: 1.4),
                  ),
                );
              }

              Widget buildTicketCard(int index) {
                final b = bookings[index];
                final isCompleted =
                    b.status.toLowerCase().contains('completed');
                return StaggeredItem(
                  index: index,
                  child: GlassCard(
                    margin: isDesktop
                        ? EdgeInsets.zero
                        : const EdgeInsets.only(bottom: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          alignment: WrapAlignment.spaceBetween,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  b.id,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 16,
                                    color: isDark
                                        ? AppTheme.aquaMint
                                        : AppTheme.aquaPrimary,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppTheme.brandYellow
                                        .withValues(alpha: 0.25),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    isCompleted
                                        ? 'Service Closed'
                                        : 'Technician ETA: 90 mins',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                      color: isDark
                                          ? AppTheme.brandYellow
                                          : const Color(0xFF0C4A6E),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: (isCompleted
                                        ? AppTheme.successGreen
                                        : AppTheme.aquaPrimary)
                                    .withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                b.status,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                  color: isCompleted
                                      ? AppTheme.successGreen
                                      : AppTheme.aquaPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          '${b.issueType} • ${b.productName}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15.5,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Visit Date: ${b.preferredDate} • ${b.address}',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: isDark
                                ? AppTheme.darkTextSecondary
                                : const Color(0xFF475569),
                          ),
                        ),
                        if (b.notes.isNotEmpty) ...[
                          const SizedBox(height: 5),
                          Text(
                            b.notes,
                            style: TextStyle(
                              fontSize: 14.5,
                              color: isDark
                                  ? AppTheme.darkTextSecondary
                                  : const Color(0xFF475569),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              }

              if (isDesktop) {
                return LayoutBuilder(
                  builder: (context, constraints) {
                    final colWidth = (constraints.maxWidth - 18) / 2;
                    return Wrap(
                      spacing: 18,
                      runSpacing: 18,
                      children: List.generate(bookings.length, (idx) {
                        return SizedBox(
                          width: colWidth,
                          child: buildTicketCard(idx),
                        );
                      }),
                    );
                  },
                );
              }

              return Column(
                children: List.generate(bookings.length, buildTicketCard),
              );
            },
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isDesktop = MediaQuery.sizeOf(context).width >= 850;
    final pad = EdgeInsets.all(isDesktop ? 24 : 14);

    final content = SingleChildScrollView(
      controller: _scrollController,
      padding: pad,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildTopBookingSection(isDark, isDesktop),
          const SizedBox(height: 24),
          _buildAmcComparisonMatrix(isDark),
          const SizedBox(height: 24),
          _buildTicketsList(user, isDark, isDesktop),
        ],
      ),
    );

    if (widget.asPage) {
      return Scaffold(
        appBar: AppBar(title: const Text('Service Desk & AMC')),
        body: content,
      );
    }

    return content;
  }
}

class _AmcTierMeta {
  final String title;
  final String price;
  final String tag;
  final Color accent;

  const _AmcTierMeta({
    required this.title,
    required this.price,
    required this.tag,
    required this.accent,
  });
}

class _ComparisonFeatureRow {
  final String feature;
  final String silver;
  final String gold;
  final String platinum;
  final bool isCheck;

  const _ComparisonFeatureRow({
    required this.feature,
    required this.silver,
    required this.gold,
    required this.platinum,
    this.isCheck = false,
  });
}
