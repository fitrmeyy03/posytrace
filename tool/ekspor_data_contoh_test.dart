// Mengekspor data "Mode contoh" ke functions/alat/data_contoh.json supaya
// Firebase Emulator memakai data yang sama dengan aplikasi.
//
// Jalankan: flutter test tool/ekspor_data_contoh_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:posytrace_skripsi/data/demo_backend.dart';

void main() {
  test('ekspor data contoh', () {
    final d = DemoBackend(jam: () => DateTime(2026, 12, 17, 9)).data;
    Object? json(Object? v) {
      if (v is DateTime) return {'__waktu': v.toIso8601String()};
      if (v is Map) return {for (final e in v.entries) e.key as String: json(e.value)};
      if (v is List) return [for (final x in v) json(x)];
      return v;
    }

    Map<String, dynamic> dok(String id, Map<String, dynamic> m, DateTime? dibuat) =>
        {'id': id, 'data': json({...m, if (dibuat != null) 'dibuat_pada': dibuat})};

    final keluaran = {
      'sandi_semua_akun': DemoBackend.sandiContoh,
      'pengaturan': {
        'nama_posyandu': d.pengaturan.namaPosyandu,
        'lokasi_default': d.pengaturan.lokasiDefault,
        'puskesmas': d.pengaturan.puskesmas,
        'cloud_functions_aktif': false,
      },
      'pengguna': [for (final p in d.pengguna) dok(p.id, p.toMap(), p.dibuatPada)],
      'balita': [for (final b in d.balita) dok(b.id, b.toMap(), b.dibuatPada)],
      'kunjungan': [for (final k in d.kunjungan) dok(k.id, k.toMap(), null)],
      'jadwal': [for (final j in d.jadwal) dok(j.id, j.toMap(), null)],
      'artikel': [for (final a in d.artikel) dok(a.id, a.toMap(), a.dibuatPada)],
      'notifikasi': [for (final n in d.notifikasi) dok(n.id, n.toMap(), n.dibuatPada)],
    };
    final f = File('functions/alat/data_contoh.json')..createSync(recursive: true);
    f.writeAsStringSync(const JsonEncoder.withIndent('  ').convert(keluaran));
  });
}
