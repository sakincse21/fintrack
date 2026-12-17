import 'package:intl/intl.dart';

class CurrencyFormatter {
  static final Map<String, NumberFormat> _formatCache = {};

  static NumberFormat _getFormatter(String symbol, bool showDecimals) {
    final key = '$symbol|$showDecimals';
    return _formatCache.putIfAbsent(
      key,
      () => showDecimals
          ? NumberFormat.currency(symbol: symbol, decimalDigits: 2)
          : NumberFormat.currency(symbol: symbol, decimalDigits: 0),
    );
  }

  /// Converts integer cents to formatted currency string
  /// Example: 125000 cents -> "$1,250.00"
  static String formatCents(
    int cents, {
    String symbol = '\$',
    bool showDecimals = true,
    bool showSign = false,
  }) {
    final double amount = cents / 100.0;
    final isNegative = amount < 0;
    final absAmount = amount.abs();

    final formatted = _getFormatter(symbol, showDecimals).format(absAmount);

    if (showSign) {
      if (isNegative) {
        return '-$formatted';
      } else if (cents > 0) {
        return '+$formatted';
      }
    } else if (isNegative) {
      return '-$formatted';
    }

    return formatted;
  }

  /// Compact format for charts and small headers (e.g., $1.2K, $3.5M)
  static String formatCompact(int cents, {String symbol = '\$'}) {
    final double amount = cents / 100.0;
    final isNegative = amount < 0;
    final abs = amount.abs();

    String result;
    if (abs >= 1000000) {
      result = '$symbol${(abs / 1000000).toStringAsFixed(1)}M';
    } else if (abs >= 1000) {
      result = '$symbol${(abs / 1000).toStringAsFixed(1)}K';
    } else {
      result = '$symbol${abs.toStringAsFixed(0)}';
    }

    return isNegative ? '-$result' : result;
  }

  /// Parse user input string (e.g., "12.50", "200", "1,250.00") into integer cents.
  /// When [allowNegative] is true, leading '-' preserves a negative balance.
  static int? parseAmountToCents(String input, {bool allowNegative = false}) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return null;
    final isNegative = allowNegative && trimmed.startsWith('-');
    final sanitized = trimmed
        .replaceAll(RegExp(r'[^0-9.]'), '')
        .trim();
    if (sanitized.isEmpty) return null;

    final doubleVal = double.tryParse(sanitized);
    if (doubleVal == null) return null;

    final cents = (doubleVal * 100).round();
    return isNegative ? -cents : cents;
  }
}

