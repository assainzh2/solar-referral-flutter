const _months = [
  'January', 'February', 'March', 'April', 'May', 'June', //
  'July', 'August', 'September', 'October', 'November', 'December',
];

String euro(double value) =>
    value < 0 ? '−€${(-value).toStringAsFixed(2)}' : '€${value.toStringAsFixed(2)}';

String kwh(double value) => '${value.toStringAsFixed(1)} kWh';

String monthName(DateTime date) => _months[date.month - 1];

/// e.g. "16 June".
String dayMonth(DateTime date) => '${date.day} ${monthName(date)}';

/// e.g. "2 Mar".
String shortDate(DateTime date) => '${date.day} ${monthName(date).substring(0, 3)}';
