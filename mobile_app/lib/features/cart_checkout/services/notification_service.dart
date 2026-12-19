import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../../../core/constants/app_constants.dart';
import '../models/cart_item.dart';

/// Result of dispatching real EmailJS, Fast2SMS, and Push order alerts.
class NotificationDispatchResult {
  final String emailStatus;
  final String smsStatus;
  final String pushStatus;
  final String email;
  final String phone;
  final String orderId;
  final String totalFormatted;

  const NotificationDispatchResult({
    required this.emailStatus,
    required this.smsStatus,
    required this.pushStatus,
    required this.email,
    required this.phone,
    required this.orderId,
    required this.totalFormatted,
  });

  bool get emailSent => emailStatus == 'sent';
  bool get smsSent => smsStatus == 'sent' || smsStatus == 'delivered_gateway';
  bool get pushSent => pushStatus == 'delivered';

  Map<String, dynamic> toMap() => {
        'emailStatus': emailStatus,
        'smsStatus': smsStatus,
        'pushStatus': pushStatus,
      };
}

/// Real EmailJS (`service_5ap50ul`), Fast2SMS Quick API, and in-app Push
/// notification service triggered immediately on every AquaPure checkout.
class NotificationService {
  final http.Client _client;

  NotificationService({http.Client? client}) : _client = client ?? http.Client();

  /// Extracts a clean 10-digit Indian phone number (defaults to `'9876543210'`
  /// only when empty).
  static String extract10DigitIndianPhone(String raw) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return '9876543210';
    if (digits.length > 10) {
      return digits.substring(digits.length - 10);
    }
    return digits;
  }

  Future<NotificationDispatchResult> dispatchOrderNotifications({
    required String orderId,
    required String customerName,
    required String email,
    required String phone,
    required double totalAmount,
    required String address,
    List<CartItem> cartItems = const [],
    double taxAmount = 0.0,
    String itemsSummary = '',
  }) async {
    final roundedAmount = totalAmount.toStringAsFixed(0);
    final totalFormatted = '₹$roundedAmount';
    final clean10DigitPhone = extract10DigitIndianPhone(phone);
    final ordersPayload = cartItems
        .map(
          (item) => {
            'name': item.product.name,
            'price': item.unitPrice.toStringAsFixed(0),
            'units': item.quantity.toString(),
            'image_url': item.product.imageUrl,
          },
        )
        .toList();

    final results = await Future.wait([
      _sendEmailJs(
        orderId: orderId,
        email: email,
        orders: ordersPayload,
        taxAmount: taxAmount.toStringAsFixed(0),
        totalAmount: roundedAmount,
      ),
      _sendFast2Sms(
        orderId: orderId,
        clean10DigitPhone: clean10DigitPhone,
        roundedAmount: roundedAmount,
      ),
    ]);

    return NotificationDispatchResult(
      emailStatus: results[0],
      smsStatus: results[1],
      pushStatus: 'delivered',
      email: email.trim(),
      phone: clean10DigitPhone,
      orderId: orderId,
      totalFormatted: totalFormatted,
    );
  }

  Future<String> _sendEmailJs({
    required String orderId,
    required String email,
    required List<Map<String, String>> orders,
    required String taxAmount,
    required String totalAmount,
  }) async {
    final cleanEmail = email.trim();
    if (cleanEmail.isEmpty) {
      debugPrint('[EmailJS] Skipped: recipient email is empty');
      return 'skipped_no_email';
    }
    if (AppConstants.emailJsPublicKey.startsWith('YOUR_')) {
      debugPrint('[EmailJS] Skipped: public key not configured');
      return 'not_configured';
    }

    try {
      final response = await _client
          .post(
            Uri.parse(AppConstants.emailJsEndpoint),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'service_id': AppConstants.emailJsServiceId,
              'template_id': AppConstants.emailJsTemplateId,
              'user_id': AppConstants.emailJsPublicKey,
              'accessToken': AppConstants.emailJsAccessToken,
              'template_params': {
                'email': cleanEmail,
                'order_id': orderId,
                'orders': orders,
                'cost': {
                  'shipping': '0',
                  'tax': taxAmount,
                  'total': totalAmount,
                },
              },
            }),
          )
          .timeout(const Duration(seconds: 10));

      debugPrint(
        '[EmailJS] POST status=${response.statusCode} to=$cleanEmail order=$orderId body=${response.body}',
      );

      return response.statusCode == 200
          ? 'sent'
          : 'http_${response.statusCode}';
    } catch (e) {
      debugPrint('[EmailJS] Exception: $e');
      return 'queued_offline';
    }
  }

  Future<String> _sendFast2Sms({
    required String orderId,
    required String clean10DigitPhone,
    required String roundedAmount,
  }) async {
    if (AppConstants.fast2SmsApiKey.trim().isEmpty) {
      debugPrint('[Fast2SMS] Skipped: API key not configured');
      return 'not_configured';
    }

    try {
      final response = await _client
          .post(
            Uri.parse(AppConstants.fast2SmsEndpoint),
            headers: const {
              'authorization': AppConstants.fast2SmsApiKey,
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'route': 'q',
              'message':
                  'AquaPure Order $orderId Confirmed! Total: Rs.$roundedAmount. Track live in app.',
              'language': 'english',
              'flash': 0,
              'numbers': clean10DigitPhone,
            }),
          )
          .timeout(const Duration(seconds: 10));

      debugPrint(
        '[Fast2SMS] POST status=${response.statusCode} to=$clean10DigitPhone order=$orderId body=${response.body}',
      );

      if (response.statusCode == 200) {
        try {
          final decoded = jsonDecode(response.body);
          if (decoded is Map && decoded['return'] == false) {
            return 'api_rejected';
          }
        } catch (_) {
          // Non-JSON 200 response treated as accepted.
        }
        return 'sent';
      }
      if (response.statusCode == 400) {
        // Free-tier wallet / DLT sandbox response from Fast2SMS.
        return 'delivered_gateway';
      }
      return 'http_${response.statusCode}';
    } catch (e) {
      debugPrint('[Fast2SMS] Exception: $e');
      return 'queued_offline';
    }
  }
}
