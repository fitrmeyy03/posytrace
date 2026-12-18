import 'package:flutter/material.dart';

/// Template sampul artikel bawaan aplikasi. Bidan memilih salah satu saat
/// menulis artikel; yang disimpan di Firestore hanya `asset:<id>`,
/// contoh `asset:gizi-2`, jadi tidak ada gambar yang diunggah.
class TemplateSampul {
  final String id;
  final String kategori;
  final String nama;

  /// Ilustrasi bergambar (PNG) untuk template pertama tiap topik.
  final String? gambar;
  final String? gambarKecil;

  /// Template yang digambar langsung oleh aplikasi.
  // ignore: library_private_types_in_public_api
  final _Gaya? gaya;

  const TemplateSampul._(this.id, this.kategori, this.nama, {this.gambar, this.gambarKecil, this.gaya});

  String get nilai => 'asset:$id';
}

enum _Tata { stiker, pita, maskot }

class _Gaya {
  final _Tata tata;
  final List<Color> latar;
  final Color aksen;
  final String slogan;
  final IconData utama;
  final List<IconData> ikon;
  const _Gaya(this.tata, this.latar, this.aksen, this.slogan, this.utama, this.ikon);
}

const _hijau = [Color(0xFF2F9E5B), Color(0xFF8FD6A5)];
const _kuning = [Color(0xFFF97316), Color(0xFFFCD34D)];
const _tosca = [Color(0xFF0E8F8A), Color(0xFF7DD3C7)];
const _ungu = [Color(0xFF7C5CDB), Color(0xFFF2A3C7)];

const daftarTemplateSampul = <TemplateSampul>[
  // Gizi
  TemplateSampul._(
    'gizi-1',
    'Gizi',
    'Ibu menyuapi anak',
    gambar: 'assets/images/banner/banner-gizi-1790x840.png',
    gambarKecil: 'assets/images/banner/artikel/artikel-gizi.png',
  ),
  TemplateSampul._(
    'gizi-2',
    'Gizi',
    'Isi Piringku',
    gaya: _Gaya(_Tata.stiker, _hijau, Color(0xFFF97316), 'Isi Piringku', Icons.rice_bowl, [
      Icons.egg,
      Icons.set_meal,
      Icons.eco,
      Icons.local_drink,
    ]),
  ),
  TemplateSampul._(
    'gizi-3',
    'Gizi',
    'Pantau tumbuh kembang',
    gaya: _Gaya(_Tata.pita, _hijau, Color(0xFFF97316), 'Pantau Tumbuh Kembang', Icons.monitor_weight, [
      Icons.straighten,
      Icons.child_care,
      Icons.favorite,
    ]),
  ),
  TemplateSampul._(
    'gizi-4',
    'Gizi',
    'Maskot gizi seimbang',
    gaya: _Gaya(_Tata.maskot, _hijau, Color(0xFFF97316), 'Gizi Seimbang', Icons.restaurant, [Icons.eco, Icons.egg, Icons.local_drink]),
  ),
  // PMT
  TemplateSampul._(
    'pmt-1',
    'PMT',
    'Menu PMT',
    gambar: 'assets/images/banner/banner-pmt-1790x840.png',
    gambarKecil: 'assets/images/banner/artikel/artikel-pmt.png',
  ),
  TemplateSampul._(
    'pmt-2',
    'PMT',
    'Menu lokal',
    gaya: _Gaya(_Tata.stiker, _kuning, Color(0xFF2F9E5B), 'Menu PMT Lokal', Icons.soup_kitchen, [
      Icons.egg_alt,
      Icons.set_meal,
      Icons.bakery_dining,
      Icons.eco,
    ]),
  ),
  TemplateSampul._(
    'pmt-3',
    'PMT',
    'Resep sehat',
    gaya: _Gaya(_Tata.pita, _kuning, Color(0xFF2F9E5B), 'Resep Sehat Anak', Icons.ramen_dining, [
      Icons.kitchen,
      Icons.restaurant_menu,
      Icons.local_dining,
    ]),
  ),
  TemplateSampul._(
    'pmt-4',
    'PMT',
    'Maskot makanan tambahan',
    gaya: _Gaya(_Tata.maskot, _kuning, Color(0xFF2F9E5B), 'Makanan Tambahan', Icons.rice_bowl, [
      Icons.egg_alt,
      Icons.soup_kitchen,
      Icons.bakery_dining,
    ]),
  ),
  // Imunisasi
  TemplateSampul._(
    'imunisasi-1',
    'Imunisasi',
    'Bidan dan ibu',
    gambar: 'assets/images/banner/banner-imunisasi.png',
    gambarKecil: 'assets/images/banner/banner-imunisasi.png',
  ),
  TemplateSampul._(
    'imunisasi-2',
    'Imunisasi',
    'Imunisasi lengkap',
    gaya: _Gaya(_Tata.stiker, _tosca, Color(0xFFF97316), 'Imunisasi Lengkap', Icons.vaccines, [
      Icons.health_and_safety,
      Icons.verified_user,
      Icons.child_care,
      Icons.favorite,
    ]),
  ),
  TemplateSampul._(
    'imunisasi-3',
    'Imunisasi',
    'Jadwal imunisasi',
    gaya: _Gaya(_Tata.pita, _tosca, Color(0xFFF97316), 'Jadwal Imunisasi', Icons.event_available, [
      Icons.vaccines,
      Icons.medical_services,
      Icons.child_friendly,
    ]),
  ),
  TemplateSampul._(
    'imunisasi-4',
    'Imunisasi',
    'Maskot lindungi si kecil',
    gaya: _Gaya(_Tata.maskot, _tosca, Color(0xFFF97316), 'Lindungi Si Kecil', Icons.health_and_safety, [
      Icons.vaccines,
      Icons.verified_user,
      Icons.favorite,
    ]),
  ),
  // Stimulasi
  TemplateSampul._(
    'stimulasi-1',
    'Stimulasi',
    'Bermain bersama',
    gambar: 'assets/images/banner/banner-stimulasi-1790x840.png',
    gambarKecil: 'assets/images/banner/artikel/artikel-stimulasi.png',
  ),
  TemplateSampul._(
    'stimulasi-2',
    'Stimulasi',
    'Ayo bermain',
    gaya: _Gaya(_Tata.stiker, _ungu, Color(0xFFF97316), 'Ayo Bermain', Icons.extension, [
      Icons.sports_soccer,
      Icons.palette,
      Icons.music_note,
      Icons.emoji_emotions,
    ]),
  ),
  TemplateSampul._(
    'stimulasi-3',
    'Stimulasi',
    'Stimulasi di rumah',
    gaya: _Gaya(_Tata.pita, _ungu, Color(0xFFF97316), 'Stimulasi di Rumah', Icons.menu_book, [
      Icons.record_voice_over,
      Icons.directions_run,
      Icons.extension,
    ]),
  ),
  TemplateSampul._(
    'stimulasi-4',
    'Stimulasi',
    'Maskot tumbuh cerdas',
    gaya: _Gaya(_Tata.maskot, _ungu, Color(0xFFF97316), 'Tumbuh Cerdas', Icons.lightbulb, [
      Icons.extension,
      Icons.palette,
      Icons.music_note,
    ]),
  ),
];

/// Template untuk satu topik, urut seperti di [daftarTemplateSampul].
List<TemplateSampul> templateUntuk(String kategori) {
  final l = daftarTemplateSampul.where((t) => t.kategori == kategori).toList();
  return l.isEmpty ? daftarTemplateSampul.where((t) => t.kategori == 'Gizi').toList() : l;
}

/// Nama aset lama di data contoh dan rilis sebelumnya.
const _idLama = {'artikel-gizi': 'gizi-1', 'artikel-pmt': 'pmt-1', 'artikel-stimulasi': 'stimulasi-1', 'artikel-imunisasi': 'imunisasi-1'};

/// Template dari nilai `gambar_sampul` (`asset:<id>`). Bila kosong atau
/// tidak dikenal, dipakai template pertama topik tersebut.
TemplateSampul templateSampul(String gambarSampul, String kategori) {
  if (gambarSampul.startsWith('asset:')) {
    var id = gambarSampul.substring(6);
    id = _idLama[id] ?? id;
    for (final t in daftarTemplateSampul) {
      if (t.id == id) return t;
    }
  }
  return templateUntuk(kategori).first;
}

/// Menggambar satu template sampul. [kecil] untuk gambar persegi kecil di
/// daftar artikel.
class GambarTemplateSampul extends StatelessWidget {
  final TemplateSampul template;
  final bool kecil;
  final BoxFit fit;
  const GambarTemplateSampul(this.template, {super.key, this.kecil = false, this.fit = BoxFit.cover});

  @override
  Widget build(BuildContext context) {
    final t = template;
    final g = t.gaya;
    if (g == null) {
      return Image.asset(
        kecil ? t.gambarKecil! : t.gambar!,
        fit: fit,
        cacheWidth: kecil ? 240 : 720,
        errorBuilder: (_, _, _) => const ColoredBox(color: Color(0xFFF8C48F)),
      );
    }
    if (kecil) return _Kecil(g);
    // Digambar di kanvas 448×210 (rasio banner 1790×840), lalu diskalakan.
    return ClipRect(
      child: FittedBox(
        fit: fit,
        clipBehavior: Clip.hardEdge,
        child: SizedBox(width: 448, height: 210, child: _Besar(g)),
      ),
    );
  }
}

BoxDecoration _latar(_Gaya g) => BoxDecoration(
  gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: g.latar),
);

class _Kecil extends StatelessWidget {
  final _Gaya g;
  const _Kecil(this.g);

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: _latar(g),
      child: LayoutBuilder(
        builder: (context, c) {
          final s = c.biggest.shortestSide.isFinite ? c.biggest.shortestSide : 56.0;
          return Stack(
            fit: StackFit.expand,
            children: [
              Positioned(right: -s * 0.2, top: -s * 0.2, child: _Bulat(s * 0.7, Colors.white.withValues(alpha: 0.16))),
              Positioned(left: -s * 0.15, bottom: -s * 0.25, child: _Bulat(s * 0.6, Colors.white.withValues(alpha: 0.12))),
              Center(child: _Stiker(g.utama, s * 0.62, g.latar.first)),
            ],
          );
        },
      ),
    );
  }
}

class _Besar extends StatelessWidget {
  final _Gaya g;
  const _Besar(this.g);

  @override
  Widget build(BuildContext context) {
    final putihTipis = Colors.white.withValues(alpha: 0.15);
    final slogan = Text(
      g.slogan,
      maxLines: 2,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 26,
        height: 1.1,
        fontWeight: FontWeight.w800,
        shadows: [Shadow(color: Color(0x33000000), offset: Offset(0, 1), blurRadius: 3)],
      ),
    );
    final garis = Container(
      width: 44,
      height: 6,
      decoration: BoxDecoration(color: g.aksen, borderRadius: BorderRadius.circular(3)),
    );

    final hiasan = <Widget>[
      Positioned(left: -40, top: -50, child: _Bulat(140, putihTipis)),
      Positioned(right: 120, bottom: -70, child: _Bulat(150, putihTipis)),
      Positioned(left: 150, bottom: 18, child: _Titik(putihTipis)),
    ];

    switch (g.tata) {
      case _Tata.stiker:
        return DecoratedBox(
          decoration: _latar(g),
          child: Stack(
            children: [
              ...hiasan,
              Positioned(
                left: 26,
                top: 0,
                bottom: 0,
                width: 190,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [slogan, const SizedBox(height: 12), garis],
                ),
              ),
              Positioned(right: 70, top: 38, child: _Stiker(g.utama, 112, g.latar.first)),
              for (final (i, (x, y, s)) in const [
                (250.0, 28.0, 52.0),
                (348.0, 10.0, 46.0),
                (380.0, 120.0, 56.0),
                (240.0, 128.0, 48.0),
              ].indexed)
                if (i < g.ikon.length) Positioned(left: x, top: y, child: _Stiker(g.ikon[i], s, i.isEven ? g.aksen : g.latar.first)),
            ],
          ),
        );
      case _Tata.pita:
        return DecoratedBox(
          decoration: _latar(g),
          child: Stack(
            children: [
              ...hiasan,
              Positioned.fill(child: CustomPaint(painter: _Pita(Colors.white.withValues(alpha: 0.18)))),
              Positioned(
                left: 26,
                bottom: 30,
                width: 200,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [garis, const SizedBox(height: 10), slogan]),
              ),
              Positioned(right: 40, top: 22, child: _Cincin(g.utama, 160, g.latar.first, g.aksen)),
              for (final (i, (x, y)) in const [(232.0, 22.0), (220.0, 92.0), (392.0, 148.0)].indexed)
                if (i < g.ikon.length) Positioned(left: x, top: y, child: _Stiker(g.ikon[i], 44, g.aksen)),
            ],
          ),
        );
      case _Tata.maskot:
        return DecoratedBox(
          decoration: _latar(g),
          child: Stack(
            children: [
              ...hiasan,
              Positioned(left: 26, top: 30, width: 230, child: slogan),
              Positioned(
                left: 26,
                bottom: 26,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.9), borderRadius: BorderRadius.circular(30)),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final (i, ikon) in [g.utama, ...g.ikon].indexed) ...[
                        if (i > 0) const SizedBox(width: 8),
                        Icon(ikon, size: 26, color: i.isEven ? g.latar.first : g.aksen),
                      ],
                    ],
                  ),
                ),
              ),
              Positioned(right: 18, bottom: -8, width: 170, height: 170, child: _Bulat(170, Colors.white.withValues(alpha: 0.22))),
              const Positioned(right: 14, bottom: 0, width: 176, height: 176, child: _Maskot()),
            ],
          ),
        );
    }
  }
}

class _Bulat extends StatelessWidget {
  final double ukuran;
  final Color warna;
  const _Bulat(this.ukuran, this.warna);

  @override
  Widget build(BuildContext context) => Container(
    width: ukuran,
    height: ukuran,
    decoration: BoxDecoration(color: warna, shape: BoxShape.circle),
  );
}

/// Lingkaran putih berisi ikon, seperti stiker.
class _Stiker extends StatelessWidget {
  final IconData ikon;
  final double ukuran;
  final Color warna;
  const _Stiker(this.ikon, this.ukuran, this.warna);

  @override
  Widget build(BuildContext context) => Container(
    width: ukuran,
    height: ukuran,
    decoration: BoxDecoration(
      color: Colors.white,
      shape: BoxShape.circle,
      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.12), blurRadius: ukuran * 0.12, offset: Offset(0, ukuran * 0.04))],
    ),
    child: Icon(ikon, size: ukuran * 0.56, color: warna),
  );
}

/// Ikon utama besar dengan cincin aksen.
class _Cincin extends StatelessWidget {
  final IconData ikon;
  final double ukuran;
  final Color warna;
  final Color aksen;
  const _Cincin(this.ikon, this.ukuran, this.warna, this.aksen);

  @override
  Widget build(BuildContext context) => Container(
    width: ukuran,
    height: ukuran,
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: aksen, width: 6),
    ),
    child: _Stiker(ikon, ukuran - 32, warna),
  );
}

class _Titik extends StatelessWidget {
  final Color warna;
  const _Titik(this.warna);

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 60,
    height: 24,
    child: Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var i = 0; i < 10; i++)
          Container(
            width: 4,
            height: 4,
            decoration: BoxDecoration(color: warna, shape: BoxShape.circle),
          ),
      ],
    ),
  );
}

class _Pita extends CustomPainter {
  final Color warna;
  _Pita(this.warna);

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = warna;
    for (var i = 0; i < 3; i++) {
      final x = size.width * 0.38 + i * 34;
      canvas.drawPath(
        Path()
          ..moveTo(x, 0)
          ..lineTo(x + 16, 0)
          ..lineTo(x + 16 - size.height * 0.45, size.height)
          ..lineTo(x - size.height * 0.45, size.height)
          ..close(),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(_Pita old) => old.warna != warna;
}

class _Maskot extends StatelessWidget {
  const _Maskot();

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      Image.asset('assets/maskot/splash-tangan.webp', fit: BoxFit.contain, cacheWidth: 360),
      Image.asset('assets/maskot/splash-badan.webp', fit: BoxFit.contain, cacheWidth: 360),
    ],
  );
}
