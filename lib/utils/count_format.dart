/// Shows counts like 999, 1.2K, 25K, 1.5M.
String formatCount(int n) {
  if (n < 1000) return '$n';
  if (n < 1000000) return _compact(n / 1000, 'K');
  return _compact(n / 1000000, 'M');
}

String _compact(double value, String suffix) {
  // One decimal under 10 (1.2K), whole numbers above (25K).
  final text = value < 10 ? value.toStringAsFixed(1) : value.toStringAsFixed(0);
  // Drop a trailing ".0" so 2.0K shows as 2K.
  final clean = text.endsWith('.0') ? text.substring(0, text.length - 2) : text;
  return '$clean$suffix';
}
