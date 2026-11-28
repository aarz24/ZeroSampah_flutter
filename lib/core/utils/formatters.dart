final _thousands = RegExp(r'\d(?=(\d{3})+$)');

String _integer(num value) => value.round().toString().replaceAllMapped(
  _thousands,
  (match) => '${match[0]}.',
);

String formatRupiah(num value) => 'Rp${_integer(value)}';

String formatPoints(num value) => '${_integer(value)} poin';

String formatKg(double value, {int decimals = 2, bool idDecimal = true}) {
  final weight = value.toStringAsFixed(decimals);
  return '${idDecimal ? weight.replaceAll('.', ',') : weight} kg';
}

String formatCo2e(double value) => '${formatKg(value)} CO₂e';

const _months = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

String formatTanggal(DateTime date, {bool shortMonth = true}) {
  final month = _months[date.month - 1];
  return '${date.day} ${shortMonth ? month.substring(0, 3) : month} ${date.year}';
}

String formatBulanTahun(DateTime date) => '${_months[date.month - 1]} ${date.year}';

String formatTanggalWaktu(DateTime date) {
  final hour = date.hour.toString().padLeft(2, '0');
  final minute = date.minute.toString().padLeft(2, '0');
  return '${formatTanggal(date)} • $hour.$minute';
}

String formatDistance(double km) {
  if (km < 0.1) return '< 100 m';
  if (km < 1) return '${(km * 1000).round()} m';
  return '${km.toStringAsFixed(1).replaceAll('.', ',')} km';
}

String formatCoordinatesFriendly(double lat, double lng) {
  String degrees(double value) {
    final rounded = double.parse(value.toStringAsFixed(3));
    if (rounded == 0) return '0°';
    return '${rounded.toString().replaceFirst(RegExp(r'\.0$'), '').replaceAll('.', ',')}°';
  }

  return 'Sekitar ${degrees(lat)}, ${degrees(lng)}';
}

/// Accept both decimal separators used by the resident and operator forms.
double? parseWeightKg(String raw) {
  final kg = double.tryParse(raw.trim().replaceAll(',', '.'));
  return kg != null && kg >= 0.01 && kg <= 1000 ? kg : null;
}

String? validateWeightKg(String? raw) =>
    parseWeightKg(raw ?? '') == null ? 'Isi 0,01 sampai 1.000 kg.' : null;
