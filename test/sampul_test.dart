import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:posytrace_skripsi/core/widgets/sampul_template.dart';
import 'package:posytrace_skripsi/data/app_state.dart';
import 'package:posytrace_skripsi/data/demo_backend.dart';
import 'package:posytrace_skripsi/features/midwife/presentation/pages/add_article_page.dart';

import 'bantuan.dart';

void main() {
  group('Template sampul', () {
    test('Setiap topik punya 4 sampul dan id-nya unik', () {
      for (final k in kategoriArtikel) {
        expect(templateUntuk(k).length, 4, reason: k);
        expect(templateUntuk(k).every((t) => t.kategori == k), isTrue);
      }
      final id = daftarTemplateSampul.map((t) => t.id).toList();
      expect(id.toSet().length, id.length);
      expect(id.every((i) => RegExp(r'^[a-z0-9-]{1,40}$').hasMatch(i)), isTrue, reason: 'harus cocok aturan Firestore');
    });

    test('Nilai lama, kosong, atau tidak dikenal tetap punya sampul', () {
      expect(templateSampul('asset:artikel-pmt', 'PMT').id, 'pmt-1');
      expect(templateSampul('asset:stimulasi-3', 'Stimulasi').id, 'stimulasi-3');
      expect(templateSampul('', 'Imunisasi').id, 'imunisasi-1');
      expect(templateSampul('asset:tidak-ada', 'Gizi').id, 'gizi-1');
    });
  });

  testWidgets('Bidan memilih sampul bawaan sesuai topik saat menulis artikel', (tester) async {
    layarHp(tester);
    final s = await siapkan(hp: DemoBackend.hpBidan);
    await tester.pumpWidget(bungkus(s, const AddArticlePage()));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextField, 'Judul yang jelas dan singkat'), 'Imunisasi dasar lengkap untuk bayi');
    expect(find.text('Sampul Artikel'), findsOneWidget);
    expect(find.byKey(const Key('sampul-gizi-2')), findsOneWidget);
    expect(find.text('Pilih gambar'), findsNothing);

    // Ganti topik: pilihan sampul ikut berganti.
    await tester.tap(find.text('Imunisasi'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sampul-gizi-2')), findsNothing);
    await tester.ensureVisible(find.byKey(const Key('sampul-imunisasi-2')));
    await tester.tap(find.byKey(const Key('sampul-imunisasi-2')));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Simpan Draf'));
    await tester.tap(find.text('Simpan Draf'));
    await tester.pumpAndSettle();
    await tunggu();

    final a = semuaData(s).artikel.firstWhere((a) => a.judul == 'Imunisasi dasar lengkap untuk bayi');
    expect(a.kategori, 'Imunisasi');
    expect(a.gambarSampul, 'asset:imunisasi-2');
  });
}
