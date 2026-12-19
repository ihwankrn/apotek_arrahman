const _weekdays = [
  'Senin',
  'Selasa',
  'Rabu',
  'Kamis',
  'Jumat',
  'Sabtu',
  'Minggu',
];

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

String dashboardGreeting(DateTime dateTime, {String? name}) {
  final displayName =
      (name != null && name.trim().isNotEmpty) ? name.trim() : 'Administrator';
  if (dateTime.hour < 11) return 'Selamat pagi, $displayName';
  if (dateTime.hour < 15) return 'Selamat siang, $displayName';
  if (dateTime.hour < 18) return 'Selamat sore, $displayName';
  return 'Selamat malam, $displayName';
}

String formatDashboardDate(DateTime dateTime) {
  final weekday = _weekdays[dateTime.weekday - 1];
  final month = _months[dateTime.month - 1];
  return '$weekday, ${dateTime.day} $month ${dateTime.year}';
}

String formatShortDashboardDate(DateTime dateTime) {
  return '${dateTime.day} ${_months[dateTime.month - 1]}';
}

String formatDashboardCurrency(int amount) {
  final digits = amount.abs().toString();
  final grouped = digits.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => '.',
  );
  final sign = amount < 0 ? '-' : '';
  return 'Rp $sign$grouped';
}

String formatCompactDashboardCurrency(int amount) {
  if (amount.abs() < 1000000) {
    return formatDashboardCurrency(amount);
  }
  final millions = amount / 1000000;
  final formatted = millions.toStringAsFixed(1).replaceAll('.', ',');
  return 'Rp $formatted jt';
}
