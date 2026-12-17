import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:posytrace_skripsi/data/app_state.dart';
import 'package:posytrace_skripsi/data/backend.dart';
import 'package:posytrace_skripsi/data/demo_backend.dart';
import 'package:posytrace_skripsi/features/auth/presentation/pages/login_page.dart';
import 'package:posytrace_skripsi/features/kader/presentation/pages/kader_main_shell.dart';
import 'package:posytrace_skripsi/features/midwife/presentation/pages/midwife_main_shell.dart';
import 'package:posytrace_skripsi/features/parent/presentation/pages/main_shell.dart';
import 'package:posytrace_skripsi/features/shared/presentation/pages/change_password_page.dart';

/// Jam tetap agar tes tidak bergantung tanggal hari ini.
DateTime jamTes() => DateTime(2026, 12, 17, 9);

Future<AppState> siapkan({String? hp}) async {
  final s = AppState(DemoBackend(jam: jamTes), jam: jamTes);
  if (hp != null) await s.masuk(hp, DemoBackend.sandiContoh);
  await tunggu();
  return s;
}

/// Memberi kesempatan aliran data contoh terkirim ke AppState.
Future<void> tunggu() async {
  for (var i = 0; i < 30; i++) {
    await Future<void>.microtask(() {});
  }
}

/// Semua data di backend contoh, tanpa saringan per pengguna.
DataPosyandu semuaData(AppState s) => (s.backend as DemoBackend).data;

Widget bungkus(AppState s, Widget home) => AppScope(
      state: s,
      child: MaterialApp(
        home: home,
        routes: {
          '/login': (_) => const LoginPage(),
          '/ganti-sandi-wajib': (_) => const ChangePasswordPage(wajib: true),
          '/home': (_) => const MainShell(),
          '/kader-home': (_) => const KaderMainShell(),
          '/midwife-home': (_) => const MidwifeMainShell(),
        },
      ),
    );

/// Layar setinggi HP agar daftar panjang ikut tergambar.
void layarHp(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.6;
  addTearDown(tester.view.reset);
}
