import 'package:intl/intl.dart';

class Formatters {
  const Formatters._();

  static final NumberFormat _inr = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  );

  static final NumberFormat _decimal = NumberFormat.decimalPattern('en_IN');

  static final DateFormat _shortDate = DateFormat('dd MMM yyyy');
  static final DateFormat _longDate = DateFormat('dd MMM yyyy, h:mm a');
  static final DateFormat _time = DateFormat('h:mm a');

  /// ₹1,24,500
  static String inr(num value) => _inr.format(value);

  /// ₹1.24 L / ₹2.40 Cr / ₹18.5 K
  static String compactInr(num value) {
    final amount = value.abs();
    final sign = value < 0 ? '-' : '';
    if (amount >= 10000000) {
      return '$sign₹${(amount / 10000000).toStringAsFixed(2)} Cr';
    }
    if (amount >= 100000) {
      return '$sign₹${(amount / 100000).toStringAsFixed(2)} L';
    }
    if (amount >= 1000) {
      return '$sign₹${(amount / 1000).toStringAsFixed(1)} K';
    }
    return '$sign₹${amount.toStringAsFixed(0)}';
  }

  static String number(num value) => _decimal.format(value);

  static String compactNumber(num value) {
    if (value >= 10000000) return '${(value / 10000000).toStringAsFixed(1)} Cr';
    if (value >= 100000) return '${(value / 100000).toStringAsFixed(1)} L';
    if (value >= 1000) return '${(value / 1000).toStringAsFixed(1)} K';
    return value.toStringAsFixed(0);
  }

  static String date(DateTime value) => _shortDate.format(value.toLocal());

  static String dateTime(DateTime value) => _longDate.format(value.toLocal());

  static String time(DateTime value) => _time.format(value.toLocal());

  static String relative(DateTime value) {
    final diff = DateTime.now().difference(value);
    if (diff.inMinutes < 1) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    if (diff.inDays < 30) return '${(diff.inDays / 7).floor()}w ago';
    return date(value);
  }

  static String initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((part) => part.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first.substring(0, 1)}${parts.last.substring(0, 1)}'.toUpperCase();
  }

  static String distance(double meters) {
    if (meters >= 1000) return '${(meters / 1000).toStringAsFixed(2)} km';
    return '${meters.toStringAsFixed(0)} m';
  }

  static String percent(num value, {int decimals = 0}) =>
      '${value.toStringAsFixed(decimals)}%';

  static String coordinates(double lat, double lng) =>
      '${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}';
}
