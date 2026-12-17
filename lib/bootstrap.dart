import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import 'data/app_state.dart';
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
  state.addListener(() => _daftarkanFcm(state));
  _daftarkanFcm(state);
  return state;
}

String? _uidTerdaftar;

/// Menyimpan token FCM pengguna agar Cloud Functions bisa mengirim
/// notifikasi walau aplikasi tertutup.
Future<void> _daftarkanFcm(AppState state) async {
  final u = state.saya;
  if (u == null) {
    _uidTerdaftar = null;
    return;
  }
  if (_uidTerdaftar == u.id || kIsWeb) return;
  _uidTerdaftar = u.id;
  try {
    final fcm = FirebaseMessaging.instance;
    await fcm.requestPermission();
    final token = await fcm.getToken();
    if (token != null) await state.simpanTokenFcm(token);
    fcm.onTokenRefresh.listen(state.simpanTokenFcm);
  } catch (e) {
    debugPrint('FCM tidak tersedia: $e');
  }
}
