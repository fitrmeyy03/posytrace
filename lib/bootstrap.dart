import 'package:firebase_core/firebase_core.dart';

import 'data/app_state.dart';
import 'data/cek_latar.dart';
import 'data/demo_backend.dart';
import 'data/firebase_backend.dart';
import 'data/pengingat_hp.dart';
import 'firebase_options.dart';

/// Paksa mode contoh: `flutter run --dart-define=MODE_CONTOH=true`.
const _paksaContoh = bool.fromEnvironment('MODE_CONTOH');

/// Uji dengan Firebase Emulator di komputer sendiri, contoh untuk emulator
/// Android: `flutter run --dart-define=EMULATOR_HOST=10.0.2.2`.
const _hostEmulator = String.fromEnvironment('EMULATOR_HOST');

/// Menyiapkan Firebase bila sudah dikonfigurasi. Bila belum, aplikasi
/// memakai data contoh supaya tetap bisa dicoba.
Future<AppState> siapkanAplikasi() async {
  final pengingat = PengingatHp();
  await pengingat.siapkan();

  FirebaseOptions? opsi;
  if (_hostEmulator.isNotEmpty) {
    opsi = const FirebaseOptions(
      apiKey: 'demo-key',
      appId: '1:1234567890:android:0000000000000000',
      messagingSenderId: '1234567890',
      projectId: 'demo-posytrace',
    );
  } else if (!_paksaContoh) {
    try {
      opsi = DefaultFirebaseOptions.currentPlatform;
    } catch (_) {
      opsi = null;
    }
  }

  if (opsi == null) {
    final state = AppState(DemoBackend(), pengingat: pengingat);
    return state;
  }

  await Firebase.initializeApp(options: opsi);
  if (_hostEmulator.isNotEmpty) {
    await pakaiEmulator(_hostEmulator);
    final state = AppState(FirebaseBackend(), pengingat: pengingat);
    await state.pulihkanSesi();
    return state;
  }
  final state = AppState(FirebaseBackend(), pengingat: pengingat);
  await state.pulihkanSesi();
  // Tanpa Cloud Functions: HP mengecek notifikasi baru sendiri di latar
  // belakang, kira-kira tiap 15 menit.
  await daftarkanCekLatar();
  return state;
}
