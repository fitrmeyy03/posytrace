import 'dart:async';

import 'package:flutter/widgets.dart';

import 'backend.dart';
import 'demo_backend.dart' show buatKunjungan;
import 'models.dart';
import 'pengingat.dart';
import 'tanggal.dart';

export 'backend.dart' show PesanGagal, AkunBaru, hpValid, normalisasiHp;
export 'models.dart';
export 'tanggal.dart';

/// Keadaan aplikasi: siapa yang masuk dan data Posyandu yang terlihat.
/// Halaman membaca lewat `AppState.of(context)`.
class AppState extends ChangeNotifier {
  AppState(this.backend, {Pengingat? pengingat, DateTime Function()? jam})
      : pengingat = pengingat ?? const PengingatKosong(),
        _jam = jam ?? DateTime.now;

  final Backend backend;
  final Pengingat pengingat;
  final DateTime Function() _jam;

  Pengguna? _saya;
  DataPosyandu _data = const DataPosyandu();
  StreamSubscription<DataPosyandu>? _langganan;
  bool _siap = false;
  final _notifTerlihat = <String>{};

  static AppState of(BuildContext context, {bool dengar = true}) {
    final w = dengar
        ? context.dependOnInheritedWidgetOfExactType<AppScope>()
        : context.getInheritedWidgetOfExactType<AppScope>();
    assert(w != null, 'AppScope tidak ditemukan');
    return w!.notifier!;
  }

  // ---------- Sesi ----------

  Pengguna? get saya => _saya;
  bool get sudahMasuk => _saya != null;
  bool get siap => _siap;
  bool get modeContoh => backend.modeContoh;
  DataPosyandu get data => _data;
  Pengaturan get pengaturan => _data.pengaturan;
  String get namaPosyandu => pengaturan.namaPosyandu;
  DateTime get sekarang => _jam();
  DateTime get hariIni => tanggalSaja(_jam());

  /// Rute beranda sesuai peran.
  String get ruteBeranda => switch (_saya?.peran) {
        Peran.kader => '/kader-home',
        Peran.bidan => '/midwife-home',
        _ => '/home',
      };

  Future<void> pulihkanSesi() async {
    try {
      final p = await backend.sesiTersimpan();
      if (p != null) await _mulai(p);
    } catch (_) {
      // Sesi lama tidak bisa dipakai, pengguna masuk lagi.
    }
  }

  Future<Pengguna> masuk(String noHp, String sandi) async {
    final p = await backend.masuk(noHp, sandi);
    await _mulai(p);
    unawaited(backend.catatMasuk(p).catchError((_) {}));
    return _saya!;
  }

  Future<void> _mulai(Pengguna p) async {
    _saya = p;
    _notifTerlihat.clear();
    await _langganan?.cancel();
    final pertama = Completer<void>();
    _langganan = backend.pantau(p).listen((d) {
      final awal = !_siap;
      _data = d;
      _siap = true;
      final baru = d.pengguna.where((u) => u.id == p.id).firstOrNull;
      if (baru != null) _saya = baru;
      if (_saya != null && !_saya!.aktif) {
        unawaited(keluar());
        return;
      }
      _setelahDataBerubah(awal);
      notifyListeners();
      if (!pertama.isCompleted) pertama.complete();
    }, onError: (Object e) {
      if (!pertama.isCompleted) pertama.completeError(e);
    });
    notifyListeners();
    await pertama.future.timeout(const Duration(seconds: 20), onTimeout: () {});
  }

  void _setelahDataBerubah(bool awal) {
    final u = _saya;
    if (u == null) return;
    // Notifikasi baru saat aplikasi terbuka ditampilkan di HP.
    for (final n in notifikasiSaya) {
      if (_notifTerlihat.add(n.id) && !awal && !n.sudahDibaca) {
        unawaited(pengingat.tampilkan(n));
      }
    }
    if (u.peran == Peran.orangTua && !pengaturan.cloudFunctionsAktif) {
      unawaited(pengingat.aturPengingatJadwal(jadwalMendatang));
      unawaited(_buatPengingatJatuhTempo());
    }
  }

  /// Tanpa Cloud Functions, pengingat H-1 pukul 16.00 dibuat oleh HP
  /// orang tua sendiri: notifikasi lokal terjadwal, lalu dicatat di
  /// daftar notifikasi saat aplikasi dibuka sesudah waktunya.
  Future<void> _buatPengingatJatuhTempo() async {
    final u = _saya;
    if (u == null) return;
    final now = sekarang;
    final baru = <Notifikasi>[];
    for (final j in _data.jadwal) {
      final waktu = j.tanggal.subtract(const Duration(days: 1)).add(const Duration(hours: 16));
      final id = 'pengingat_${j.id}_${u.id}';
      if (now.isBefore(waktu) || !now.isBefore(j.tanggal.add(const Duration(days: 1)))) continue;
      if (_data.notifikasi.any((n) => n.id == id)) continue;
      baru.add(Notifikasi(
        id: id,
        idPenerima: u.id,
        jenis: JenisNotifikasi.pengingatJadwal,
        idJadwal: j.id,
        judul: 'Pengingat: Posyandu besok',
        pesan: '${j.kegiatan}, ${fHari(j.tanggal)} pukul ${j.jam} di ${j.lokasi}.',
        dibuatPada: waktu,
      ));
    }
    if (baru.isNotEmpty) {
      _notifTerlihat.addAll(baru.map((n) => n.id));
      await backend.kirimNotifikasi(baru);
    }
  }

  Future<void> keluar() async {
    final u = _saya;
    if (u != null && u.tokenFcm != null && u.tokenFcm!.isNotEmpty) {
      // HP ini berhenti menerima notifikasi untuk akun yang keluar.
      try {
        await backend.simpanTokenFcm(u, '');
      } catch (_) {}
    }
    await _langganan?.cancel();
    _langganan = null;
    await pengingat.batalSemua();
    await backend.keluar();
    _saya = null;
    _siap = false;
    _data = const DataPosyandu();
    notifyListeners();
  }

  Future<void> gantiSandi(String lama, String baru) async {
    await backend.gantiSandi(lama, baru);
    final u = _saya;
    if (u != null) _saya = u.copyWith(sandiSementara: false);
    notifyListeners();
  }

  // ---------- Bacaan ----------

  List<Pengguna> get orangTua => _data.pengguna.where((p) => p.peran == Peran.orangTua).toList()
    ..sort((a, b) => a.nama.compareTo(b.nama));
  List<Pengguna> get kader => _data.pengguna.where((p) => p.peran == Peran.kader).toList()
    ..sort((a, b) => a.nama.compareTo(b.nama));
  List<Pengguna> get bidan => _data.pengguna.where((p) => p.peran == Peran.bidan).toList();

  Pengguna? pengguna(String id) => _data.pengguna.where((p) => p.id == id).firstOrNull;
  Balita? balitaById(String id) => _data.balita.where((b) => b.id == id).firstOrNull;
  Jadwal? jadwalById(String id) => _data.jadwal.where((j) => j.id == id).firstOrNull;
  Artikel? artikelById(String id) => _data.artikel.where((a) => a.id == id).firstOrNull;
  Kunjungan? kunjunganById(String id) => _data.kunjungan.where((k) => k.id == id).firstOrNull;

  List<Balita> get semuaBalita => [..._data.balita]..sort((a, b) => a.nama.compareTo(b.nama));

  List<Balita> balitaMilik(String idOrangTua) =>
      semuaBalita.where((b) => b.idOrangTua == idOrangTua).toList();

  /// Balita orang tua yang sedang masuk.
  List<Balita> get anakSaya => balitaMilik(_saya?.id ?? '');

  List<Kunjungan> riwayat(String idBalita) =>
      _data.kunjungan.where((k) => k.idBalita == idBalita).toList()
        ..sort((a, b) => a.tanggal.compareTo(b.tanggal));

  Kunjungan? terakhir(String idBalita) {
    final r = riwayat(idBalita);
    return r.isEmpty ? null : r.last;
  }

  Kunjungan? sebelumnya(String idBalita) {
    final r = riwayat(idBalita);
    return r.length < 2 ? null : r[r.length - 2];
  }

  bool perlu(Balita b) => terakhir(b.id)?.perluPerhatian ?? false;

  /// Urut dari yang paling berisiko, lalu Z-score terendah.
  List<Balita> urutRisiko(Iterable<Balita> daftar) {
    final l = daftar.toList();
    int rank(Balita b) => terakhir(b.id)?.terberat.nada.rank ?? -1;
    double z(Balita b) {
      final k = terakhir(b.id);
      return k == null ? 0 : k.z.of(k.terberat.indikator);
    }

    l.sort((a, b) {
      final r = rank(b).compareTo(rank(a));
      return r != 0 ? r : z(a).compareTo(z(b));
    });
    return l;
  }

  List<Balita> get perluPerhatian => urutRisiko(_data.balita.where(perlu));

  List<Jadwal> get jadwalMendatang => _data.jadwal.where((j) => !j.tanggal.isBefore(hariIni)).toList()
    ..sort((a, b) => a.tanggal.compareTo(b.tanggal));

  List<Jadwal> get jadwalSelesai => _data.jadwal.where((j) => j.tanggal.isBefore(hariIni)).toList()
    ..sort((a, b) => b.tanggal.compareTo(a.tanggal));

  Jadwal? get jadwalBerikutnya => jadwalMendatang.firstOrNull;

  Jadwal? get jadwalHariIni => jadwalMendatang.where((j) => samaHari(j.tanggal, hariIni)).firstOrNull;

  /// Balita yang ditimbang pada tanggal jadwal.
  List<Balita> tercatatPada(Jadwal j) {
    final ids = _data.kunjungan
        .where((k) => k.idJadwal == j.id || samaHari(k.tanggal, j.tanggal))
        .map((k) => k.idBalita)
        .toSet();
    return semuaBalita.where((b) => ids.contains(b.id)).toList();
  }

  int get kunjunganBulanIni => _data.kunjungan
      .where((k) => k.tanggal.year == hariIni.year && k.tanggal.month == hariIni.month)
      .length;

  /// Kunjungan terbaru, untuk "Aktivitas terakhir" kader.
  List<Kunjungan> get kunjunganTerbaru => [..._data.kunjungan]..sort((a, b) {
      final t = b.tanggal.compareTo(a.tanggal);
      return t != 0 ? t : b.id.compareTo(a.id);
    });

  List<Artikel> get artikelTerbit => _data.artikel.where((a) => a.terbit).toList()
    ..sort((a, b) => (b.tanggalTerbit ?? DateTime(0)).compareTo(a.tanggalTerbit ?? DateTime(0)));

  List<Artikel> get artikelDraf => _data.artikel.where((a) => !a.terbit).toList()
    ..sort((a, b) => (b.dibuatPada ?? DateTime(0)).compareTo(a.dibuatPada ?? DateTime(0)));

  List<Notifikasi> get notifikasiSaya =>
      _data.notifikasi.where((n) => n.idPenerima == _saya?.id).toList()
        ..sort((a, b) => b.dibuatPada.compareTo(a.dibuatPada));

  int get notifikasiBaru => notifikasiSaya.where((n) => !n.sudahDibaca).length;

  // ---------- Tindakan ----------

  /// Kader menambah keluarga: akun orang tua beserta balitanya.
  Future<AkunBaru> tambahKeluarga({
    required String namaOrangTua,
    required String noHp,
    required List<Balita> balita,
  }) async {
    final akun = await backend.buatAkun(nama: namaOrangTua, noHp: noHp, peran: Peran.orangTua);
    final dipakai = <String>{};
    for (final b in balita) {
      final id = kodeBalitaBaru(dipakai);
      dipakai.add(id);
      await backend.simpanBalita(Balita(
        id: id,
        idOrangTua: akun.id,
        nama: b.nama.trim(),
        jenisKelamin: b.jenisKelamin,
        tanggalLahir: b.tanggalLahir,
      ));
    }
    return akun;
  }

  Future<String> simpanBalita(Balita b) => backend.simpanBalita(b.id.isNotEmpty
      ? b
      : Balita(
          id: kodeBalitaBaru(),
          idOrangTua: b.idOrangTua,
          nama: b.nama.trim(),
          jenisKelamin: b.jenisKelamin,
          tanggalLahir: b.tanggalLahir,
        ));

  /// ID balita berikutnya, mis. "KJR-041". ID ini juga kode yang
  /// ditampilkan di detail balita (kolom id_balita di kamus data).
  String kodeBalitaBaru([Set<String> dipakai = const {}]) {
    var maks = 0;
    for (final id in [..._data.balita.map((b) => b.id), ...dipakai]) {
      final m = RegExp(r'^KJR-(\d+)$').firstMatch(id);
      if (m != null) maks = maks > int.parse(m[1]!) ? maks : int.parse(m[1]!);
    }
    return 'KJR-${(maks + 1).toString().padLeft(3, '0')}';
  }

  /// Kader mencatat penimbangan. Bila hasilnya gizi buruk, bidan dan
  /// orang tua langsung diberi notifikasi.
  Future<Kunjungan> catatKunjungan({
    required Balita balita,
    required DateTime tanggal,
    required double berat,
    required double tinggi,
    double? lingkarKepala,
    double? lingkarLengan,
  }) async {
    final j = _data.jadwal.where((j) => samaHari(j.tanggal, tanggal)).firstOrNull;
    // Satu kunjungan per balita per hari: pencatatan ulang mengganti yang lama.
    final lama = _data.kunjungan
        .where((k) => k.idBalita == balita.id && samaHari(k.tanggal, tanggal))
        .firstOrNull;
    var k = buatKunjungan(
      id: lama?.id ?? '',
      balita: balita,
      idKader: _saya!.id,
      idJadwal: j?.id,
      tanggal: tanggal,
      berat: berat,
      tinggi: tinggi,
      lingkarKepala: lingkarKepala,
      lingkarLengan: lingkarLengan,
    );
    final id = await backend.simpanKunjungan(k);
    k = Kunjungan(
      id: id, idBalita: k.idBalita, idOrangTua: k.idOrangTua, idKader: k.idKader,
      idJadwal: k.idJadwal, tanggal: k.tanggal, umurBulan: k.umurBulan, berat: k.berat,
      tinggi: k.tinggi, lingkarKepala: k.lingkarKepala, lingkarLengan: k.lingkarLengan, z: k.z,
    );
    if (k.giziBuruk) {
      final now = sekarang;
      await backend.kirimNotifikasi([
        for (final b in bidan)
          Notifikasi(
            id: '',
            idPenerima: b.id,
            jenis: JenisNotifikasi.giziBuruk,
            idKunjungan: id,
            judul: 'Peringatan gizi buruk',
            pesan: '${balita.nama} (${k.umurBulan} bulan): hasil penimbangan ${fPendek(k.tanggal)} '
                'menunjukkan gizi buruk (BB/TB ${fZ(k.z.bbtb)}).',
            dibuatPada: now,
          ),
        Notifikasi(
          id: '',
          idPenerima: balita.idOrangTua,
          jenis: JenisNotifikasi.giziBuruk,
          idKunjungan: id,
          judul: 'Hasil penimbangan ${balita.namaDepan} perlu perhatian',
          pesan: 'Berat badan ${balita.namaDepan} sangat kurang dibanding tingginya. '
              'Bidan sudah diberi tahu. Silakan bicarakan dengan bidan atau kader.',
          dibuatPada: now,
        ),
      ]);
    }
    return k;
  }

  /// Menyimpan jadwal. Jadwal baru dikabarkan ke semua orang tua.
  Future<String> simpanJadwal(Jadwal j) async {
    final baru = j.id.isEmpty;
    final id = await backend.simpanJadwal(Jadwal(
      id: j.id,
      idKader: j.idKader.isEmpty ? _saya!.id : j.idKader,
      tanggal: tanggalSaja(j.tanggal),
      jamMulai: j.jamMulai,
      jamSelesai: j.jamSelesai,
      lokasi: j.lokasi,
      kegiatan: j.kegiatan,
    ));
    if (baru) {
      final now = sekarang;
      await backend.kirimNotifikasi([
        for (final o in orangTua)
          Notifikasi(
            id: '',
            idPenerima: o.id,
            jenis: JenisNotifikasi.jadwalBaru,
            idJadwal: id,
            judul: 'Jadwal Posyandu baru',
            pesan: '${j.kegiatan}, ${fPanjang(j.tanggal)} pukul ${j.jam} di ${j.lokasi}.',
            dibuatPada: now,
          ),
      ]);
    }
    return id;
  }

  Future<void> hapusJadwal(String id) => backend.hapusJadwal(id);

  /// Menyimpan artikel. Saat pertama terbit, orang tua diberi kabar.
  Future<String> simpanArtikel(Artikel a, {required bool terbitkan}) async {
    final lama = a.id.isEmpty ? null : artikelById(a.id);
    final kabari = terbitkan && !(lama?.terbit ?? false);
    final id = await backend.simpanArtikel(a.copyWith(
      terbit: terbitkan,
      tanggalTerbit: terbitkan ? (lama?.tanggalTerbit ?? sekarang) : null,
    ));
    if (kabari) {
      final now = sekarang;
      await backend.kirimNotifikasi([
        for (final o in orangTua)
          Notifikasi(
            id: '',
            idPenerima: o.id,
            jenis: JenisNotifikasi.artikelBaru,
            idArtikel: id,
            judul: 'Artikel baru dari bidan',
            pesan: a.judul,
            dibuatPada: now,
          ),
      ]);
    }
    return id;
  }

  Future<void> hapusArtikel(String id) => backend.hapusArtikel(id);

  final _sudahDihitung = <String>{};

  /// Orang tua membuka artikel: tambah hitungan baca sekali per sesi.
  Future<void> bacaArtikel(Artikel a) async {
    if (_saya?.peran != Peran.orangTua || !_sudahDihitung.add(a.id)) return;
    try {
      await backend.tambahDibaca(a.id);
    } catch (_) {}
  }

  Future<void> tandaiDibaca(Notifikasi n) async {
    if (n.sudahDibaca) return;
    await backend.tandaiDibaca(n.id);
  }

  Future<void> tandaiSemuaDibaca() async {
    for (final n in notifikasiSaya.where((n) => !n.sudahDibaca)) {
      await backend.tandaiDibaca(n.id);
    }
  }

  Future<AkunBaru> buatKader({required String nama, required String noHp}) =>
      backend.buatAkun(nama: nama, noHp: noHp, peran: Peran.kader);

  Future<void> setAktif(Pengguna p, bool aktif) => backend.ubahPengguna(p.copyWith(aktif: aktif));

  Future<void> ubahNama(Pengguna p, String nama) => backend.ubahPengguna(p.copyWith(nama: nama.trim()));

  Future<String> resetSandi(Pengguna p) => backend.resetSandi(p);

  Future<void> simpanTokenFcm(String token) async {
    final u = _saya;
    if (u == null || u.tokenFcm == token) return;
    await backend.simpanTokenFcm(u, token);
  }

  @override
  void dispose() {
    _langganan?.cancel();
    super.dispose();
  }
}

/// Menyediakan [AppState] untuk seluruh halaman.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
      : super(notifier: state);
}

/// Pintasan.
extension AppStateContext on BuildContext {
  AppState get app => AppState.of(this);
  AppState get appBaca => AppState.of(this, dengar: false);
}
