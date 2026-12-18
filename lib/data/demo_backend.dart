import 'dart:async';

import '../core/gizi/status_gizi.dart';
import 'backend.dart';
import 'models.dart';
import 'tanggal.dart';

/// Data contoh di memori untuk mencoba aplikasi tanpa Firebase.
/// Semua tanggal dihitung dari tanggal hari ini di HP, jadi jadwal dan
/// riwayat selalu terlihat wajar kapan pun aplikasi dibuka.
class DemoBackend implements Backend {
  DemoBackend({DateTime Function()? jam}) : _jam = jam ?? DateTime.now {
    _isi();
  }

  final DateTime Function() _jam;

  /// Kata sandi semua akun contoh.
  static const sandiContoh = 'posytrace';

  static const hpKader = '081234567890';
  static const hpOrangTua = '081398765432';
  static const hpBidan = '081211112222';

  final _sandi = <String, String>{};
  late DataPosyandu _data;
  final _ctrl = StreamController<DataPosyandu>.broadcast();
  int _urut = 100;
  String? _masuk;

  String _id(String awalan) => '$awalan${_urut++}';

  @override
  bool get modeContoh => true;

  DataPosyandu get data => _data;

  void _ubah(DataPosyandu d) {
    _data = d;
    _ctrl.add(d);
  }

  void _isi() {
    final hariIni = tanggalSaja(_jam());
    const lokasi = 'Balai Dusun Krajan';
    final pengguna = <Pengguna>[
      Pengguna(id: 'k1', nama: 'Ibu Sari Wulandari', noHp: hpKader, peran: Peran.kader, terakhirMasuk: hariIni),
      const Pengguna(id: 'k2', nama: 'Ibu Wati Hartini', noHp: '081355667788', peran: Peran.kader),
      const Pengguna(id: 'k3', nama: 'Ibu Tini Susanti', noHp: '085233445566', peran: Peran.kader, aktif: false),
      Pengguna(id: 'b1', nama: 'Bidan Ratna Sari', noHp: hpBidan, peran: Peran.bidan, terakhirMasuk: hariIni),
      Pengguna(id: 'f1', nama: 'Ibu Dewi Lestari', noHp: hpOrangTua, peran: Peran.orangTua, terakhirMasuk: hariIni),
      Pengguna(id: 'f2', nama: 'Ibu Maya Kusuma', noHp: '081322334455', peran: Peran.orangTua, terakhirMasuk: hariIni),
      const Pengguna(id: 'f3', nama: 'Ibu Agnes Safitri', noHp: '085712345678', peran: Peran.orangTua, sandiSementara: true),
      Pengguna(id: 'f4', nama: 'Ibu Nia Puspita', noHp: '082145678901', peran: Peran.orangTua, terakhirMasuk: hariIni),
    ];
    for (final p in pengguna) {
      _sandi[p.noHp] = sandiContoh;
    }

    // [id, nama, jk, umur saat kunjungan terakhir, orang tua, BB, TB, LK, LiLA]
    final anak = [
      ['KJR-024', 'Aisyah Putri', 'P', 24, 'f1', [10.3, 10.6, 10.9, 11.2], [84.2, 85.1, 85.9, 86.5], [47.3, 47.6, 47.9, 48.2], [15.0, 15.1, 15.3, 15.4]],
      ['KJR-025', 'Bima Aditya', 'L', 30, 'f1', [12.3, 12.5, 12.8, 13.0], [88.9, 89.8, 90.6, 91.5], [48.7, 48.9, 49.0, 49.1], [15.7, 15.8, 15.9, 16.0]],
      ['KJR-031', 'Rizky Pratama', 'L', 24, 'f2', [9.2, 9.1, 9.0, 8.6], [79.6, 80.4, 81.2, 82.0], [46.6, 46.8, 47.0, 47.2], [13.2, 13.0, 12.8, 12.4]],
      ['KJR-032', 'Dimas Prasetyo', 'L', 26, 'f2', [10.1, 10.3, 10.5, 10.7], [82.6, 83.5, 84.4, 85.3], [47.4, 47.6, 47.8, 48.0], [14.5, 14.6, 14.6, 14.7]],
      ['KJR-040', 'Nadia Safitri', 'P', 20, 'f3', [8.4, 8.6, 8.8, 9.0], [76.2, 77.2, 78.1, 79.0], [45.0, 45.3, 45.6, 45.8], [14.4, 14.5, 14.6, 14.7]],
      ['KJR-018', 'Sinta Maharani', 'P', 28, 'f4', [14.0, 14.3, 14.6, 14.9], [89.5, 90.3, 91.0, 91.8], [48.2, 48.3, 48.4, 48.5], [17.2, 17.3, 17.5, 17.6]],
    ];

    const kegiatan = [
      'Penimbangan & PMT',
      'Penimbangan & imunisasi',
      'Penimbangan rutin',
      'Penimbangan & penyuluhan',
    ];
    final jadwal = <Jadwal>[
      for (var k = 4; k >= 1; k--)
        Jadwal(id: 'j$k', idKader: 'k1', tanggal: tambahBulan(hariIni, -k), jamMulai: '08.00', jamSelesai: '11.00', lokasi: lokasi, kegiatan: kegiatan[4 - k], pengingatTerkirim: true),
      Jadwal(id: 'j0', idKader: 'k1', tanggal: hariIni, jamMulai: '08.00', jamSelesai: '11.00', lokasi: lokasi, kegiatan: 'Penimbangan & imunisasi', pengingatTerkirim: true),
      Jadwal(id: 'jn1', idKader: 'k1', tanggal: tambahBulan(hariIni, 1), jamMulai: '08.00', jamSelesai: '11.00', lokasi: lokasi, kegiatan: 'Penimbangan & PMT'),
      Jadwal(id: 'jn2', idKader: 'k1', tanggal: tambahBulan(hariIni, 2), jamMulai: '08.00', jamSelesai: '11.00', lokasi: lokasi, kegiatan: 'Penimbangan rutin'),
    ];

    final balita = <Balita>[];
    final kunjungan = <Kunjungan>[];
    for (final a in anak) {
      final umur = a[3] as int;
      final lahir = tambahBulan(hariIni, -(umur + 1)).subtract(const Duration(days: 5));
      final b = Balita(id: a[0] as String, idOrangTua: a[4] as String, nama: a[1] as String, jenisKelamin: a[2] as String, tanggalLahir: lahir);
      balita.add(b);
      for (var i = 0; i < 4; i++) {
        final tgl = tambahBulan(hariIni, -(4 - i));
        kunjungan.add(buatKunjungan(
          id: '${b.id}v$i',
          balita: b,
          idKader: 'k1',
          idJadwal: 'j${4 - i}',
          tanggal: tgl,
          berat: (a[5] as List)[i] as double,
          tinggi: (a[6] as List)[i] as double,
          lingkarKepala: (a[7] as List)[i] as double,
          lingkarLengan: (a[8] as List)[i] as double,
        ));
      }
    }

    DateTime hari(int n) => hariIni.add(Duration(days: n));
    final artikel = <Artikel>[
      Artikel(id: 'a1', idBidan: 'b1', namaPenulis: 'Bidan Ratna Sari', judul: 'MP-ASI Kaya Protein untuk Cegah Stunting', kategori: 'Gizi', gambarSampul: 'asset:gizi-1', terbit: true, tanggalTerbit: hari(-54), dibuatPada: hari(-55), dibaca: 84,
          isi: 'Mulai usia 6 bulan, ASI saja tidak lagi mencukupi kebutuhan energi dan zat besi anak. MP-ASI yang tepat, terutama yang mengandung protein hewani, membantu mencegah stunting.\n\nSumber protein hewani yang mudah didapat: telur ayam, ikan lele, ikan kembung, ayam dan hati ayam.\n\nBerikan MP-ASI 2 sampai 3 kali sehari ditambah 1 sampai 2 kali makanan selingan, dengan tekstur yang naik bertahap sesuai usia anak.'),
      Artikel(id: 'a2', idBidan: 'b1', namaPenulis: 'Bidan Ratna Sari', judul: 'Menu PMT Lokal: Murah, Bergizi, Disukai Anak', kategori: 'PMT', gambarSampul: 'asset:pmt-2', terbit: true, tanggalTerbit: hari(-40), dibuatPada: hari(-41), dibaca: 51,
          isi: 'Bahan lokal seperti telur, ikan lele, tempe dan daun kelor adalah sumber gizi yang terjangkau dan mudah didapat di sekitar kita.\n\nContoh menu: bubur beras dengan hati ayam dan daun kelor, atau nasi lembek dengan pepes ikan kembung. Sajikan dalam porsi kecil tapi sering, 2 sampai 3 kali sehari.'),
      Artikel(id: 'a3', idBidan: 'b1', namaPenulis: 'Bidan Ratna Sari', judul: 'Jadwal Imunisasi Balita yang Perlu Diingat', kategori: 'Imunisasi', gambarSampul: 'asset:imunisasi-3', terbit: true, tanggalTerbit: hari(-25), dibuatPada: hari(-26), dibaca: 37,
          isi: 'Imunisasi dasar lengkap melindungi anak dari penyakit yang bisa dicegah. Catat tanggalnya agar tidak terlewat.\n\nBawa buku KIA setiap datang ke Posyandu agar kader dapat mencatat imunisasi yang sudah diterima.'),
      Artikel(id: 'a4', idBidan: 'b1', namaPenulis: 'Bidan Ratna Sari', judul: 'Stimulasi Anak Usia 2 Tahun di Rumah', kategori: 'Stimulasi', gambarSampul: 'asset:stimulasi-1', terbit: true, tanggalTerbit: hari(-3), dibuatPada: hari(-4), dibaca: 12,
          isi: 'Aktivitas sederhana sehari-hari membantu perkembangan gerak dan bahasa anak usia dua tahun.\n\nAjak anak menyusun balok, menyebut nama benda di rumah, bernyanyi sambil bertepuk tangan, dan membaca buku bergambar bersama setiap hari.'),
      Artikel(id: 'a5', idBidan: 'b1', namaPenulis: 'Bidan Ratna Sari', judul: 'Tanda Anak Perlu Dibawa ke Puskesmas', kategori: 'Gizi', gambarSampul: 'asset:gizi-3', dibuatPada: hari(-1),
          isi: 'Bawa anak ke Puskesmas bila berat badannya tidak naik dua kali berturut-turut, anak tampak sangat kurus, atau anak sulit makan dan minum.'),
    ];

    final rizky = kunjungan.lastWhere((k) => k.idBalita == 'KJR-031');
    final j0 = jadwal.firstWhere((j) => j.id == 'j0');
    final jn2 = jadwal.firstWhere((j) => j.id == 'jn2');
    final notifikasi = <Notifikasi>[
      Notifikasi(id: 'n1', idPenerima: 'b1', jenis: JenisNotifikasi.giziBuruk, idKunjungan: rizky.id, judul: 'Peringatan gizi buruk',
          pesan: 'Rizky Pratama (${rizky.umurBulan} bulan): hasil penimbangan ${fPendek(rizky.tanggal)} menunjukkan gizi buruk (BB/TB ${fZ(rizky.z.bbtb)}).',
          dibuatPada: rizky.tanggal.add(const Duration(hours: 9))),
      Notifikasi(id: 'n1o', idPenerima: 'f2', jenis: JenisNotifikasi.giziBuruk, idKunjungan: rizky.id, judul: 'Hasil penimbangan Rizky perlu perhatian',
          pesan: 'Berat badan Rizky sangat kurang dibanding tingginya. Bidan sudah diberi tahu. Silakan bicarakan dengan bidan atau kader.',
          dibuatPada: rizky.tanggal.add(const Duration(hours: 9))),
      Notifikasi(id: 'n2', idPenerima: 'f1', jenis: JenisNotifikasi.pengingatJadwal, idJadwal: 'j0', judul: 'Pengingat: Posyandu besok',
          pesan: '${j0.kegiatan}, ${fHari(j0.tanggal)} pukul ${j0.jam} di ${j0.lokasi}.', dibuatPada: hari(-1).add(const Duration(hours: 16))),
      Notifikasi(id: 'n3', idPenerima: 'f1', jenis: JenisNotifikasi.artikelBaru, idArtikel: 'a4', judul: 'Artikel baru dari bidan',
          pesan: 'Stimulasi Anak Usia 2 Tahun di Rumah', dibuatPada: hari(-3).add(const Duration(hours: 10))),
      Notifikasi(id: 'n4', idPenerima: 'f1', jenis: JenisNotifikasi.jadwalBaru, idJadwal: 'jn2', judul: 'Jadwal Posyandu baru',
          pesan: '${jn2.kegiatan}, ${fPanjang(jn2.tanggal)} pukul ${jn2.jam}.', sudahDibaca: true, dibuatPada: hari(-5).add(const Duration(hours: 13))),
    ];

    _data = DataPosyandu(
      pengguna: pengguna,
      balita: balita,
      kunjungan: kunjungan,
      jadwal: jadwal,
      artikel: artikel,
      notifikasi: notifikasi,
      pengaturan: const Pengaturan(puskesmas: 'Puskesmas Sukorejo'),
    );
  }

  Pengguna? _cari(String id) {
    for (final p in _data.pengguna) {
      if (p.id == id) return p;
    }
    return null;
  }

  @override
  Future<Pengguna?> sesiTersimpan() async => _masuk == null ? null : _cari(_masuk!);

  @override
  Future<Pengguna> masuk(String noHp, String sandi) async {
    final hp = normalisasiHp(noHp);
    final p = _data.pengguna.where((u) => u.noHp == hp).firstOrNull;
    if (p == null || _sandi[hp] != sandi) {
      throw const PesanGagal('Nomor HP atau kata sandi salah.');
    }
    if (!p.aktif) {
      throw const PesanGagal('Akun ini sedang dinonaktifkan bidan. Hubungi bidan Posyandu.');
    }
    _masuk = p.id;
    return p;
  }

  @override
  Future<void> keluar() async => _masuk = null;

  @override
  Future<void> gantiSandi(String sandiLama, String sandiBaru) async {
    final p = _cari(_masuk ?? '');
    if (p == null) throw const PesanGagal('Silakan masuk lagi.');
    if (_sandi[p.noHp] != sandiLama) {
      throw const PesanGagal('Kata sandi saat ini salah.');
    }
    _sandi[p.noHp] = sandiBaru;
    await ubahPengguna(p.copyWith(sandiSementara: false));
  }

  @override
  Stream<DataPosyandu> pantau(Pengguna u) {
    // Berlangganan perubahan dulu, baru kirim keadaan sekarang, agar
    // perubahan yang terjadi tepat setelah data pertama tidak hilang.
    StreamSubscription<DataPosyandu>? sub;
    // Aliran berhenti saat pendengar batal (onCancel), jadi tidak ditutup.
    // ignore: close_sinks
    late final StreamController<DataPosyandu> c;
    c = StreamController<DataPosyandu>(
      onListen: () {
        sub = _ctrl.stream.listen((d) => c.add(_saring(d, u)));
        c.add(_saring(_data, u));
      },
      onCancel: () => sub?.cancel(),
    );
    return c.stream;
  }

  /// Orang tua hanya melihat data anaknya sendiri, sama seperti aturan
  /// keamanan Firestore.
  DataPosyandu _saring(DataPosyandu d, Pengguna u) {
    final punyaSaya = d.notifikasi.where((n) => n.idPenerima == u.id).toList();
    if (u.peran != Peran.orangTua) return d.copyWith(notifikasi: punyaSaya);
    return d.copyWith(
      pengguna: d.pengguna.where((p) => p.id == u.id).toList(),
      balita: d.balita.where((b) => b.idOrangTua == u.id).toList(),
      kunjungan: d.kunjungan.where((k) => k.idOrangTua == u.id).toList(),
      artikel: d.artikel.where((a) => a.terbit).toList(),
      notifikasi: punyaSaya,
    );
  }

  @override
  Future<AkunBaru> buatAkun({required String nama, required String noHp, required Peran peran}) async {
    final hp = normalisasiHp(noHp);
    if (_data.pengguna.any((p) => p.noHp == hp)) {
      throw const PesanGagal('Nomor HP ini sudah terdaftar.');
    }
    final sandi = buatSandiSementara();
    final p = Pengguna(id: _id(peran == Peran.kader ? 'k' : 'f'), nama: nama.trim(), noHp: hp, peran: peran, sandiSementara: true, dibuatPada: _jam());
    _sandi[hp] = sandi;
    _ubah(_data.copyWith(pengguna: [..._data.pengguna, p]));
    return AkunBaru(p.id, sandi);
  }

  @override
  Future<String> resetSandi(Pengguna target) async {
    final sandi = buatSandiSementara();
    _sandi[target.noHp] = sandi;
    await ubahPengguna(target.copyWith(sandiSementara: true));
    return sandi;
  }

  @override
  Future<void> ubahPengguna(Pengguna p) async {
    _ubah(_data.copyWith(pengguna: [for (final u in _data.pengguna) u.id == p.id ? p : u]));
  }

  @override
  Future<void> catatMasuk(Pengguna p) => ubahPengguna(p.copyWith(terakhirMasuk: _jam()));

  List<T> _ganti<T>(List<T> daftar, T baru, String Function(T) id) {
    final ada = daftar.any((x) => id(x) == id(baru));
    return ada ? [for (final x in daftar) id(x) == id(baru) ? baru : x] : [...daftar, baru];
  }

  @override
  Future<String> simpanBalita(Balita b) async {
    final id = b.id.isEmpty ? _id('KJR-9') : b.id;
    final baru = Balita(id: id, idOrangTua: b.idOrangTua, nama: b.nama, jenisKelamin: b.jenisKelamin, tanggalLahir: b.tanggalLahir, dibuatPada: b.dibuatPada ?? _jam());
    _ubah(_data.copyWith(balita: _ganti(_data.balita, baru, (x) => x.id)));
    return id;
  }

  @override
  Future<String> simpanKunjungan(Kunjungan k) async {
    final id = k.id.isEmpty ? _id('v') : k.id;
    final baru = Kunjungan(id: id, idBalita: k.idBalita, idOrangTua: k.idOrangTua, idKader: k.idKader, idJadwal: k.idJadwal, tanggal: k.tanggal, umurBulan: k.umurBulan, berat: k.berat, tinggi: k.tinggi, lingkarKepala: k.lingkarKepala, lingkarLengan: k.lingkarLengan, z: k.z);
    _ubah(_data.copyWith(kunjungan: _ganti(_data.kunjungan, baru, (x) => x.id)));
    return id;
  }

  @override
  Future<String> simpanJadwal(Jadwal j) async {
    final id = j.id.isEmpty ? _id('j') : j.id;
    final baru = Jadwal(id: id, idKader: j.idKader, tanggal: j.tanggal, jamMulai: j.jamMulai, jamSelesai: j.jamSelesai, lokasi: j.lokasi, kegiatan: j.kegiatan, pengingatTerkirim: j.pengingatTerkirim);
    _ubah(_data.copyWith(jadwal: _ganti(_data.jadwal, baru, (x) => x.id)));
    return id;
  }

  @override
  Future<void> hapusJadwal(String id) async {
    _ubah(_data.copyWith(jadwal: _data.jadwal.where((j) => j.id != id).toList()));
  }

  @override
  Future<String> simpanArtikel(Artikel a) async {
    final id = a.id.isEmpty ? _id('a') : a.id;
    final baru = Artikel(id: id, idBidan: a.idBidan, namaPenulis: a.namaPenulis, judul: a.judul, kategori: a.kategori, isi: a.isi, gambarSampul: a.gambarSampul, terbit: a.terbit, dibuatPada: a.dibuatPada ?? _jam(), tanggalTerbit: a.tanggalTerbit, dibaca: a.dibaca);
    _ubah(_data.copyWith(artikel: _ganti(_data.artikel, baru, (x) => x.id)));
    return id;
  }

  @override
  Future<void> hapusArtikel(String id) async {
    _ubah(_data.copyWith(artikel: _data.artikel.where((a) => a.id != id).toList()));
  }

  @override
  Future<void> tambahDibaca(String idArtikel) async {
    _ubah(_data.copyWith(artikel: [
      for (final a in _data.artikel) a.id == idArtikel ? a.copyWith(dibaca: a.dibaca + 1) : a,
    ]));
  }

  @override
  Future<void> kirimNotifikasi(List<Notifikasi> daftar) async {
    final baru = [
      for (final n in daftar)
        Notifikasi(id: n.id.isEmpty ? _id('n') : n.id, idPenerima: n.idPenerima, jenis: n.jenis, idKunjungan: n.idKunjungan, idJadwal: n.idJadwal, idArtikel: n.idArtikel, judul: n.judul, pesan: n.pesan, dibuatPada: n.dibuatPada),
    ];
    final ada = _data.notifikasi.map((n) => n.id).toSet();
    _ubah(_data.copyWith(notifikasi: [..._data.notifikasi, ...baru.where((n) => !ada.contains(n.id))]));
  }

  @override
  Future<void> tandaiDibaca(String idNotifikasi) async {
    _ubah(_data.copyWith(notifikasi: [
      for (final n in _data.notifikasi) n.id == idNotifikasi ? n.dibaca() : n,
    ]));
  }
}

/// Membuat kunjungan lengkap dengan Z-score dan label.
Kunjungan buatKunjungan({
  String id = '',
  required Balita balita,
  required String idKader,
  String? idJadwal,
  required DateTime tanggal,
  required double berat,
  required double tinggi,
  double? lingkarKepala,
  double? lingkarLengan,
}) {
  final umur = balita.umurPada(tanggal);
  return Kunjungan(
    id: id,
    idBalita: balita.id,
    idOrangTua: balita.idOrangTua,
    idKader: idKader,
    idJadwal: idJadwal,
    tanggal: tanggalSaja(tanggal),
    umurBulan: umur,
    berat: berat,
    tinggi: tinggi,
    lingkarKepala: lingkarKepala,
    lingkarLengan: lingkarLengan,
    z: Who.hitung(jk: balita.jenisKelamin, umurBulan: umur, beratKg: berat, tinggiCm: tinggi),
  );
}
