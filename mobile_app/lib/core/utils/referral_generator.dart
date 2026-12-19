import 'dart:math';

/// Generates readable AquaPure referral and order codes.
class CodeGenerator {
  CodeGenerator._();

  static const String _chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  static final Random _random = Random();

  /// Generates an 11-char referral code such as `AQUA-7K9P2M`.
  static String referralCode({String seedPrefix = 'AQUA'}) {
    final buffer = StringBuffer('$seedPrefix-');
    for (int i = 0; i < 6; i++) {
      buffer.write(_chars[_random.nextInt(_chars.length)]);
    }
    return buffer.toString();
  }

  /// Generates an order ID in the `ORD-XXXX` format.
  static String orderId() {
    final number = 1000 + _random.nextInt(9000);
    return 'ORD-$number';
  }
}
