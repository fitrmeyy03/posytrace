import 'package:flutter_test/flutter_test.dart';
import 'package:posytrace_skripsi/core/gizi/status_gizi.dart';

void main() {
  group('Z-score WHO', () {
    test('Aisyah 24 bulan 11,2 kg 86,5 cm: semua normal', () {
      final z = Who.hitung(jk: 'P', umurBulan: 24, beratKg: 11.2, tinggiCm: 86.5);
      expect(z.bbu, closeTo(-0.1, 0.25));
      expect(z.bbtb, closeTo(-0.3, 0.4));
      expect(z.label(Indikator.bbu).label, 'Berat badan normal');
      expect(z.label(Indikator.tbu).label, 'Normal');
      expect(z.label(Indikator.bbtb).label, 'Gizi baik');
    });

    test('Rizky 24 bulan 8,6 kg 82 cm: gizi buruk', () {
      final z = Who.hitung(jk: 'L', umurBulan: 24, beratKg: 8.6, tinggiCm: 82.0);
      expect(z.bbtb, lessThan(-3));
      expect(z.label(Indikator.bbtb).label, 'Gizi buruk');
      expect(z.label(Indikator.bbtb).nada, Nada.berat);
    });

    test('di bawah 24 bulan memakai tabel panjang badan', () {
      expect(identical(Who.tabelBbtb('P', 20), Who.tabelBbtb('P', 23)), isTrue);
      expect(identical(Who.tabelBbtb('P', 20), Who.tabelBbtb('P', 24)), isFalse);
    });

    test('median WHO memberi Z sekitar nol', () {
      // Median BB/U laki-laki 12 bulan menurut WHO = 9,6 kg.
      final z = Who.hitung(jk: 'L', umurBulan: 12, beratKg: 9.6, tinggiCm: 75.7);
      expect(z.bbu, closeTo(0, 0.05));
      expect(z.tbu, closeTo(0, 0.05));
    });
  });

  group('Label Permenkes No. 2 Tahun 2020', () {
    test('BB/U', () {
      expect(labelDari(Indikator.bbu, -3.1).label, 'Berat badan sangat kurang');
      expect(labelDari(Indikator.bbu, -2.5).label, 'Berat badan kurang');
      expect(labelDari(Indikator.bbu, -2.0).label, 'Berat badan normal');
      expect(labelDari(Indikator.bbu, 1.0).label, 'Berat badan normal');
      expect(labelDari(Indikator.bbu, 1.1).label, 'Risiko berat badan lebih');
    });
    test('TB/U', () {
      expect(labelDari(Indikator.tbu, -3.2).label, 'Sangat pendek');
      expect(labelDari(Indikator.tbu, -2.1).label, 'Pendek');
      expect(labelDari(Indikator.tbu, 3.0).label, 'Normal');
      expect(labelDari(Indikator.tbu, 3.1).label, 'Tinggi');
    });
    test('BB/TB', () {
      expect(labelDari(Indikator.bbtb, -3.1).label, 'Gizi buruk');
      expect(labelDari(Indikator.bbtb, -2.1).label, 'Gizi kurang');
      expect(labelDari(Indikator.bbtb, 1.0).label, 'Gizi baik');
      expect(labelDari(Indikator.bbtb, 1.5).label, 'Berisiko gizi lebih');
      expect(labelDari(Indikator.bbtb, 2.5).label, 'Gizi lebih');
      expect(labelDari(Indikator.bbtb, 3.5).label, 'Obesitas');
    });
    test('Nadia −1,9 dan Dimas −1,8 tetap normal', () {
      expect(labelDari(Indikator.bbtb, -1.9).normal, isTrue);
      expect(labelDari(Indikator.bbu, -1.8).normal, isTrue);
    });
  });

  test('umur dalam bulan penuh', () {
    expect(umurBulan(DateTime(2024, 12, 20), DateTime(2026, 12, 17)), 23);
    expect(umurBulan(DateTime(2024, 12, 17), DateTime(2026, 12, 17)), 24);
  });
}
