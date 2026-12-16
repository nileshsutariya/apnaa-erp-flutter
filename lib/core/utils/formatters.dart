import 'package:intl/intl.dart';

class ErpFormat {
  ErpFormat._();

  static final NumberFormat _inrFormat = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );

  static final NumberFormat _inrCompact = NumberFormat.compactCurrency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 1,
  );

  static final NumberFormat _numFormat = NumberFormat('#,##,##0.##', 'en_IN');

  static String currency(num? value, {bool masked = false}) {
    if (masked) return '₹ ••••••';
    return _inrFormat.format(value ?? 0);
  }

  static String compactCurrency(num? value, {bool masked = false}) {
    if (masked) return '₹ •••';
    return _inrCompact.format(value ?? 0);
  }

  static String number(num? value) => _numFormat.format(value ?? 0);

  static String date(String? raw) {
    if (raw == null || raw.isEmpty) return '—';
    final dt = DateTime.tryParse(raw);
    if (dt == null) return raw.length >= 10 ? raw.substring(0, 10) : raw;
    return DateFormat('dd MMM yyyy').format(dt.toLocal());
  }

  static String ymd(DateTime dt) => DateFormat('yyyy-MM-dd').format(dt);

  static String? toLocalYmd(String? isoString) {
    if (isoString == null || isoString.isEmpty) return null;
    if (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(isoString)) return isoString;
    final d = DateTime.tryParse(isoString);
    if (d == null) return null;
    final local = d.toLocal();
    return DateFormat('yyyy-MM-dd').format(local);
  }

  static double toDouble(dynamic v, [double fallback = 0]) {
    if (v == null) return fallback;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString()) ?? fallback;
  }

  static String titleize(String? raw) {
    if (raw == null || raw.isEmpty) return '—';
    return raw
        .replaceAll('_', ' ')
        .split(' ')
        .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }
}
