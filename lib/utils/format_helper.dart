/// Fungsi bantu (helper) untuk pemformatan angka dan tanggal di SehatKu Harian.
///
/// Memenuhi cakupan modul Job 2 (Dasar Dart: fungsi bantu yang dipisah).
String formatAngka(double value) {
  return value == value.roundToDouble()
      ? value.toInt().toString()
      : value.toStringAsFixed(1);
}

String formatNilaiDenganSatuan(double? value, String unit) {
  if (value == null) return '-';
  return '${formatAngka(value)} $unit';
}

String formatProgresTarget(double progress, double target, String unit) {
  return '${formatAngka(progress)} / ${formatAngka(target)} $unit';
}

String formatTanggalSingkat(DateTime date) {
  const namaBulan = [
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
  return '${date.day} ${namaBulan[date.month - 1]} ${date.year}';
}

String namaHariSingkat(int weekday) {
  const hari = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
  if (weekday < 1 || weekday > 7) return '-';
  return hari[weekday - 1];
}

