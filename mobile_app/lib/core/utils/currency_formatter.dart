import 'package:intl/intl.dart';

/// Currency and date formatting helpers for AquaPure.
class AppFormatters {
  AppFormatters._();

  static final NumberFormat _inrFormat = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  );

  static final NumberFormat _inrDecimalFormat = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );

  static final DateFormat _dateTimeFormat = DateFormat('dd MMM yyyy, hh:mm a');
  static final DateFormat _dateOnlyFormat = DateFormat('dd MMM yyyy');

  static String inr(num amount, {bool withDecimals = false}) {
    return withDecimals
        ? _inrDecimalFormat.format(amount)
        : _inrFormat.format(amount.round());
  }

  static String dateTime(DateTime dt) => _dateTimeFormat.format(dt);

  static String dateOnly(DateTime dt) => _dateOnlyFormat.format(dt);
}
