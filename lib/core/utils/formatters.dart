import 'package:intl/intl.dart';

final NumberFormat _decimal = NumberFormat('#,##0.00', 'en_US');
final NumberFormat _integer = NumberFormat('#,##0', 'en_US');
final NumberFormat _compact = NumberFormat.compact(locale: 'en');

/// GZ prices use spaces as thousands separators and a dot for tyiyn:
/// `24 818.19 ₸`.
String formatTenge(num value) {
  final String formatted = _decimal.format(value).replaceAll(',', ' ');
  return '$formatted ₸';
}

String formatTengeShort(num value) =>
    '${_integer.format(value).replaceAll(',', ' ')} ₸';

String formatInteger(num value) =>
    _integer.format(value).replaceAll(',', ' ');

String formatCompact(num value) => _compact.format(value).toLowerCase();

String formatDate(DateTime date) {
  const List<String> months = <String>[
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  final String hour = date.hour.toString().padLeft(2, '0');
  final String minute = date.minute.toString().padLeft(2, '0');
  return '${date.day} ${months[date.month - 1]} ${date.year}, $hour:$minute';
}
