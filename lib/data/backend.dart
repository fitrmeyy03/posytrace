import 'dart:math' as math;

import 'models.dart';

/// Semua data yang boleh dilihat pengguna yang sedang masuk.
class DataPosyandu {
  final List<Pengguna> pengguna;
  final List<Balita> balita;
  final List<Kunjungan> kunjungan;
  final List<Jadwal> jadwal;
  final List<Artikel> artikel;
  final List<Notifikasi> notifikasi;
  final Pengaturan pengaturan;

  const DataPosyandu({
    this.pengguna = const [],
    this.balita = const [],
    this.kunjungan = const [],
    this.jadwal = const [],
    this.artikel = const [],
    this.notifikasi = const [],
    this.pengaturan = const Pengaturan(),
  });

  DataPosyandu copyWith({
    List<Pengguna>? pengguna,
    List<Balita>? balita,
    List<Kunjungan>? kunjungan,
    List<Jadwal>? jadwal,
    List<Artikel>? artikel,
    List<Notifikasi>? notifikasi,
    Pengaturan? pengaturan,
  }) =>
      DataPosyandu(
        pengguna: pengguna ?? this.pengguna,
        balita: balita ?? this.balita,
        kunjungan: kunjungan ?? this.kunjungan,
        jadwal: jadwal ?? this.jadwal,
        artikel: artikel ?? this.artikel,
        notifikasi: notifikasi ?? this.notifikasi,
        pengaturan: pengaturan ?? this.pengaturan,
      );
}

/// Kesalahan yang pesannya boleh ditampilkan langsung ke pengguna.
class PesanGagal implements Exception {
  final String pesan;
  const PesanGagal(this.pesan);
  @override
  String toString() => pesan;
}

/// Hasil pembuatan akun atau reset kata sandi.
class AkunBaru {
  final String id;
  final String sandiSementara;
  const AkunBaru(this.id, this.sandiSementara);
}

/// Sumber data aplikasi. Ada dua: [DemoBackend] (data contoh di memori)
/// dan [FirebaseBackend] (Firebase Auth + Firestore).
abstract class Backend {
  /// true bila memakai data contoh, bukan Firebase.
  bool get modeContoh;

  /// Pengguna yang masih masuk dari sesi sebelumnya, bila ada.
  Future<Pengguna?> sesiTersimpan();

  /// Masuk dengan nomor HP dan kata sandi. Melempar [PesanGagal].
  Future<Pengguna> masuk(String noHp, String sandi);

  Future<void> keluar();

  /// Mengganti kata sandi pengguna yang sedang masuk dan menandai
  /// kata sandi sementara sudah diganti.
  Future<void> gantiSandi(String sandiLama, String sandiBaru);

  /// Data yang terus diperbarui untuk pengguna [u].
  Stream<DataPosyandu> pantau(Pengguna u);

  /// Membuat akun (kader oleh bidan, orang tua oleh kader) dengan kata
  /// sandi sementara.
  Future<AkunBaru> buatAkun({
    required String nama,
    required String noHp,
    required Peran peran,
  });

  /// Kata sandi sementara baru untuk akun lain. Butuh Cloud Functions
  /// bila memakai Firebase.
  Future<String> resetSandi(Pengguna target);

  /// Mengubah nama atau status akun pengguna lain.
  Future<void> ubahPengguna(Pengguna p);

  Future<void> catatMasuk(Pengguna p);
  Future<void> simpanTokenFcm(Pengguna p, String token);

  /// Menyimpan dokumen. Bila id kosong, dokumen baru dibuat dan id-nya
  /// dikembalikan.
  Future<String> simpanBalita(Balita b);
  Future<String> simpanKunjungan(Kunjungan k);
  Future<String> simpanJadwal(Jadwal j);
  Future<void> hapusJadwal(String id);
  Future<String> simpanArtikel(Artikel a);
  Future<void> hapusArtikel(String id);
  Future<void> tambahDibaca(String idArtikel);

  Future<void> kirimNotifikasi(List<Notifikasi> daftar);
  Future<void> tandaiDibaca(String idNotifikasi);
}

/// "+62 812-3456-7890" → "081234567890".
String normalisasiHp(String hp) {
  var d = hp.replaceAll(RegExp(r'\D'), '');
  if (d.startsWith('62')) d = '0${d.substring(2)}';
  if (d.startsWith('8')) d = '0$d';
  return d;
}

bool hpValid(String hp) {
  final d = normalisasiHp(hp);
  return d.startsWith('08') && d.length >= 10 && d.length <= 14;
}

/// Kata sandi sementara: dua huruf dan empat angka, mis. "KM4821".
String buatSandiSementara([math.Random? acak]) {
  const huruf = 'ABCDEFGHJKMNPQRSTUVWXYZ';
  final r = acak ?? math.Random.secure();
  return '${huruf[r.nextInt(huruf.length)]}${huruf[r.nextInt(huruf.length)]}'
      '${1000 + r.nextInt(9000)}';
}
