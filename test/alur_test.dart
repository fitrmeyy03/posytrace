import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:posytrace_skripsi/core/gizi/status_gizi.dart';
import 'package:posytrace_skripsi/data/app_state.dart';
import 'package:posytrace_skripsi/data/backend.dart';
import 'package:posytrace_skripsi/data/demo_backend.dart';
import 'package:posytrace_skripsi/features/auth/presentation/pages/login_page.dart';
import 'package:posytrace_skripsi/features/kader/presentation/pages/kader_main_shell.dart';
import 'package:posytrace_skripsi/features/kader/presentation/pages/kader_schedule_page.dart';
import 'package:posytrace_skripsi/features/kader/presentation/pages/record_visit_page.dart';
import 'package:posytrace_skripsi/features/midwife/presentation/pages/manage_kader_page.dart';
import 'package:posytrace_skripsi/features/midwife/presentation/pages/midwife_main_shell.dart';
import 'package:posytrace_skripsi/features/parent/presentation/pages/main_shell.dart';
import 'package:posytrace_skripsi/features/shared/presentation/pages/notifications_page.dart';

import 'bantuan.dart';

void main() {
  group('Data dan aturan', () {
    test('Data contoh memakai Posyandu Kejora dan kode KJR', () async {
      final s = await siapkan(hp: DemoBackend.hpKader);
      expect(s.namaPosyandu, 'Posyandu Kejora');
      expect(s.semuaBalita.map((b) => b.kode), containsAll(['KJR-024', 'KJR-025', 'KJR-031', 'KJR-032', 'KJR-040', 'KJR-018']));
      expect(s.kodeBalitaBaru(), 'KJR-041');
    });

    test('Kata sandi salah ditolak dan akun nonaktif tidak bisa masuk', () async {
      final s = await siapkan();
      expect(() => s.masuk(DemoBackend.hpKader, 'salah123'), throwsA(isA<PesanGagal>()));
      expect(() => s.masuk('085233445566', DemoBackend.sandiContoh), throwsA(isA<PesanGagal>()));
    });

    test('Tambah keluarga membuat akun dengan kata sandi sementara dan kode balita berurutan', () async {
      final s = await siapkan(hp: DemoBackend.hpKader);
      final akun = await s.tambahKeluarga(
        namaOrangTua: 'Ibu Rina',
        noHp: '081200001111',
        balita: [
          Balita(id: '', idOrangTua: '', nama: 'Arka', jenisKelamin: 'L', tanggalLahir: DateTime(2025, 6, 1)),
          Balita(id: '', idOrangTua: '', nama: 'Kirana', jenisKelamin: 'P', tanggalLahir: DateTime(2024, 3, 1)),
        ],
      );
      expect(akun.sandiSementara.length, greaterThanOrEqualTo(6));
      await tunggu();
      final anak = s.balitaMilik(akun.id).map((b) => b.id).toList()..sort();
      expect(anak, ['KJR-041', 'KJR-042']);
      final ortu = s.pengguna(akun.id)!;
      expect(ortu.sandiSementara, isTrue);
      expect(ortu.sudahMasuk, isFalse);
    });

    test('Gizi buruk mengirim notifikasi ke bidan dan orang tua', () async {
      final s = await siapkan(hp: DemoBackend.hpKader);
      final aisyah = s.balitaById('KJR-024')!;
      final k = await s.catatKunjungan(balita: aisyah, tanggal: s.hariIni, berat: 7.8, tinggi: 86.5);
      expect(k.giziBuruk, isTrue);
      final n = semuaData(s).notifikasi.where((n) => n.idKunjungan == k.id && n.jenis == JenisNotifikasi.giziBuruk);
      expect(n.map((n) => n.idPenerima).toSet(), {'b1', 'f1'});
    });

    test('Kunjungan normal tidak mengirim peringatan, dan pencatatan ulang di hari yang sama mengganti', () async {
      final s = await siapkan(hp: DemoBackend.hpKader);
      final aisyah = s.balitaById('KJR-024')!;
      final sebelum = s.data.kunjungan.length;
      final k1 = await s.catatKunjungan(balita: aisyah, tanggal: s.hariIni, berat: 11.4, tinggi: 86.9);
      await tunggu();
      final k2 = await s.catatKunjungan(balita: aisyah, tanggal: s.hariIni, berat: 11.5, tinggi: 87.0);
      expect(k1.giziBuruk, isFalse);
      expect(k2.id, k1.id);
      await tunggu();
      expect(s.data.kunjungan.where((k) => k.idBalita == aisyah.id && samaHari(k.tanggal, s.hariIni)).length, 1);
      expect(s.data.kunjungan.length, lessThanOrEqualTo(sebelum + 1));
      expect(semuaData(s).notifikasi.where((n) => n.idKunjungan == k1.id), isEmpty);
    });

    test('Jadwal baru dan artikel terbit dikabarkan ke semua orang tua', () async {
      final kader = await siapkan(hp: DemoBackend.hpKader);
      final idJ = await kader.simpanJadwal(Jadwal(
        id: '', idKader: '', tanggal: DateTime(2027, 4, 10), jamMulai: '08.00', jamSelesai: '11.00',
        lokasi: 'Balai Dusun Krajan', kegiatan: 'Penimbangan rutin',
      ));
      expect(semuaData(kader).notifikasi.where((n) => n.idJadwal == idJ).length, kader.orangTua.length);

      final bidan = await siapkan(hp: DemoBackend.hpBidan);
      final idA = await bidan.simpanArtikel(
        Artikel(id: '', idBidan: 'b1', namaPenulis: 'Bidan Ratna Sari', judul: 'Camilan sehat', kategori: 'Gizi', isi: 'isi'),
        terbitkan: true,
      );
      expect(semuaData(bidan).notifikasi.where((n) => n.idArtikel == idA).length, bidan.orangTua.length);
      // Menyimpan ulang artikel yang sudah terbit tidak mengirim notifikasi lagi.
      await tunggu();
      await bidan.simpanArtikel(bidan.artikelById(idA)!.copyWith(judul: 'Camilan sehat anak'), terbitkan: true);
      expect(semuaData(bidan).notifikasi.where((n) => n.idArtikel == idA).length, bidan.orangTua.length);
    });

    test('Orang tua hanya melihat anaknya sendiri', () async {
      final s = await siapkan(hp: DemoBackend.hpOrangTua);
      expect(s.anakSaya.map((b) => b.id).toSet(), {'KJR-024', 'KJR-025'});
    });

    test('Status ringkas mengikuti label Permenkes', () {
      final z = Who.hitung(jk: 'P', umurBulan: 24, beratKg: 11.2, tinggiCm: 86.5);
      expect(z.label(Indikator.bbu).label, 'Berat badan normal');
      expect(z.label(Indikator.tbu).normal, isTrue);
    });
  });

  group('Layar', () {
    testWidgets('Login kader lewat form masuk ke beranda kader', (tester) async {
      layarHp(tester);
      final s = await siapkan();
      await tester.pumpWidget(bungkus(s, const LoginPage()));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(0), DemoBackend.hpKader);
      await tester.enterText(find.byType(TextField).at(1), DemoBackend.sandiContoh);
      await tester.tap(find.text('Masuk'));
      await tester.pumpAndSettle();
      expect(find.text('Halo, Ibu Sari'), findsOneWidget);
    });

    testWidgets('Login dengan nomor HP salah format ditolak', (tester) async {
      layarHp(tester);
      final s = await siapkan();
      await tester.pumpWidget(bungkus(s, const LoginPage()));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(0), '12345');
      await tester.tap(find.text('Masuk'));
      await tester.pumpAndSettle();
      expect(find.text('Nomor HP diawali 08, 10–14 digit'), findsOneWidget);
    });

    testWidgets('Orang tua dengan sandi sementara wajib mengganti sandi', (tester) async {
      layarHp(tester);
      final s = await siapkan();
      await tester.pumpWidget(bungkus(s, const LoginPage()));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(0), '085712345678');
      await tester.enterText(find.byType(TextField).at(1), DemoBackend.sandiContoh);
      await tester.tap(find.text('Masuk'));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsNWidgets(3));
    });

    testWidgets('Beranda orang tua: kartu anak dan perkembangan', (tester) async {
      layarHp(tester);
      final s = await siapkan(hp: DemoBackend.hpOrangTua);
      await tester.pumpWidget(bungkus(s, const MainShell()));
      await tester.pumpAndSettle();
      expect(find.textContaining('Aisyah'), findsWidgets);
      await tester.tap(find.textContaining('Lihat perkembangan').first);
      await tester.pumpAndSettle();
      expect(find.text('Perkembangan Anak'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    for (final (nama, hp, shell, tab) in [
      ('orang tua', DemoBackend.hpOrangTua, const MainShell() as Widget, ['Jadwal', 'Artikel', 'Profil']),
      ('kader', DemoBackend.hpKader, const KaderMainShell() as Widget, ['Orang Tua', 'Jadwal', 'Profil']),
      ('bidan', DemoBackend.hpBidan, const MidwifeMainShell() as Widget, ['Balita', 'Artikel', 'Profil']),
    ]) {
      testWidgets('Semua menu $nama tampil tanpa galat', (tester) async {
        layarHp(tester);
        final s = await siapkan(hp: hp);
        await tester.pumpWidget(bungkus(s, shell));
        await tester.pumpAndSettle();
        for (final t in tab) {
          await tester.tap(find.text(t).last);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: 'menu $t');
        }
      });
    }

    testWidgets('Kader mencatat kunjungan, Z-score muncul, lalu tersimpan', (tester) async {
      layarHp(tester);
      final s = await siapkan(hp: DemoBackend.hpKader);
      await tester.pumpWidget(bungkus(s, const RecordVisitPage(idBalita: 'KJR-024')));
      await tester.pumpAndSettle();
      expect(find.text('Belum ada data'), findsNWidgets(3));
      await tester.enterText(find.byType(TextField).at(0), '11,4');
      await tester.enterText(find.byType(TextField).at(1), '86,9');
      await tester.pump();
      expect(find.text('Belum ada data'), findsNothing);
      await tester.tap(find.text('Simpan Kunjungan'));
      await tester.pumpAndSettle();
      expect(find.text('Kunjungan tersimpan'), findsOneWidget);
    });

    testWidgets('Kader menambah jadwal', (tester) async {
      layarHp(tester);
      final s = await siapkan(hp: DemoBackend.hpKader);
      final sebelum = s.data.jadwal.length;
      await tester.pumpWidget(bungkus(s, const KaderSchedulePage()));
      await tester.pumpAndSettle();
      await tester.tap(find.text('+ Tambah'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pilih tanggal'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('28'));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Simpan jadwal'));
      await tester.pumpAndSettle();
      expect(s.data.jadwal.length, sebelum + 1);
    });

    testWidgets('Bidan membuat akun kader dan melihat kata sandi sementara', (tester) async {
      layarHp(tester);
      final s = await siapkan(hp: DemoBackend.hpBidan);
      await tester.pumpWidget(bungkus(s, const KaderFormPage()));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(0), 'Ibu Lina Marlina');
      await tester.enterText(find.byType(TextField).at(1), '081299998888');
      await tester.tap(find.text('Buat akun'));
      await tester.pumpAndSettle();
      expect(find.text('Akun kader dibuat'), findsOneWidget);
      expect(s.kader.any((k) => k.noHp == '081299998888' && k.sandiSementara), isTrue);
    });

    testWidgets('Notifikasi bisa ditandai dibaca', (tester) async {
      layarHp(tester);
      final s = await siapkan(hp: DemoBackend.hpOrangTua);
      await tester.pumpWidget(bungkus(s, const NotificationsPage()));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      if (s.notifikasiBaru > 0) {
        await tester.tap(find.text('Tandai dibaca'));
        await tester.pumpAndSettle();
        await tunggu();
        expect(s.notifikasiBaru, 0);
      }
    });
  });
}
