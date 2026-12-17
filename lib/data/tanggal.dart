/// Bantuan tanggal dan angka berformat Indonesia.
library;

const _bulan = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', 'Juli',
  'Agustus', 'September', 'Oktober', 'November', 'Desember',
];
const _bulanPendek = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
];
const _hari = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];

DateTime tanggalSaja(DateTime t) => DateTime(t.year, t.month, t.day);

bool samaHari(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

DateTime tambahBulan(DateTime t, int n) {
  final m = t.month - 1 + n;
  final y = t.year + (m / 12).floor();
  final mm = m % 12 + 1;
  final akhir = DateTime(y, mm + 1, 0).day;
  return DateTime(y, mm, t.day > akhir ? akhir : t.day);
}

String keIso(DateTime t) =>
    '${t.year.toString().padLeft(4, '0')}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';

DateTime dariIso(String s) {
  final p = s.split('-').map(int.parse).toList();
  return DateTime(p[0], p[1], p[2]);
}

/// Mengubah Timestamp Firestore, DateTime atau String menjadi DateTime.
DateTime? keWaktu(Object? v) {
  if (v == null) return null;
  if (v is DateTime) return v;
  if (v is String) return DateTime.tryParse(v);
  try {
    // Timestamp dari cloud_firestore, tanpa impor langsung.
    return (v as dynamic).toDate() as DateTime;
  } catch (_) {
    return null;
  }
}

/// "Rabu, 17 Desember 2026"
String fPanjang(DateTime t) =>
    '${_hari[t.weekday - 1]}, ${t.day} ${_bulan[t.month - 1]} ${t.year}';

/// "17 Desember 2026"
String fTanggal(DateTime t) => '${t.day} ${_bulan[t.month - 1]} ${t.year}';

/// "17 Des 2026"
String fPendek(DateTime t) => '${t.day} ${_bulanPendek[t.month - 1]} ${t.year}';

/// "Rabu, 17 Desember"
String fHari(DateTime t) => '${_hari[t.weekday - 1]}, ${t.day} ${_bulan[t.month - 1]}';

/// "Des"
String fBulanPendek(DateTime t) => _bulanPendek[t.month - 1];

/// "Desember 2026"
String fBulanTahun(DateTime t) => '${_bulan[t.month - 1]} ${t.year}';

String namaHari(DateTime t) => _hari[t.weekday - 1];

/// "16.05"
String fJam(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}.${t.minute.toString().padLeft(2, '0')}';

/// Satu desimal dengan koma: 11.2 → "11,2".
String n1(num v) => v.toStringAsFixed(1).replaceAll('.', ',');

/// Z-score bertanda: -0.62 → "−0,6".
String fZ(double z) => '${z < 0 ? '−' : '+'}${n1(z.abs())}';

/// "11,2" atau "11.2" → 11.2; kosong → null.
double? bacaAngka(String s) {
  final t = s.trim().replaceAll(',', '.');
  if (t.isEmpty) return null;
  return double.tryParse(t);
}

/// "081234567890" → "0812 3456 7890"
String fHp(String hp) {
  final d = hp.replaceAll(RegExp(r'\D'), '');
  if (d.length < 9) return d;
  return '${d.substring(0, 4)} ${d.substring(4, 8)} ${d.substring(8)}';
}

/// Waktu relatif untuk notifikasi: "Hari ini, 16.00", "Kemarin, 08.12", "14 Des 2026".
String fWaktuNotif(DateTime t, DateTime sekarang) {
  if (samaHari(t, sekarang)) return 'Hari ini, ${fJam(t)}';
  if (samaHari(t, sekarang.subtract(const Duration(days: 1)))) {
    return 'Kemarin, ${fJam(t)}';
  }
  return fPendek(t);
}
