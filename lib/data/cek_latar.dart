import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:workmanager/workmanager.dart';

import '../firebase_options.dart';
import 'models.dart';
import 'pengingat_hp.dart';
import 'tanggal.dart';

/// Nama tugas latar belakang. Di iOS nama ini juga harus ada di
/// BGTaskSchedulerPermittedIdentifiers (Info.plist) dan AppDelegate.
const namaCekLatar = 'posytrace.cekNotifikasi';

/// Paket Spark tidak punya server yang mengirim push. Sebagai gantinya HP
/// pengguna mengecek notifikasi baru sendiri kira-kira tiap 15 menit
/// (batas terkecil Android dan iOS), walau aplikasi tertutup.
Future<void> daftarkanCekLatar() async {
  if (kIsWeb) return;
  try {
    await Workmanager().initialize(cekLatarDispatcher);
    await Workmanager().registerPeriodicTask(
      namaCekLatar,
      namaCekLatar,
      frequency: const Duration(minutes: 15),
      constraints: Constraints(networkType: NetworkType.connected),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
    );
  } catch (e) {
    debugPrint('Pengecekan latar belakang tidak tersedia: $e');
  }
}

@pragma('vm:entry-point')
void cekLatarDispatcher() {
  Workmanager().executeTask((tugas, data) async {
    try {
      await cekNotifikasiSekali();
    } catch (e) {
      debugPrint('Pengecekan latar belakang gagal: $e');
    }
    // Selalu selesai, pengecekan berikutnya tetap berjalan sesuai jadwal.
    return true;
  });
}

/// Satu kali pengecekan: notifikasi yang belum dibaca untuk pengguna yang
/// sedang masuk di HP ini ditampilkan, dan bagi orang tua pengingat
/// jadwal H-1 pukul 16.00 dijadwalkan ulang.
Future<void> cekNotifikasiSekali() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (Firebase.apps.isEmpty) {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  }
  final user = await FirebaseAuth.instance.authStateChanges().first;
  if (user == null) return;

  final pengingat = PengingatHp();
  await pengingat.siapkan(mintaIzin: false);

  final db = FirebaseFirestore.instance;
  final profil = await db.collection('pengguna').doc(user.uid).get();
  if (!profil.exists) return;
  final saya = Pengguna.dariMap(profil.id, profil.data()!);
  if (!saya.aktif) return;

  // Notifikasi lebih dari 2 hari yang lalu tidak dimunculkan lagi.
  final batas = DateTime.now().subtract(const Duration(days: 2));
  final snap = await db.collection('notifikasi').where('id_penerima', isEqualTo: user.uid).get();
  final baru = [
    for (final d in snap.docs) Notifikasi.dariMap(d.id, d.data()),
  ].where((n) => !n.sudahDibaca && n.dibuatPada.isAfter(batas)).toList()
    ..sort((a, b) => a.dibuatPada.compareTo(b.dibuatPada));
  await pengingat.tampilkanBaru(baru);

  if (saya.peran == Peran.orangTua) {
    final hariIni = tanggalSaja(DateTime.now());
    final jadwal = await db.collection('jadwal').get();
    final mendatang = [
      for (final d in jadwal.docs) Jadwal.dariMap(d.id, d.data()),
    ].where((j) => !j.tanggal.isBefore(hariIni)).toList();
    await pengingat.aturPengingatJadwal(mendatang);
  }
}
