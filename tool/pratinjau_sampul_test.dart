// Membuat gambar pratinjau semua template sampul artikel.
// Jalankan: flutter test tool/pratinjau_sampul_test.dart
// Hasil: build/pratinjau-sampul.png
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:posytrace_skripsi/core/widgets/sampul_template.dart';
import 'package:posytrace_skripsi/data/models.dart';

Future<void> _muatFont(String keluarga, List<String> berkas) async {
  final l = FontLoader(keluarga);
  for (final b in berkas) {
    final bytes = File(b).readAsBytesSync();
    l.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await l.load();
}

void main() {
  testWidgets('pratinjau sampul', (tester) async {
    final fl = '${Platform.environment['FLUTTER_ROOT'] ?? '/opt/sdk/flutter'}/bin/cache/artifacts/material_fonts';
    await tester.runAsync(() async {
      await _muatFont('RobotoPratinjau', [
        '$fl/Roboto-Regular.ttf',
        '$fl/Roboto-Medium.ttf',
        '$fl/Roboto-Bold.ttf',
        '$fl/Roboto-Black.ttf',
      ]);
      await _muatFont('MaterialIcons', ['$fl/MaterialIcons-Regular.otf']);
    });

    const lebar = 4 * 448.0 + 6 * 24;
    const tinggiBaris = 210.0 + 34 + 24;
    const tinggi = 70 + 4 * tinggiBaris + 200;
    tester.view.physicalSize = const Size(lebar, tinggi);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final kunci = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(fontFamily: 'RobotoPratinjau'),
        home: RepaintBoundary(
          key: kunci,
          child: DefaultTextStyle(
            style: const TextStyle(fontFamily: 'RobotoPratinjau', decoration: TextDecoration.none),
            child: Container(
              color: const Color(0xFFFFFEFC),
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Template sampul artikel PosyTrace (4 per topik)',
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: Color(0xFF28231F)),
                  ),
                  const SizedBox(height: 20),
                  for (final k in kategoriArtikel)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 24),
                      child: Row(
                        children: [
                          for (final t in templateUntuk(k)) ...[
                            SizedBox(
                              width: 448,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(14),
                                    child: SizedBox(width: 448, height: 210, child: GambarTemplateSampul(t)),
                                  ),
                                  const SizedBox(height: 8),
                                  Text('$k · ${t.nama}', style: const TextStyle(fontSize: 18, color: Color(0xFF776C61))),
                                ],
                              ),
                            ),
                            const SizedBox(width: 24),
                          ],
                        ],
                      ),
                    ),
                  const Text('Gambar kecil di daftar artikel:', style: TextStyle(fontSize: 18, color: Color(0xFF776C61))),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    children: [
                      for (final t in daftarTemplateSampul)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: SizedBox(width: 96, height: 96, child: GambarTemplateSampul(t, kecil: true)),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    // Gambar aset perlu dibaca sungguhan sebelum difoto.
    await tester.runAsync(() async {
      final ctx = tester.element(find.byKey(kunci));
      final aset = <String>{
        for (final t in daftarTemplateSampul) ...[?t.gambar, ?t.gambarKecil],
        'assets/maskot/splash-badan.webp',
        'assets/maskot/splash-tangan.webp',
      };
      for (final a in aset) {
        await precacheImage(AssetImage(a), ctx);
      }
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      for (final e in find.byType(Image).evaluate()) {
        final img = e.widget as Image;
        await precacheImage(img.image, e);
      }
    });
    await tester.pump();

    await tester.runAsync(() async {
      final rb = kunci.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final gambar = await rb.toImage(pixelRatio: 1);
      final png = await gambar.toByteData(format: ui.ImageByteFormat.png);
      Directory('build').createSync(recursive: true);
      File('build/pratinjau-sampul.png').writeAsBytesSync(png!.buffer.asUint8List());
    });
  });
}
