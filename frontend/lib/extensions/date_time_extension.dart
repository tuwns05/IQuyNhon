extension DateTimeExtension on DateTime {
  static const List<String> _vietnameseWeekdays = [
    'T2',
    'T3',
    'T4',
    'T5',
    'T6',
    'T7',
    'CN',
  ];

  String _twoDigits(int value) => value.toString().padLeft(2, '0');

  String toEEE() {
    return _vietnameseWeekdays[weekday - 1];
  }

  String toEEEddMMYYYYHHmm() {
    return '${toEEE()}, ${toddMMYYYY()}, ${_twoDigits(hour)}:${_twoDigits(minute)}';
  }

  String toEEEddMMYYYY() {
    return '${toEEE()}, ${toddMMYYYY()}';
  }

  String toddMMYYYY() {
    return '${_twoDigits(day)}/${_twoDigits(month)}/$year';
  }

  bool isSameDay(DateTime other) {
    return year == other.year && month == other.month && day == other.day;
  }
}
