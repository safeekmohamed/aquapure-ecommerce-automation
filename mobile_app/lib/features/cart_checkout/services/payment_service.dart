import 'package:flutter/foundation.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import '../../../core/constants/app_constants.dart';

/// Wraps `razorpay_flutter` test checkout with clean callbacks and a platform
/// fallback indicator for unsupported Desktop/Web environments.
class PaymentService {
  late final Razorpay _razorpay;

  void Function(String paymentId)? _onSuccess;
  void Function(String error)? _onFailure;

  PaymentService() {
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handleSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handleError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
  }

  bool get isNativeRazorpaySupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  void startCheckout({
    required double amountInr,
    required String orderRef,
    required String customerName,
    required String email,
    required String phone,
    required void Function(String paymentId) onSuccess,
    required void Function(String error) onFailure,
    required VoidCallback onUnsupportedPlatform,
  }) {
    _onSuccess = onSuccess;
    _onFailure = onFailure;

    if (!isNativeRazorpaySupported) {
      onUnsupportedPlatform();
      return;
    }

    final options = <String, dynamic>{
      'key': AppConstants.razorpayKeyId,
      'amount': (amountInr * 100).round(),
      'currency': 'INR',
      'name': AppConstants.appName,
      'description': 'Order $orderRef',
      'prefill': {
        'name': customerName,
        'contact': phone,
        'email': email,
      },
      'theme': {'color': '#0284C7'},
    };

    try {
      _razorpay.open(options);
    } catch (_) {
      onUnsupportedPlatform();
    }
  }

  void _handleSuccess(PaymentSuccessResponse response) {
    final pid = response.paymentId ?? 'pay_test_${DateTime.now().millisecondsSinceEpoch}';
    _onSuccess?.call(pid);
  }

  void _handleError(PaymentFailureResponse response) {
    _onFailure?.call(response.message ?? 'Payment cancelled or failed.');
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    _onFailure?.call(
      'External wallet selected (${response.walletName ?? 'wallet'}). Complete payment in wallet.',
    );
  }

  void dispose() {
    _razorpay.clear();
  }
}
