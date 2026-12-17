import '../core/gizi/status_gizi.dart';
import 'tanggal.dart';

/// Peran pengguna. Nilai [kode] sama dengan isi kolom `peran` di Firestore.
enum Peran {
  kader('kader', 'Kader Posyandu'),
  orangTua('orang_tua', 'Orang Tua'),
  bidan('bidan', 'Bidan');

  const Peran(this.kode, this.label);
  final String kode;
  final String label;

  static Peran dari(String? s) =>
      Peran.values.firstWhere((p) => p.kode == s, orElse: () => Peran.orangTua);
}

/// Dokumen `pengguna/{uid}`.
class Pengguna {
  final String id;
  final String nama;
  final String noHp;
  final Peran peran;
  final bool aktif;
  final bool sandiSementara;
  final String? tokenFcm;
  final DateTime? dibuatPada;

  /// Tambahan di luar kamus data: kapan terakhir masuk aplikasi.
  /// Kosong berarti akun belum pernah dipakai ("Belum masuk").
  final DateTime? terakhirMasuk;

  const Pengguna({
    required this.id,
    required this.nama,
    required this.noHp,
    required this.peran,
    this.aktif = true,
    this.sandiSementara = false,
    this.tokenFcm,
    this.dibuatPada,
    this.terakhirMasuk,
  });

  bool get sudahMasuk => terakhirMasuk != null;

  /// "Ibu Dewi Lestari" → "Ibu Dewi".
  String get namaPendek {
    final p = nama.trim().split(RegExp(r'\s+'));
    if (p.length <= 2) return nama.trim();
    const sapaan = {'ibu', 'bapak', 'bu', 'pak', 'bidan', 'bunda', 'ayah'};
    return sapaan.contains(p.first.toLowerCase()) ? '${p[0]} ${p[1]}' : p.first;
  }

  /// Huruf awal untuk avatar, tanpa sapaan.
  String get inisial {
    final p = nama.trim().split(RegExp(r'\s+'));
    const sapaan = {'ibu', 'bapak', 'bu', 'pak', 'bidan', 'bunda', 'ayah'};
    final n = p.length > 1 && sapaan.contains(p.first.toLowerCase()) ? p[1] : p.first;
    return n.isEmpty ? '?' : n[0].toUpperCase();
  }

  Pengguna copyWith({
    String? nama,
    String? noHp,
    bool? aktif,
    bool? sandiSementara,
    String? tokenFcm,
    DateTime? terakhirMasuk,
  }) =>
      Pengguna(
        id: id,
        nama: nama ?? this.nama,
        noHp: noHp ?? this.noHp,
        peran: peran,
        aktif: aktif ?? this.aktif,
        sandiSementara: sandiSementara ?? this.sandiSementara,
        tokenFcm: tokenFcm ?? this.tokenFcm,
        dibuatPada: dibuatPada,
        terakhirMasuk: terakhirMasuk ?? this.terakhirMasuk,
      );

  Map<String, dynamic> toMap() => {
        'nama': nama,
        'no_hp': noHp,
        'peran': peran.kode,
        'status_akun': aktif ? 'aktif' : 'nonaktif',
        'sandi_sementara': sandiSementara,
        'token_fcm': tokenFcm,
        if (terakhirMasuk != null) 'terakhir_masuk': terakhirMasuk,
      };

  factory Pengguna.dariMap(String id, Map<String, dynamic> m) => Pengguna(
        id: id,
        nama: (m['nama'] ?? '') as String,
        noHp: (m['no_hp'] ?? '') as String,
        peran: Peran.dari(m['peran'] as String?),
        aktif: m['status_akun'] != 'nonaktif',
        sandiSementara: m['sandi_sementara'] == true,
        tokenFcm: m['token_fcm'] as String?,
        dibuatPada: keWaktu(m['dibuat_pada']),
        terakhirMasuk: keWaktu(m['terakhir_masuk']),
      );
}

/// Dokumen `balita/{id}`.
class Balita {
  final String id;
  final String idOrangTua;
  final String nama;

  /// 'L' atau 'P'.
  final String jenisKelamin;
  final DateTime tanggalLahir;
  final DateTime? dibuatPada;

  const Balita({
    required this.id,
    required this.idOrangTua,
    required this.nama,
    required this.jenisKelamin,
    required this.tanggalLahir,
    this.dibuatPada,
  });

  bool get perempuan => jenisKelamin == 'P';
  String get jenisKelaminLabel => perempuan ? 'Perempuan' : 'Laki-laki';
  String get namaDepan => nama.trim().split(RegExp(r'\s+')).first;
  String get inisial => nama.trim().isEmpty ? '?' : nama.trim()[0].toUpperCase();

  /// Kode yang ditampilkan di detail balita. ID dokumen balita sudah
  /// berbentuk "KJR-024"; ID lama acak diringkas agar tetap terbaca.
  String get kode => id.startsWith('KJR-') ? id : 'KJR-${id.length > 4 ? id.substring(id.length - 4) : id}'.toUpperCase();

  int umurPada(DateTime t) => umurBulan(tanggalLahir, t);

  Map<String, dynamic> toMap() => {
        'id_orang_tua': idOrangTua,
        'nama': nama,
        'jenis_kelamin': jenisKelamin,
        'tanggal_lahir': keIso(tanggalLahir),
      };

  factory Balita.dariMap(String id, Map<String, dynamic> m) => Balita(
        id: id,
        idOrangTua: (m['id_orang_tua'] ?? '') as String,
        nama: (m['nama'] ?? '') as String,
        jenisKelamin: (m['jenis_kelamin'] ?? 'P') as String,
        tanggalLahir: dariIso(m['tanggal_lahir'] as String? ?? '2024-01-01'),
        dibuatPada: keWaktu(m['dibuat_pada']),
      );
}

/// Dokumen `kunjungan/{id}`: hasil satu penimbangan.
class Kunjungan {
  final String id;
  final String idBalita;

  /// Tambahan di luar kamus data, salinan balita.id_orang_tua.
  /// Dipakai aturan keamanan agar orang tua hanya membaca data anaknya.
  final String idOrangTua;
  final String idKader;
  final String? idJadwal;
  final DateTime tanggal;
  final int umurBulan;
  final double berat;
  final double tinggi;
  final double? lingkarKepala;
  final double? lingkarLengan;
  final ZScore z;

  const Kunjungan({
    required this.id,
    required this.idBalita,
    required this.idOrangTua,
    required this.idKader,
    this.idJadwal,
    required this.tanggal,
    required this.umurBulan,
    required this.berat,
    required this.tinggi,
    this.lingkarKepala,
    this.lingkarLengan,
    required this.z,
  });

  LabelGizi label(Indikator i) => z.label(i);

  /// Label terberat dari BB/TB, BB/U lalu TB/U.
  LabelGizi get terberat {
    LabelGizi? hasil;
    for (final i in const [Indikator.bbtb, Indikator.bbu, Indikator.tbu]) {
      final l = label(i);
      if (hasil == null || l.nada.rank > hasil.nada.rank) hasil = l;
    }
    return hasil!;
  }

  /// "Gizi baik" bila ketiga indikator normal, selain itu label terberat.
  LabelGizi get ringkas => terberat.normal
      ? const LabelGizi(Indikator.bbtb, 'Gizi baik', Nada.baik)
      : terberat;

  bool get perluPerhatian => terberat.nada.rank > 0;
  bool get giziBuruk => label(Indikator.bbtb).label == 'Gizi buruk';

  Map<String, dynamic> toMap() => {
        'id_balita': idBalita,
        'id_orang_tua': idOrangTua,
        'id_kader': idKader,
        'id_jadwal': idJadwal,
        'tanggal_ukur': keIso(tanggal),
        'umur_bulan': umurBulan,
        'berat_badan': berat,
        'tinggi_badan': tinggi,
        'lingkar_kepala': lingkarKepala,
        'lingkar_lengan': lingkarLengan,
        'zscore_bbu': _dua(z.bbu),
        'zscore_tbu': _dua(z.tbu),
        'zscore_bbtb': _dua(z.bbtb),
        'status_bbu': label(Indikator.bbu).label,
        'status_tbu': label(Indikator.tbu).label,
        'status_bbtb': label(Indikator.bbtb).label,
      };

  static double _dua(double v) => (v * 100).roundToDouble() / 100;

  factory Kunjungan.dariMap(String id, Map<String, dynamic> m) => Kunjungan(
        id: id,
        idBalita: (m['id_balita'] ?? '') as String,
        idOrangTua: (m['id_orang_tua'] ?? '') as String,
        idKader: (m['id_kader'] ?? '') as String,
        idJadwal: m['id_jadwal'] as String?,
        tanggal: dariIso(m['tanggal_ukur'] as String? ?? '2024-01-01'),
        umurBulan: (m['umur_bulan'] as num? ?? 0).toInt(),
        berat: (m['berat_badan'] as num? ?? 0).toDouble(),
        tinggi: (m['tinggi_badan'] as num? ?? 0).toDouble(),
        lingkarKepala: (m['lingkar_kepala'] as num?)?.toDouble(),
        lingkarLengan: (m['lingkar_lengan'] as num?)?.toDouble(),
        z: ZScore(
          bbu: (m['zscore_bbu'] as num? ?? 0).toDouble(),
          tbu: (m['zscore_tbu'] as num? ?? 0).toDouble(),
          bbtb: (m['zscore_bbtb'] as num? ?? 0).toDouble(),
        ),
      );
}

/// Status sebuah jadwal dibanding hari ini.
enum StatusJadwal { hariIni, akanDatang, selesai }

/// Dokumen `jadwal/{id}`.
class Jadwal {
  final String id;
  final String idKader;
  final DateTime tanggal;

  /// Format "08.00".
  final String jamMulai;
  final String jamSelesai;
  final String lokasi;
  final String kegiatan;
  final bool pengingatTerkirim;

  const Jadwal({
    required this.id,
    required this.idKader,
    required this.tanggal,
    required this.jamMulai,
    required this.jamSelesai,
    required this.lokasi,
    required this.kegiatan,
    this.pengingatTerkirim = false,
  });

  String get jam => '$jamMulai–$jamSelesai';

  StatusJadwal statusPada(DateTime hariIni) {
    final h = tanggalSaja(hariIni);
    if (samaHari(tanggal, h)) return StatusJadwal.hariIni;
    return tanggal.isAfter(h) ? StatusJadwal.akanDatang : StatusJadwal.selesai;
  }

  Jadwal copyWith({
    DateTime? tanggal,
    String? jamMulai,
    String? jamSelesai,
    String? lokasi,
    String? kegiatan,
  }) =>
      Jadwal(
        id: id,
        idKader: idKader,
        tanggal: tanggal ?? this.tanggal,
        jamMulai: jamMulai ?? this.jamMulai,
        jamSelesai: jamSelesai ?? this.jamSelesai,
        lokasi: lokasi ?? this.lokasi,
        kegiatan: kegiatan ?? this.kegiatan,
        pengingatTerkirim: false,
      );

  Map<String, dynamic> toMap() => {
        'id_kader': idKader,
        'tanggal': keIso(tanggal),
        'jam_mulai': jamMulai,
        'jam_selesai': jamSelesai,
        'lokasi': lokasi,
        'kegiatan': kegiatan,
        'pengingat_terkirim': pengingatTerkirim,
      };

  factory Jadwal.dariMap(String id, Map<String, dynamic> m) => Jadwal(
        id: id,
        idKader: (m['id_kader'] ?? '') as String,
        tanggal: dariIso(m['tanggal'] as String? ?? '2024-01-01'),
        jamMulai: (m['jam_mulai'] ?? '08.00') as String,
        jamSelesai: (m['jam_selesai'] ?? '11.00') as String,
        lokasi: (m['lokasi'] ?? '') as String,
        kegiatan: (m['kegiatan'] ?? '') as String,
        pengingatTerkirim: m['pengingat_terkirim'] == true,
      );
}

/// Kategori artikel. PMT ada di prototype dan Daftar revisi.
const kategoriArtikel = ['Gizi', 'PMT', 'Imunisasi', 'Stimulasi'];

/// Dokumen `artikel/{id}`.
class Artikel {
  final String id;
  final String idBidan;

  /// Tambahan: nama penulis disalin agar orang tua tidak perlu membaca
  /// dokumen pengguna bidan.
  final String namaPenulis;
  final String judul;
  final String kategori;
  final String isi;

  /// Kosong = sampul default sesuai kategori. Selain itu berisi gambar
  /// JPEG kecil dalam bentuk base64 (tanpa Cloud Storage).
  final String gambarSampul;
  final bool terbit;
  final DateTime? dibuatPada;
  final DateTime? tanggalTerbit;

  /// Tambahan: berapa kali dibaca orang tua.
  final int dibaca;

  const Artikel({
    required this.id,
    required this.idBidan,
    required this.namaPenulis,
    required this.judul,
    required this.kategori,
    required this.isi,
    this.gambarSampul = '',
    this.terbit = false,
    this.dibuatPada,
    this.tanggalTerbit,
    this.dibaca = 0,
  });

  /// Perkiraan lama baca, 180 kata per menit.
  int get menitBaca {
    final kata = isi.trim().split(RegExp(r'\s+')).where((s) => s.isNotEmpty).length;
    return (kata / 180).ceil().clamp(1, 60);
  }

  Artikel copyWith({
    String? judul,
    String? kategori,
    String? isi,
    String? gambarSampul,
    bool? terbit,
    DateTime? tanggalTerbit,
    int? dibaca,
  }) =>
      Artikel(
        id: id,
        idBidan: idBidan,
        namaPenulis: namaPenulis,
        judul: judul ?? this.judul,
        kategori: kategori ?? this.kategori,
        isi: isi ?? this.isi,
        gambarSampul: gambarSampul ?? this.gambarSampul,
        terbit: terbit ?? this.terbit,
        dibuatPada: dibuatPada,
        tanggalTerbit: tanggalTerbit ?? this.tanggalTerbit,
        dibaca: dibaca ?? this.dibaca,
      );

  Map<String, dynamic> toMap() => {
        'id_bidan': idBidan,
        'nama_penulis': namaPenulis,
        'judul': judul,
        'kategori': kategori,
        'isi': isi,
        'gambar_sampul': gambarSampul.isEmpty ? null : gambarSampul,
        'status': terbit ? 'terbit' : 'draf',
        'tanggal_terbit': tanggalTerbit,
        'dibaca': dibaca,
      };

  factory Artikel.dariMap(String id, Map<String, dynamic> m) => Artikel(
        id: id,
        idBidan: (m['id_bidan'] ?? '') as String,
        namaPenulis: (m['nama_penulis'] ?? 'Bidan') as String,
        judul: (m['judul'] ?? '') as String,
        kategori: (m['kategori'] ?? 'Gizi') as String,
        isi: (m['isi'] ?? '') as String,
        gambarSampul: (m['gambar_sampul'] ?? '') as String,
        terbit: m['status'] == 'terbit',
        dibuatPada: keWaktu(m['dibuat_pada']),
        tanggalTerbit: keWaktu(m['tanggal_terbit']),
        dibaca: (m['dibaca'] as num? ?? 0).toInt(),
      );
}

enum JenisNotifikasi {
  giziBuruk('gizi_buruk'),
  jadwalBaru('jadwal_baru'),
  pengingatJadwal('pengingat_jadwal'),
  artikelBaru('artikel_baru');

  const JenisNotifikasi(this.kode);
  final String kode;

  static JenisNotifikasi dari(String? s) => JenisNotifikasi.values
      .firstWhere((j) => j.kode == s, orElse: () => JenisNotifikasi.jadwalBaru);
}

/// Dokumen `notifikasi/{id}`.
class Notifikasi {
  final String id;
  final String idPenerima;
  final JenisNotifikasi jenis;
  final String? idKunjungan;
  final String? idJadwal;
  final String? idArtikel;
  final String judul;
  final String pesan;
  final bool sudahDibaca;
  final DateTime dibuatPada;

  const Notifikasi({
    required this.id,
    required this.idPenerima,
    required this.jenis,
    this.idKunjungan,
    this.idJadwal,
    this.idArtikel,
    required this.judul,
    required this.pesan,
    this.sudahDibaca = false,
    required this.dibuatPada,
  });

  Notifikasi dibaca() => Notifikasi(
        id: id,
        idPenerima: idPenerima,
        jenis: jenis,
        idKunjungan: idKunjungan,
        idJadwal: idJadwal,
        idArtikel: idArtikel,
        judul: judul,
        pesan: pesan,
        sudahDibaca: true,
        dibuatPada: dibuatPada,
      );

  Map<String, dynamic> toMap() => {
        'id_penerima': idPenerima,
        'jenis': jenis.kode,
        'id_kunjungan': idKunjungan,
        'id_jadwal': idJadwal,
        'id_artikel': idArtikel,
        'judul': judul,
        'pesan': pesan,
        'sudah_dibaca': sudahDibaca,
      };

  factory Notifikasi.dariMap(String id, Map<String, dynamic> m) => Notifikasi(
        id: id,
        idPenerima: (m['id_penerima'] ?? '') as String,
        jenis: JenisNotifikasi.dari(m['jenis'] as String?),
        idKunjungan: m['id_kunjungan'] as String?,
        idJadwal: m['id_jadwal'] as String?,
        idArtikel: m['id_artikel'] as String?,
        judul: (m['judul'] ?? '') as String,
        pesan: (m['pesan'] ?? '') as String,
        sudahDibaca: m['sudah_dibaca'] == true,
        dibuatPada: keWaktu(m['dibuat_pada']) ?? DateTime.now(),
      );
}

/// Dokumen `pengaturan/aplikasi`.
class Pengaturan {
  final String namaPosyandu;
  final String lokasiDefault;
  final String puskesmas;

  /// true bila Cloud Functions sudah dipasang (paket Blaze), sehingga
  /// push FCM, pengingat H-1 dari server dan reset kata sandi tersedia.
  final bool cloudFunctionsAktif;

  const Pengaturan({
    this.namaPosyandu = 'Posyandu Kejora',
    this.lokasiDefault = 'Balai Dusun Krajan',
    this.puskesmas = 'Puskesmas',
    this.cloudFunctionsAktif = false,
  });

  factory Pengaturan.dariMap(Map<String, dynamic>? m) => m == null
      ? const Pengaturan()
      : Pengaturan(
          namaPosyandu: (m['nama_posyandu'] ?? 'Posyandu Kejora') as String,
          lokasiDefault: (m['lokasi_default'] ?? 'Balai Dusun Krajan') as String,
          puskesmas: (m['puskesmas'] ?? 'Puskesmas') as String,
          cloudFunctionsAktif: m['cloud_functions_aktif'] == true,
        );
}
