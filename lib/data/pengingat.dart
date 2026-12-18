import 'models.dart';

/// Notifikasi di HP: menampilkan notifikasi yang baru masuk dan
/// menjadwalkan pengingat H-1 pukul 16.00 bagi orang tua.
abstract class Pengingat {
  Future<void> tampilkan(Notifikasi n);

  /// Menandai notifikasi yang sudah ada saat aplikasi dibuka, supaya tidak
  /// muncul lagi sebagai notifikasi HP.
  Future<void> tandaiSudahTampil(Iterable<String> idNotifikasi);
  Future<void> aturPengingatJadwal(List<Jadwal> jadwalMendatang);
  Future<void> batalSemua();
}

/// Dipakai di tes dan bila notifikasi HP tidak tersedia.
class PengingatKosong implements Pengingat {
  const PengingatKosong();
  @override
  Future<void> tampilkan(Notifikasi n) async {}
  @override
  Future<void> tandaiSudahTampil(Iterable<String> idNotifikasi) async {}
  @override
  Future<void> aturPengingatJadwal(List<Jadwal> jadwalMendatang) async {}
  @override
  Future<void> batalSemua() async {}
}
