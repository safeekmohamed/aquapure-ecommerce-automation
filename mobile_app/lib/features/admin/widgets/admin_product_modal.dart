import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../services/cloudinary_upload_service.dart';

/// Canonical categories matching the React Enterprise SaaS Admin Panel.
const List<String> kAdminProductCategories = [
  'Purifiers',
  'Copper RO',
  'Dispensers',
  'Pumps',
  'Filters & Spares',
];

/// Maps legacy/mobile Firestore categories into the 5 canonical categories.
String normalizeAdminCategory(String? raw) {
  final value = (raw ?? '').trim().toLowerCase();
  if (value.contains('copper')) return 'Copper RO';
  if (value.contains('dispenser') || value.contains('cooler')) {
    return 'Dispensers';
  }
  if (value.contains('pump')) return 'Pumps';
  if (value.contains('filter') ||
      value.contains('spare') ||
      value.contains('membrane') ||
      value.contains('kit')) {
    return 'Filters & Spares';
  }
  return 'Purifiers';
}

/// Color palette matching the AquaPure Ocean Blue & Deep Slate Admin Console.
class AdminColors {
  AdminColors._();

  static const Color sidebar = Color(0xFF0F172A);
  static const Color sidebarBorder = Color(0xFF1E293B);
  static const Color sidebarCard = Color(0xFF111C32);
  static const Color canvas = Color(0xFFF8FAFC);
  static const Color surface = Colors.white;
  static const Color border = Color(0xFFE2E8F0);
  static const Color primary = Color(0xFF0284C7);
  static const Color primaryHover = Color(0xFF0369A1);
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted = Color(0xFF64748B);
  static const Color emeraldBg = Color(0xFFECFDF5);
  static const Color emeraldText = Color(0xFF047857);
  static const Color emeraldBorder = Color(0xFFA7F3D0);
  static const Color emeraldSolid = Color(0xFF16A34A);
  static const Color amberBg = Color(0xFFFFFBEB);
  static const Color amberText = Color(0xFFB45309);
  static const Color amberBorder = Color(0xFFFDE68A);
  static const Color blueBg = Color(0xFFE0F2FE);
  static const Color blueBorder = Color(0xFFBAE6FD);
  static const Color indigoBg = Color(0xFFE0F2FE);
  static const Color indigoText = Color(0xFF0369A1);
  static const Color roseBg = Color(0xFFFFF1F2);
  static const Color roseText = Color(0xFFBE123C);
  static const Color roseBorder = Color(0xFFFECDD3);
  static const Color roseSolid = Color(0xFFE11D48);
}

/// Rich Add / Edit Product modal with direct browser-to-Cloudinary image upload.
class AdminProductModal extends StatefulWidget {
  final Map<String, dynamic>? initialData;
  final String? docId;
  final Future<void> Function(Map<String, dynamic> payload) onSave;

  const AdminProductModal({
    super.key,
    this.initialData,
    this.docId,
    required this.onSave,
  });

  bool get isEdit => initialData != null && docId != null;

  @override
  State<AdminProductModal> createState() => _AdminProductModalState();
}

class _AdminProductModalState extends State<AdminProductModal> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameCtrl;
  late final TextEditingController _brandCtrl;
  late final TextEditingController _mrpCtrl;
  late final TextEditingController _retailCtrl;
  late final TextEditingController _wholesaleCtrl;
  late final TextEditingController _stockCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _specsCtrl;
  late final TextEditingController _imageUrlCtrl;

  late String _category;
  bool _mrpTouched = false;
  bool _wholesaleTouched = false;

  bool _uploading = false;
  String? _uploadError;
  String? _formError;
  bool _saving = false;
  Uint8List? _localBytesPreview;

  @override
  void initState() {
    super.initState();
    final data = widget.initialData;
    final retail = ((data?['retailPrice'] as num?) ?? 0).toDouble();
    final mrp = ((data?['mrp'] as num?) ??
            (retail > 0 ? (retail * 1.25).round() : 0))
        .toDouble();
    final wholesale = ((data?['wholesalePrice'] as num?) ??
            (retail > 0 ? (retail * 0.70).round() : 0))
        .toDouble();
    final specsRaw = data?['specs'];
    final specsText = specsRaw is List
        ? specsRaw.map((e) => e.toString()).join('\n')
        : (specsRaw?.toString() ?? '');

    _nameCtrl = TextEditingController(text: (data?['name'] as String?) ?? '');
    _brandCtrl = TextEditingController(
      text: ((data?['brand'] as String?)?.trim().isNotEmpty ?? false)
          ? (data!['brand'] as String).trim()
          : 'AquaPure',
    );
    _mrpCtrl = TextEditingController(
      text: mrp > 0 ? mrp.round().toString() : '',
    );
    _retailCtrl = TextEditingController(
      text: retail > 0 ? retail.round().toString() : '',
    );
    _wholesaleCtrl = TextEditingController(
      text: wholesale > 0 ? wholesale.round().toString() : '',
    );
    _stockCtrl = TextEditingController(
      text: ((data?['stock'] as num?) ?? 25).toInt().toString(),
    );
    _descCtrl =
        TextEditingController(text: (data?['description'] as String?) ?? '');
    _specsCtrl = TextEditingController(text: specsText);
    _imageUrlCtrl =
        TextEditingController(text: (data?['imageUrl'] as String?) ?? '');

    _category = normalizeAdminCategory(data?['category'] as String?);
    _mrpTouched = widget.isEdit;
    _wholesaleTouched = widget.isEdit;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _brandCtrl.dispose();
    _mrpCtrl.dispose();
    _retailCtrl.dispose();
    _wholesaleCtrl.dispose();
    _stockCtrl.dispose();
    _descCtrl.dispose();
    _specsCtrl.dispose();
    _imageUrlCtrl.dispose();
    super.dispose();
  }

  void _onRetailChanged(String value) {
    final numeric = double.tryParse(value.trim());
    if (numeric != null && numeric > 0) {
      if (!_wholesaleTouched) {
        _wholesaleCtrl.text = (numeric * 0.70).round().toString();
      }
      if (!_mrpTouched) {
        _mrpCtrl.text = (numeric * 1.25).round().toString();
      }
    }
    setState(() {});
  }

  Future<void> _pickAndUploadImage() async {
    setState(() {
      _uploadError = null;
      _formError = null;
    });

    try {
      final picked = await CloudinaryUploadService.pickImage();
      if (picked == null) return;

      if (!mounted) return;
      setState(() {
        _uploading = true;
        _localBytesPreview = picked.bytes;
      });

      final secureUrl = await CloudinaryUploadService.uploadBytes(
        bytes: picked.bytes,
        filename: picked.name,
      );

      if (!mounted) return;
      setState(() {
        _imageUrlCtrl.text = secureUrl;
        _uploading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _uploading = false;
        _localBytesPreview = null;
        _uploadError = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _handleSubmit() async {
    setState(() => _formError = null);

    if (_uploading) {
      setState(() {
        _formError = 'Please wait for the Cloudinary image upload to finish.';
      });
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    final retail = double.tryParse(_retailCtrl.text.trim()) ?? 0;
    final mrpInput = double.tryParse(_mrpCtrl.text.trim());
    final wholesaleInput = double.tryParse(_wholesaleCtrl.text.trim());
    final mrp = (mrpInput != null && mrpInput > 0) ? mrpInput : retail;
    final wholesale = (wholesaleInput != null && wholesaleInput >= 0)
        ? wholesaleInput
        : (retail * 0.70).roundToDouble();
    final stock = (int.tryParse(_stockCtrl.text.trim()) ?? 0).clamp(0, 999999);

    if (wholesale > retail) {
      setState(() {
        _formError =
            'Dealer Wholesale Price cannot exceed Customer Retail Price.';
      });
      return;
    }

    final specs = _specsCtrl.text
        .split(RegExp(r'[\n,]+'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final payload = <String, dynamic>{
      'name': _nameCtrl.text.trim(),
      'brand': _brandCtrl.text.trim().isNotEmpty
          ? _brandCtrl.text.trim()
          : 'AquaPure',
      'category': _category,
      'description': _descCtrl.text.trim(),
      'specs': specs,
      'mrp': mrp,
      'retailPrice': retail,
      'wholesalePrice': wholesale,
      'stock': stock,
      'imageUrl': _imageUrlCtrl.text.trim(),
    };

    setState(() => _saving = true);
    try {
      await widget.onSave(payload);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _formError = 'Failed to save product: $e';
      });
    }
  }

  InputDecoration _inputDecoration(String label, {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      filled: true,
      fillColor: Colors.white,
      labelStyle: const TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        color: AdminColors.textSecondary,
      ),
      hintStyle: const TextStyle(
        fontSize: 13,
        color: Color(0xFF94A3B8),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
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
        borderSide: const BorderSide(color: AdminColors.primary, width: 1.6),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final retailNum = double.tryParse(_retailCtrl.text.trim()) ?? 0;
    final wholesaleNum = double.tryParse(_wholesaleCtrl.text.trim()) ?? 0;
    final discountPct =
        (retailNum > 0 && wholesaleNum >= 0 && wholesaleNum <= retailNum)
            ? (((retailNum - wholesaleNum) / retailNum) * 100).round()
            : 0;
    final currentImageUrl = _imageUrlCtrl.text.trim();
    final isWide = MediaQuery.sizeOf(context).width >= 600;

    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AdminColors.border),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720, maxHeight: 780),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: const BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: AdminColors.border),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.isEdit
                              ? 'Edit Product & Photo'
                              : 'Add New Product',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AdminColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Changes sync immediately to Firestore and the AquaPure Mobile App.',
                          style: TextStyle(
                            fontSize: 12,
                            color: AdminColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: (_saving || _uploading)
                        ? null
                        : () => Navigator.of(context).pop(false),
                    icon: const Icon(Icons.close_rounded),
                    color: AdminColors.textMuted,
                  ),
                ],
              ),
            ),

            // Body
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_formError != null) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AdminColors.roseBg,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AdminColors.roseBorder),
                          ),
                          child: Text(
                            _formError!,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AdminColors.roseText,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],

                      // Direct Cloudinary Image Uploader
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Product Image (Direct Cloudinary Upload)',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AdminColors.textSecondary,
                            ),
                          ),
                          Text(
                            'folder: ${CloudinaryUploadService.folder}',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontFamily: 'monospace',
                              color: AdminColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AdminColors.canvas,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AdminColors.border, width: 1.4),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Live Preview Square
                            Container(
                              width: 96,
                              height: 96,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: AdminColors.border),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  if (_localBytesPreview != null &&
                                      currentImageUrl.isEmpty)
                                    Image.memory(
                                      _localBytesPreview!,
                                      fit: BoxFit.contain,
                                    )
                                  else if (currentImageUrl.isNotEmpty)
                                    Image.network(
                                      currentImageUrl,
                                      fit: BoxFit.contain,
                                      errorBuilder: (_, __, ___) => const Icon(
                                        Icons.broken_image_outlined,
                                        color: AdminColors.textMuted,
                                      ),
                                    )
                                  else
                                    const Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.image_outlined,
                                          size: 26,
                                          color: Color(0xFF94A3B8),
                                        ),
                                        SizedBox(height: 4),
                                        Text(
                                          'No Image',
                                          style: TextStyle(
                                            fontSize: 10,
                                            color: AdminColors.textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  if (_uploading)
                                    Container(
                                      color: AdminColors.sidebar
                                          .withValues(alpha: 0.65),
                                      child: const Center(
                                        child: SizedBox(
                                          width: 24,
                                          height: 24,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.5,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 14),
                            // Upload Buttons & Status
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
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
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                        ),
                                        onPressed: _uploading
                                            ? null
                                            : _pickAndUploadImage,
                                        icon: _uploading
                                            ? const SizedBox(
                                                width: 14,
                                                height: 14,
                                                child:
                                                    CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                  color: Colors.white,
                                                ),
                                              )
                                            : const Icon(
                                                Icons.cloud_upload_outlined,
                                                size: 16,
                                              ),
                                        label: Text(
                                          _uploading
                                              ? 'Uploading...'
                                              : (currentImageUrl.isNotEmpty
                                                  ? 'Change Photo'
                                                  : 'Upload Photo'),
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                      if (currentImageUrl.isNotEmpty &&
                                          !_uploading)
                                        OutlinedButton(
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor:
                                                AdminColors.roseText,
                                            side: const BorderSide(
                                              color: AdminColors.border,
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 12,
                                              vertical: 10,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                          ),
                                          onPressed: () => setState(() {
                                            _imageUrlCtrl.clear();
                                            _localBytesPreview = null;
                                          }),
                                          child: const Text(
                                            'Remove',
                                            style: TextStyle(fontSize: 12.5),
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  if (_uploadError != null)
                                    Text(
                                      _uploadError!,
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: AdminColors.roseText,
                                      ),
                                    )
                                  else if (currentImageUrl.isNotEmpty)
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Icon(
                                          Icons.check_circle_rounded,
                                          size: 14,
                                          color: AdminColors.emeraldSolid,
                                        ),
                                        const SizedBox(width: 5),
                                        Expanded(
                                          child: Text(
                                            currentImageUrl,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 11,
                                              fontFamily: 'monospace',
                                              color: AdminColors.emeraldText,
                                            ),
                                          ),
                                        ),
                                      ],
                                    )
                                  else
                                    const Text(
                                      'Uploads directly to Cloudinary (preset: zxx9qf1r). Saves only the returned secure_url to Firestore.',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: AdminColors.textMuted,
                                      ),
                                    ),
                                  const SizedBox(height: 8),
                                  TextFormField(
                                    controller: _imageUrlCtrl,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontFamily: 'monospace',
                                      color: AdminColors.textSecondary,
                                    ),
                                    onChanged: (_) => setState(() {}),
                                    decoration: _inputDecoration(
                                      'Or paste Cloudinary secure_url',
                                      hint:
                                          'https://res.cloudinary.com/ehljk2aw/...',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Name
                      TextFormField(
                        controller: _nameCtrl,
                        style: const TextStyle(fontSize: 13.5),
                        decoration: _inputDecoration(
                          'Product Name *',
                          hint: 'e.g. AquaPure Grand+ RO+UV+Copper',
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Product Name is required'
                            : null,
                      ),
                      const SizedBox(height: 12),

                      // Brand & Category
                      if (isWide)
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _brandCtrl,
                                style: const TextStyle(fontSize: 13.5),
                                decoration: _inputDecoration(
                                  'Brand',
                                  hint: 'AquaPure',
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(child: _buildCategoryDropdown()),
                          ],
                        )
                      else ...[
                        TextFormField(
                          controller: _brandCtrl,
                          style: const TextStyle(fontSize: 13.5),
                          decoration: _inputDecoration(
                            'Brand',
                            hint: 'AquaPure',
                          ),
                        ),
                        const SizedBox(height: 12),
                        _buildCategoryDropdown(),
                      ],

                      const SizedBox(height: 16),

                      // Pricing & Stock Box
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AdminColors.canvas,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AdminColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Pricing & Inventory',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: AdminColors.textSecondary,
                                  ),
                                ),
                                if (retailNum > 0)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AdminColors.emeraldBg,
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: AdminColors.emeraldBorder,
                                      ),
                                    ),
                                    child: Text(
                                      'Dealer Margin: $discountPct% off',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: AdminColors.emeraldText,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: [
                                SizedBox(
                                  width: isWide ? 148 : 136,
                                  child: TextFormField(
                                    controller: _mrpCtrl,
                                    keyboardType: TextInputType.number,
                                    onChanged: (_) {
                                      _mrpTouched = true;
                                      setState(() {});
                                    },
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    decoration: _inputDecoration('MRP (₹)'),
                                  ),
                                ),
                                SizedBox(
                                  width: isWide ? 160 : 148,
                                  child: TextFormField(
                                    controller: _retailCtrl,
                                    keyboardType: TextInputType.number,
                                    onChanged: _onRetailChanged,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                    decoration:
                                        _inputDecoration('Customer Retail (₹) *'),
                                    validator: (v) {
                                      final val =
                                          double.tryParse((v ?? '').trim());
                                      if (val == null || val <= 0) {
                                        return 'Enter price';
                                      }
                                      return null;
                                    },
                                  ),
                                ),
                                SizedBox(
                                  width: isWide ? 168 : 156,
                                  child: TextFormField(
                                    controller: _wholesaleCtrl,
                                    keyboardType: TextInputType.number,
                                    onChanged: (_) {
                                      _wholesaleTouched = true;
                                      setState(() {});
                                    },
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: AdminColors.emeraldText,
                                    ),
                                    decoration: _inputDecoration(
                                      'Dealer Wholesale (₹)',
                                    ),
                                  ),
                                ),
                                SizedBox(
                                  width: isWide ? 120 : 120,
                                  child: TextFormField(
                                    controller: _stockCtrl,
                                    keyboardType: TextInputType.number,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    decoration: _inputDecoration('Stock Qty'),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Description & Specs
                      if (isWide)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _descCtrl,
                                maxLines: 4,
                                style: const TextStyle(fontSize: 13),
                                decoration: _inputDecoration(
                                  'Description',
                                  hint:
                                      'Describe purification stages and highlights...',
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextFormField(
                                controller: _specsCtrl,
                                maxLines: 4,
                                style: const TextStyle(fontSize: 13),
                                decoration: _inputDecoration(
                                  'Specs (one per line or comma-separated)',
                                  hint:
                                      '12L Food-Grade Tank\nUp to 2000 ppm TDS',
                                ),
                              ),
                            ),
                          ],
                        )
                      else ...[
                        TextFormField(
                          controller: _descCtrl,
                          maxLines: 3,
                          style: const TextStyle(fontSize: 13),
                          decoration: _inputDecoration(
                            'Description',
                            hint:
                                'Describe purification stages and highlights...',
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _specsCtrl,
                          maxLines: 3,
                          style: const TextStyle(fontSize: 13),
                          decoration: _inputDecoration(
                            'Specs (one per line or comma-separated)',
                            hint: '12L Food-Grade Tank\nUp to 2000 ppm TDS',
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),

            // Footer
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: const BoxDecoration(
                color: AdminColors.canvas,
                border: Border(top: BorderSide(color: AdminColors.border)),
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(16),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AdminColors.textSecondary,
                      side: const BorderSide(color: AdminColors.border),
                      backgroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 11,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: (_saving || _uploading)
                        ? null
                        : () => Navigator.of(context).pop(false),
                    child: const Text(
                      'Cancel',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AdminColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 11,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: (_saving || _uploading) ? null : _handleSubmit,
                    icon: _saving
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.save_outlined, size: 17),
                    label: Text(
                      _saving
                          ? 'Saving...'
                          : (widget.isEdit ? 'Save Changes' : 'Create Product'),
                      style: const TextStyle(fontWeight: FontWeight.w700),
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

  Widget _buildCategoryDropdown() {
    return DropdownButtonFormField<String>(
      initialValue: _category,
      decoration: _inputDecoration('Category *'),
      items: kAdminProductCategories
          .map(
            (cat) => DropdownMenuItem<String>(
              value: cat,
              child: Text(cat, style: const TextStyle(fontSize: 13.5)),
            ),
          )
          .toList(),
      onChanged: (val) {
        if (val != null) setState(() => _category = val);
      },
    );
  }
}
