import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import 'who_tables.dart';

/// Tiga indikator status gizi yang dipakai PosyTrace.
enum Indikator {
  bbu('BB/U', 'Berat', 'Berat'),
  tbu('TB/U', 'Tinggi', 'Tinggi'),
  bbtb('BB/TB', 'Berat–Tinggi', 'Berat–tinggi');

  const Indikator(this.kode, this.tabOrangTua, this.labelOrangTua);

  /// Singkatan resmi, untuk kader dan bidan.
  final String kode;

  /// Label tab grafik untuk orang tua (bahasa sehari-hari).
  final String tabOrangTua;

  /// Awal kalimat status untuk orang tua, mis. "Berat: ...".
  final String labelOrangTua;
}

/// Tingkat risiko sebuah label. Urutan dipakai untuk mengurutkan balita.
enum Nada {
  baik(0),
  lebih(1),
  kurang(2),
  berat(3);

  const Nada(this.rank);
  final int rank;

  Color get color => switch (this) {
        Nada.berat => AppColors.statusSevere,
        Nada.kurang => AppColors.statusUnder,
        Nada.lebih => AppColors.statusOver,
        Nada.baik => AppColors.statusNormal,
      };

  Color get background => switch (this) {
        Nada.berat => AppColors.statusSevereBg,
        Nada.kurang => AppColors.statusUnderBg,
        Nada.lebih => AppColors.statusOverBg,
        Nada.baik => AppColors.statusNormalBg,
      };
}

/// Satu label status gizi sesuai Permenkes No. 2 Tahun 2020.
class LabelGizi {
  final Indikator indikator;
  final String label;
  final Nada nada;
  const LabelGizi(this.indikator, this.label, this.nada);

  bool get normal => nada == Nada.baik;

  /// Kalimat sederhana untuk orang tua, tanpa angka Z-score.
  String get kalimatOrangTua => kalimatSederhana[label] ?? label;

  @override
  bool operator ==(Object other) =>
      other is LabelGizi && other.indikator == indikator && other.label == label;

  @override
  int get hashCode => Object.hash(indikator, label);
}

/// Label Permenkes No. 2 Tahun 2020 untuk satu indikator dan satu Z-score.
LabelGizi labelDari(Indikator i, double z) {
  switch (i) {
    case Indikator.bbu:
      if (z < -3) return const LabelGizi(Indikator.bbu, 'Berat badan sangat kurang', Nada.berat);
      if (z < -2) return const LabelGizi(Indikator.bbu, 'Berat badan kurang', Nada.kurang);
      if (z <= 1) return const LabelGizi(Indikator.bbu, 'Berat badan normal', Nada.baik);
      return const LabelGizi(Indikator.bbu, 'Risiko berat badan lebih', Nada.lebih);
    case Indikator.tbu:
      if (z < -3) return const LabelGizi(Indikator.tbu, 'Sangat pendek', Nada.berat);
      if (z < -2) return const LabelGizi(Indikator.tbu, 'Pendek', Nada.kurang);
      if (z <= 3) return const LabelGizi(Indikator.tbu, 'Normal', Nada.baik);
      return const LabelGizi(Indikator.tbu, 'Tinggi', Nada.baik);
    case Indikator.bbtb:
      if (z < -3) return const LabelGizi(Indikator.bbtb, 'Gizi buruk', Nada.berat);
      if (z < -2) return const LabelGizi(Indikator.bbtb, 'Gizi kurang', Nada.kurang);
      if (z <= 1) return const LabelGizi(Indikator.bbtb, 'Gizi baik', Nada.baik);
      if (z <= 2) return const LabelGizi(Indikator.bbtb, 'Berisiko gizi lebih', Nada.lebih);
      if (z <= 3) return const LabelGizi(Indikator.bbtb, 'Gizi lebih', Nada.lebih);
      return const LabelGizi(Indikator.bbtb, 'Obesitas', Nada.berat);
  }
}

const kalimatSederhana = <String, String>{
  'Berat badan sangat kurang': 'Berat badan jauh di bawah anak seusianya',
  'Berat badan kurang': 'Berat badan masih kurang untuk usianya',
  'Berat badan normal': 'Berat badan sesuai usianya',
  'Risiko berat badan lebih': 'Berat badan sedikit di atas anak seusianya',
  'Sangat pendek': 'Tinggi badan jauh di bawah anak seusianya',
  'Pendek': 'Tinggi badan masih kurang untuk usianya',
  'Normal': 'Tinggi badan sesuai usianya',
  'Tinggi': 'Tinggi badan di atas rata-rata anak seusianya',
  'Gizi buruk': 'Berat badan sangat kurang dibanding tingginya',
  'Gizi kurang': 'Berat badan kurang dibanding tingginya',
  'Gizi baik': 'Berat badan seimbang dengan tingginya',
  'Berisiko gizi lebih': 'Berat badan mulai berlebih untuk tingginya',
  'Gizi lebih': 'Berat badan berlebih untuk tingginya',
  'Obesitas': 'Berat badan jauh berlebih untuk tingginya',
};

/// Hasil Z-score tiga indikator.
class ZScore {
  final double bbu;
  final double tbu;
  final double bbtb;
  const ZScore({required this.bbu, required this.tbu, required this.bbtb});

  double of(Indikator i) => switch (i) {
        Indikator.bbu => bbu,
        Indikator.tbu => tbu,
        Indikator.bbtb => bbtb,
      };

  LabelGizi label(Indikator i) => labelDari(i, of(i));
}

/// Perhitungan Z-score metode LMS WHO.
class Who {
  Who._();

  static List<double> _lms(LmsTable t, double x) {
    var i = (x - t.start) / t.step;
    i = i.clamp(0, t.l.length - 1).toDouble();
    final i0 = i.floor();
    final i1 = math.min(t.l.length - 1, i0 + 1);
    final f = i - i0;
    double g(List<double> a) => a[i0] + (a[i1] - a[i0]) * f;
    return [g(t.l), g(t.m), g(t.s)];
  }

  static double _z(LmsTable t, double x, double y, {required bool adjust}) {
    final lms = _lms(t, x);
    final l = lms[0], m = lms[1], s = lms[2];
    var z = (math.pow(y / m, l) - 1) / (l * s);
    if (adjust && z.abs() > 3) {
      double sd(double k) => m * math.pow(1 + l * s * k, 1 / l);
      z = z > 3
          ? 3 + (y - sd(3)) / (sd(3) - sd(2))
          : -3 + (y - sd(-3)) / (sd(-2) - sd(-3));
    }
    return z.toDouble();
  }

  /// Nilai ukur pada Z tertentu (untuk area dan garis bantu grafik).
  static double nilaiPada(LmsTable t, double x, double z) {
    final lms = _lms(t, x);
    return (lms[1] * math.pow(1 + lms[0] * lms[2] * z, 1 / lms[0])).toDouble();
  }

  /// [jk] 'L' atau 'P'.
  static LmsTable tabelBbu(String jk) => whoTables['wfa_$jk']!;
  static LmsTable tabelTbu(String jk) => whoTables['lhfa_$jk']!;

  /// Di bawah 24 bulan memakai tabel panjang badan, sesudahnya tinggi badan.
  static LmsTable tabelBbtb(String jk, int umurBulan) =>
      whoTables[(umurBulan < 24 ? 'wfl_' : 'wfh_') + jk]!;

  static ZScore hitung({
    required String jk,
    required int umurBulan,
    required double beratKg,
    required double tinggiCm,
  }) {
    final u = umurBulan.toDouble();
    return ZScore(
      bbu: _z(tabelBbu(jk), u, beratKg, adjust: true),
      tbu: _z(tabelTbu(jk), u, tinggiCm, adjust: false),
      bbtb: _z(tabelBbtb(jk, umurBulan), tinggiCm, beratKg, adjust: true),
    );
  }
}

/// Umur dalam bulan penuh.
int umurBulan(DateTime lahir, DateTime pada) {
  var m = (pada.year - lahir.year) * 12 + pada.month - lahir.month;
  if (pada.day < lahir.day) m--;
  return math.max(0, m);
}
