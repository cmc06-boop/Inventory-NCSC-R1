import 'package:intl/intl.dart';

String todayIso() {
  final now = DateTime.now();
  return isoDate(DateTime(now.year, now.month, now.day));
}

String isoDate(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

DateTime? parseIsoDate(String value) {
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(value);
  if (match == null) return null;
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  final date = DateTime(year, month, day);
  if (date.year != year || date.month != month || date.day != day) return null;
  return date;
}

String formatDate(String iso) {
  final date = parseIsoDate(iso);
  if (date == null) return iso;
  return DateFormat('MMM dd, yyyy').format(date);
}

String formatTimestamp(String iso) {
  final date = DateTime.tryParse(iso);
  if (date == null) return iso;
  return DateFormat('MMM dd, yyyy h:mm a').format(date.toLocal());
}

final NumberFormat pesoFormat = NumberFormat.currency(locale: 'en_PH', symbol: '₱');

String money(num value) => pesoFormat.format(value);

String qtyLabel(num value) {
  if (value == value.roundToDouble()) return value.toInt().toString();
  return value.toString();
}
