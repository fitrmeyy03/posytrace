import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import 'backend.dart';
import 'models.dart';

/// Wilayah Cloud Functions (Jakarta).
const wilayahFungsi = 'asia-southeast2';

/// Diisi saat aplikasi diarahkan ke Firebase Emulator.
String? _hostEmulator;

/// Mengarahkan Auth, Firestore dan Functions ke Firebase Emulator.
Future<void> pakaiEmulator(String host) async {
  _hostEmulator = host;
  await FirebaseAuth.instance.useAuthEmulator(host, 9099);
  FirebaseFirestore.instance.useFirestoreEmulator(host, 8080);
  FirebaseFunctions.instanceFor(region: wilayahFungsi).useFunctionsEmulator(host, 5001);
}

/// Akun masuk memakai Firebase Authentication email + kata sandi.
/// Pengguna cukup mengetik nomor HP; alamat email dibentuk otomatis dari
/// nomor itu dan tidak pernah dipakai untuk mengirim surel.
String emailDariHp(String hp) => '${normalisasiHp(hp)}@posytrace.local';

class FirebaseBackend implements Backend {
  FirebaseBackend({FirebaseAuth? auth, FirebaseFirestore? db, FirebaseFunctions? functions})
      : _auth = auth ?? FirebaseAuth.instance,
        _db = db ?? FirebaseFirestore.instance,
        _fn = functions ?? FirebaseFunctions.instanceFor(region: wilayahFungsi);

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;
  final FirebaseFunctions _fn;

  @override
  bool get modeContoh => false;

  CollectionReference<Map<String, dynamic>> get _pengguna => _db.collection('pengguna');

  Future<Pengguna> _bacaProfil(User user) async {
    final d = await _pengguna.doc(user.uid).get();
    if (!d.exists) {
      await _auth.signOut();
      throw const PesanGagal('Akun ini belum terdaftar di Posyandu. Hubungi kader atau bidan.');
    }
    final p = Pengguna.dariMap(d.id, d.data()!);
    if (!p.aktif) {
      await _auth.signOut();
      throw const PesanGagal('Akun ini sedang dinonaktifkan bidan. Hubungi bidan Posyandu.');
    }
    return p;
  }

  @override
  Future<Pengguna?> sesiTersimpan() async {
    final u = _auth.currentUser;
    if (u == null) return null;
    return _bacaProfil(u);
  }

  @override
  Future<Pengguna> masuk(String noHp, String sandi) async {
    try {
      final c = await _auth.signInWithEmailAndPassword(email: emailDariHp(noHp), password: sandi);
      return await _bacaProfil(c.user!);
    } on FirebaseAuthException catch (e) {
      throw PesanGagal(_pesanAuth(e));
    }
  }

  String _pesanAuth(FirebaseAuthException e) => switch (e.code) {
        'invalid-credential' || 'wrong-password' || 'user-not-found' || 'invalid-email' =>
          'Nomor HP atau kata sandi salah.',
        'user-disabled' => 'Akun ini sedang dinonaktifkan bidan. Hubungi bidan Posyandu.',
        'too-many-requests' => 'Terlalu banyak percobaan. Coba lagi beberapa menit lagi.',
        'network-request-failed' => 'Tidak ada koneksi internet. Periksa jaringan lalu coba lagi.',
        'email-already-in-use' => 'Nomor HP ini sudah terdaftar.',
        'weak-password' => 'Kata sandi terlalu pendek. Pakai minimal 6 karakter.',
        'requires-recent-login' => 'Silakan keluar lalu masuk lagi, kemudian ganti kata sandi.',
        _ => 'Terjadi kesalahan (${e.code}). Coba lagi.',
      };

  @override
  Future<void> keluar() => _auth.signOut();

  @override
  Future<void> gantiSandi(String sandiLama, String sandiBaru) async {
    final u = _auth.currentUser;
    if (u == null) throw const PesanGagal('Silakan masuk lagi.');
    try {
      await u.reauthenticateWithCredential(
          EmailAuthProvider.credential(email: u.email!, password: sandiLama));
      await u.updatePassword(sandiBaru);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'invalid-credential' || e.code == 'wrong-password') {
        throw const PesanGagal('Kata sandi saat ini salah.');
      }
      throw PesanGagal(_pesanAuth(e));
    }
    await _pengguna.doc(u.uid).update({'sandi_sementara': false});
  }

  @override
  Stream<DataPosyandu> pantau(Pengguna u) {
    final ortu = u.peran == Peran.orangTua;
    final ctrl = StreamController<DataPosyandu>();
    var data = const DataPosyandu();
    final siap = <String>{};
    const semua = {'pengguna', 'balita', 'kunjungan', 'jadwal', 'artikel', 'notifikasi', 'pengaturan'};
    final langganan = <StreamSubscription<dynamic>>[];

    void kirim(String bagian, DataPosyandu d) {
      data = d;
      siap.add(bagian);
      if (siap.length == semua.length) ctrl.add(data);
    }

    void dengar<T>(Query<Map<String, dynamic>> q, String bagian,
        T Function(String, Map<String, dynamic>) ubah, DataPosyandu Function(List<T>) pasang) {
      langganan.add(q.snapshots().listen(
            (s) => kirim(bagian, pasang([for (final d in s.docs) ubah(d.id, d.data())])),
            onError: ctrl.addError,
          ));
    }

    dengar<Pengguna>(
        ortu ? _pengguna.where(FieldPath.documentId, isEqualTo: u.id) : _pengguna,
        'pengguna', Pengguna.dariMap, (l) => data.copyWith(pengguna: l));
    final balita = _db.collection('balita');
    dengar<Balita>(ortu ? balita.where('id_orang_tua', isEqualTo: u.id) : balita, 'balita',
        Balita.dariMap, (l) => data.copyWith(balita: l));
    final kunjungan = _db.collection('kunjungan');
    dengar<Kunjungan>(ortu ? kunjungan.where('id_orang_tua', isEqualTo: u.id) : kunjungan,
        'kunjungan', Kunjungan.dariMap, (l) => data.copyWith(kunjungan: l));
    dengar<Jadwal>(_db.collection('jadwal'), 'jadwal', Jadwal.dariMap, (l) => data.copyWith(jadwal: l));
    final artikel = _db.collection('artikel');
    dengar<Artikel>(u.peran == Peran.bidan ? artikel : artikel.where('status', isEqualTo: 'terbit'),
        'artikel', Artikel.dariMap, (l) => data.copyWith(artikel: l));
    dengar<Notifikasi>(_db.collection('notifikasi').where('id_penerima', isEqualTo: u.id),
        'notifikasi', Notifikasi.dariMap, (l) => data.copyWith(notifikasi: l));
    langganan.add(_db.collection('pengaturan').doc('aplikasi').snapshots().listen(
          (d) => kirim('pengaturan', data.copyWith(pengaturan: Pengaturan.dariMap(d.data()))),
          onError: (_) => kirim('pengaturan', data),
        ));

    ctrl.onCancel = () async {
      for (final s in langganan) {
        await s.cancel();
      }
    };
    return ctrl.stream;
  }

  @override
  Future<AkunBaru> buatAkun({required String nama, required String noHp, required Peran peran}) async {
    final hp = normalisasiHp(noHp);
    final sandi = buatSandiSementara();
    // Akun dibuat lewat aplikasi Firebase kedua supaya kader atau bidan
    // yang sedang masuk tidak ikut keluar.
    final app = Firebase.apps.where((a) => a.name == 'pembuat-akun').firstOrNull ??
        await Firebase.initializeApp(name: 'pembuat-akun', options: Firebase.app().options);
    final auth2 = FirebaseAuth.instanceFor(app: app);
    if (_hostEmulator != null) await auth2.useAuthEmulator(_hostEmulator!, 9099);
    try {
      final c = await auth2.createUserWithEmailAndPassword(email: emailDariHp(hp), password: sandi);
      final uid = c.user!.uid;
      await _pengguna.doc(uid).set({
        'nama': nama.trim(),
        'no_hp': hp,
        'peran': peran.kode,
        'status_akun': 'aktif',
        'sandi_sementara': true,
        'token_fcm': null,
        'dibuat_pada': FieldValue.serverTimestamp(),
      });
      return AkunBaru(uid, sandi);
    } on FirebaseAuthException catch (e) {
      throw PesanGagal(_pesanAuth(e));
    } finally {
      await auth2.signOut();
    }
  }

  @override
  Future<String> resetSandi(Pengguna target) async {
    try {
      final r = await _fn.httpsCallable('resetSandi').call<Map<String, dynamic>>({'uid': target.id});
      return r.data['sandi'] as String;
    } on FirebaseFunctionsException catch (e) {
      if (e.code == 'not-found' || e.code == 'unavailable' || e.code == 'internal') {
        throw const PesanGagal(
            'Reset kata sandi butuh Cloud Functions yang belum dipasang. Hubungi pengelola aplikasi.');
      }
      throw PesanGagal(e.message ?? 'Reset kata sandi gagal.');
    }
  }

  @override
  Future<void> ubahPengguna(Pengguna p) => _pengguna.doc(p.id).update({
        'nama': p.nama,
        'status_akun': p.aktif ? 'aktif' : 'nonaktif',
      });

  @override
  Future<void> catatMasuk(Pengguna p) =>
      _pengguna.doc(p.id).update({'terakhir_masuk': FieldValue.serverTimestamp()});

  @override
  Future<void> simpanTokenFcm(Pengguna p, String token) =>
      _pengguna.doc(p.id).update({'token_fcm': token});

  Future<String> _simpan(String koleksi, String id, Map<String, dynamic> data) async {
    final c = _db.collection(koleksi);
    if (id.isEmpty) {
      final ref = await c.add({...data, 'dibuat_pada': FieldValue.serverTimestamp()});
      return ref.id;
    }
    await c.doc(id).set(data, SetOptions(merge: true));
    return id;
  }

  @override
  Future<String> simpanBalita(Balita b) async {
    // ID balita berbentuk "KJR-024" dan dibuat aplikasi, jadi waktu dibuat
    // diisi di sini untuk dokumen baru.
    if (b.id.isEmpty || b.dibuatPada != null) return _simpan('balita', b.id, b.toMap());
    await _db.collection('balita').doc(b.id).set({...b.toMap(), 'dibuat_pada': FieldValue.serverTimestamp()});
    return b.id;
  }

  @override
  Future<String> simpanKunjungan(Kunjungan k) => _simpan('kunjungan', k.id, k.toMap());

  @override
  Future<String> simpanJadwal(Jadwal j) => _simpan('jadwal', j.id, j.toMap());

  @override
  Future<void> hapusJadwal(String id) => _db.collection('jadwal').doc(id).delete();

  @override
  Future<String> simpanArtikel(Artikel a) {
    final m = a.toMap();
    if (a.terbit && a.tanggalTerbit != null) m['tanggal_terbit'] = Timestamp.fromDate(a.tanggalTerbit!);
    if (a.id.isNotEmpty) m.remove('dibaca');
    return _simpan('artikel', a.id, m);
  }

  @override
  Future<void> hapusArtikel(String id) => _db.collection('artikel').doc(id).delete();

  @override
  Future<void> tambahDibaca(String idArtikel) =>
      _db.collection('artikel').doc(idArtikel).update({'dibaca': FieldValue.increment(1)});

  @override
  Future<void> kirimNotifikasi(List<Notifikasi> daftar) async {
    final c = _db.collection('notifikasi');
    for (var i = 0; i < daftar.length; i += 400) {
      final batch = _db.batch();
      for (final n in daftar.skip(i).take(400)) {
        final ref = n.id.isEmpty ? c.doc() : c.doc(n.id);
        batch.set(ref, {...n.toMap(), 'dibuat_pada': FieldValue.serverTimestamp()});
      }
      await batch.commit();
    }
  }

  @override
  Future<void> tandaiDibaca(String idNotifikasi) =>
      _db.collection('notifikasi').doc(idNotifikasi).update({'sudah_dibaca': true});
}
