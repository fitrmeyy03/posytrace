import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../data/tanggal.dart';
import '../constants/app_colors.dart';
import '../gizi/status_gizi.dart';
import '../gizi/who_tables.dart';
import '../theme/app_theme.dart';

/// Grafik garis dengan garis bantu mendatar dan tegak (permintaan orang
/// tua: garis seperti 📈, bukan kotak-kotak) dan area normal WHO.
class GrafikGaris extends StatelessWidget {
  final List<double> xs;
  final List<double> ys;
  final String Function(double x) labelX;

  /// Area normal: tiap titik [x, bawah, atas].
  final List<List<double>>? area;
  final String? judulX;
  final double pad;
  final double tinggi;
  final bool kecil;
  final String semantik;

  const GrafikGaris({
    super.key,
    required this.xs,
    required this.ys,
    required this.labelX,
    this.area,
    this.judulX,
    this.pad = 0.5,
    this.tinggi = 250,
    this.kecil = false,
    required this.semantik,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semantik,
      image: true,
      child: SizedBox(
        height: tinggi,
        width: double.infinity,
        child: CustomPaint(
          painter: _PelukisGaris(this),
        ),
      ),
    );
  }
}

double _langkahRapi(double rentang, int target) {
  final kasar = rentang / target;
  final pangkat = math.pow(10, (math.log(kasar) / math.ln10).floor()).toDouble();
  final n = kasar / pangkat;
  final rapi = n < 1.5 ? 1 : n < 3 ? 2 : n < 7 ? 5 : 10;
  return rapi * pangkat;
}

String _labelTick(double v, double langkah) =>
    langkah < 1 ? n1(v) : v.round().toString();

class _PelukisGaris extends CustomPainter {
  final GrafikGaris g;
  _PelukisGaris(this.g);

  void _teks(Canvas c, String s, Offset at,
      {double size = 10.5, Color color = const Color(0xFF5F554C), TextAlign align = TextAlign.center, FontWeight? weight, bool outline = false}) {
    final style = TextStyle(fontSize: size, color: color, fontWeight: weight, fontFamily: AppText.caption.fontFamily);
    final tp = TextPainter(text: TextSpan(text: s, style: style), textDirection: TextDirection.ltr)..layout();
    final dx = switch (align) {
      TextAlign.center => at.dx - tp.width / 2,
      TextAlign.right => at.dx - tp.width,
      _ => at.dx,
    };
    if (outline) {
      final tpo = TextPainter(
        text: TextSpan(
          text: s,
          style: style.copyWith(
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3
              ..color = Colors.white,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tpo.paint(c, Offset(dx, at.dy));
    }
    tp.paint(c, Offset(dx, at.dy));
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (g.xs.isEmpty) return;
    final w = size.width, h = size.height;
    const l = 40.0, r = 14.0, t = 16.0;
    final b = g.judulX != null ? 46.0 : 28.0;
    var x0 = g.xs.reduce(math.min) - g.pad;
    var x1 = g.xs.reduce(math.max) + g.pad;
    if (x1 - x0 < 1e-6) x1 = x0 + 1;
    final semuaY = [...g.ys, ...?g.area?.expand((p) => [p[1], p[2]])];
    var y0 = semuaY.reduce(math.min), y1 = semuaY.reduce(math.max);
    if (y1 - y0 < 0.5) {
      y0 -= 0.5;
      y1 += 0.5;
    }
    y1 += (y1 - y0) * 0.12;
    final st = _langkahRapi(y1 - y0, g.kecil ? 3 : 7);
    y0 = (y0 / st).floor() * st;
    y1 = (y1 / st).ceil() * st;
    double X(double x) => l + (x - x0) / (x1 - x0) * (w - l - r);
    double Y(double y) => t + (1 - (y - y0) / (y1 - y0)) * (h - t - b);

    // Area normal WHO.
    final area = g.area;
    if (area != null && area.length > 1) {
      final p = Path()..moveTo(X(area.first[0]), Y(area.first[1]));
      for (final a in area.skip(1)) {
        p.lineTo(X(a[0]), Y(a[1]));
      }
      for (final a in area.reversed) {
        p.lineTo(X(a[0]), Y(a[2]));
      }
      p.close();
      canvas.save();
      canvas.clipRect(Rect.fromLTRB(l, t, w - r, h - b));
      canvas.drawPath(p, Paint()..color = AppColors.statusNormalBg.withValues(alpha: 0.85));
      canvas.restore();
    }

    // Garis bantu mendatar dan tegak.
    final bantu = Paint()
      ..color = const Color(0xFFE4D7C9)
      ..strokeWidth = 1;
    for (var yv = y0; yv <= y1 + st / 2; yv += st) {
      canvas.drawLine(Offset(l, Y(yv)), Offset(w - r, Y(yv)), bantu);
      _teks(canvas, _labelTick(yv, st), Offset(l - 6, Y(yv) - 7), align: TextAlign.right);
    }
    for (final x in g.xs) {
      canvas.drawLine(Offset(X(x), t), Offset(X(x), h - b), bantu);
      _teks(canvas, g.labelX(x), Offset(X(x), h - b + 6));
    }
    final sumbu = Paint()
      ..color = const Color(0xFFB9AA9A)
      ..strokeWidth = 1.2;
    canvas.drawLine(Offset(l, t), Offset(l, h - b), sumbu);
    canvas.drawLine(Offset(l, h - b), Offset(w - r, h - b), sumbu);

    final pts = [for (var i = 0; i < g.xs.length; i++) Offset(X(g.xs[i]), Y(g.ys[i]))];
    final akhir = pts.last;

    // Bayangan di bawah garis.
    final bayang = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (final p in pts.skip(1)) {
      bayang.lineTo(p.dx, p.dy);
    }
    bayang
      ..lineTo(akhir.dx, h - b)
      ..lineTo(pts.first.dx, h - b)
      ..close();
    canvas.drawPath(bayang, Paint()..color = AppColors.primary.withValues(alpha: 0.07));

    // Garis putus-putus ke pengukuran terakhir.
    final putus = Paint()
      ..color = AppColors.primary
      ..strokeWidth = 1.3;
    void garisPutus(Offset a, Offset c) {
      final d = (c - a).distance;
      if (d == 0) return;
      final arah = (c - a) / d;
      for (var s = 0.0; s < d; s += 7) {
        canvas.drawLine(a + arah * s, a + arah * math.min(s + 4, d), putus);
      }
    }

    garisPutus(Offset(l, akhir.dy), akhir);
    garisPutus(akhir, Offset(akhir.dx, h - b));

    // Garis anak.
    if (pts.length > 1) {
      final garis = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (final p in pts.skip(1)) {
        garis.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(
        garis,
        Paint()
          ..color = AppColors.primary
          ..strokeWidth = 3
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round,
      );
    }
    for (var i = 0; i < pts.length; i++) {
      final terakhir = i == pts.length - 1;
      final rad = terakhir ? 6.0 : 4.5;
      canvas.drawCircle(pts[i], rad, Paint()..color = terakhir ? AppColors.primary : Colors.white);
      canvas.drawCircle(
        pts[i],
        rad,
        Paint()
          ..color = AppColors.primary
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4,
      );
      _teks(canvas, n1(g.ys[i]), Offset(pts[i].dx, pts[i].dy - 22),
          color: AppColors.deepOrange, weight: FontWeight.w700, outline: true);
    }

    if (g.judulX != null) {
      _teks(canvas, g.judulX!, Offset((l + w - r) / 2, h - 20), size: 12, color: const Color(0xFF776C61));
    }
  }

  @override
  bool shouldRepaint(covariant _PelukisGaris old) => true;
}

/// Grafik satu indikator untuk satu balita, dengan judul dan keterangan.
class GrafikIndikator extends StatelessWidget {
  final Balita balita;
  final List<Kunjungan> riwayat;
  final Indikator indikator;

  /// true untuk orang tua: istilah sehari-hari.
  final bool polos;

  const GrafikIndikator({
    super.key,
    required this.balita,
    required this.riwayat,
    required this.indikator,
    this.polos = false,
  });

  @override
  Widget build(BuildContext context) {
    if (riwayat.isEmpty) {
      return Text('Belum ada pengukuran.', style: AppText.caption);
    }
    final i = indikator;
    final xs = [for (final v in riwayat) i == Indikator.bbtb ? v.tinggi : v.umurBulan.toDouble()];
    final ys = [for (final v in riwayat) i == Indikator.tbu ? v.tinggi : v.berat];
    final pad = i == Indikator.bbtb ? 1.2 : 0.5;
    final x0 = xs.reduce(math.min) - pad, x1 = xs.reduce(math.max) + pad;
    final (zl, zh) = i == Indikator.tbu ? (-2.0, 3.0) : (-2.0, 1.0);
    final LmsTable tabel = switch (i) {
      Indikator.bbu => Who.tabelBbu(balita.jenisKelamin),
      Indikator.tbu => Who.tabelTbu(balita.jenisKelamin),
      Indikator.bbtb => Who.tabelBbtb(balita.jenisKelamin, riwayat.last.umurBulan),
    };
    final area = [
      for (var k = 0; k <= 24; k++)
        () {
          final x = x0 + (x1 - x0) * k / 24;
          return [x, Who.nilaiPada(tabel, x, zl), Who.nilaiPada(tabel, x, zh)];
        }(),
    ];
    final judulX = i == Indikator.bbtb ? 'Tinggi badan (cm)' : 'Umur (bulan)';
    final judulY = polos
        ? (i == Indikator.tbu ? 'Tinggi (cm)' : 'Berat (kg)')
        : (i == Indikator.tbu ? 'TB (cm)' : 'BB (kg)');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(judulY, style: AppText.label.copyWith(fontSize: 11)),
            const Spacer(),
            const _Legenda(warna: AppColors.primary, label: 'Anak'),
            const SizedBox(width: 12),
            _Legenda(warna: AppColors.statusNormalBg, label: polos ? 'Batas normal' : 'Normal WHO', garis: AppColors.statusNormal),
          ],
        ),
        const SizedBox(height: 8),
        GrafikGaris(
          xs: xs,
          ys: ys,
          pad: pad,
          area: area,
          judulX: judulX,
          labelX: (x) => i == Indikator.bbtb ? n1(x) : x.round().toString(),
          semantik: 'Grafik garis $judulY ${balita.nama} dibanding area normal WHO',
        ),
        Center(
          child: Text(
            'Garis putus-putus menunjukkan angka pengukuran terakhir.',
            textAlign: TextAlign.center,
            style: AppText.caption.copyWith(fontSize: 11),
          ),
        ),
      ],
    );
  }
}

/// Grafik kecil berat badan 4 kunjungan terakhir (detail balita).
class GrafikBeratKecil extends StatelessWidget {
  final Balita balita;
  final List<Kunjungan> riwayat;
  const GrafikBeratKecil({super.key, required this.balita, required this.riwayat});

  @override
  Widget build(BuildContext context) {
    final vs = riwayat.length > 4 ? riwayat.sublist(riwayat.length - 4) : riwayat;
    if (vs.isEmpty) return Text('Belum ada pengukuran.', style: AppText.caption);
    return GrafikGaris(
      xs: [for (var i = 0; i < vs.length; i++) i.toDouble()],
      ys: [for (final v in vs) v.berat],
      pad: 0.4,
      tinggi: 160,
      kecil: true,
      labelX: (x) => fBulanPendek(vs[x.round().clamp(0, vs.length - 1)].tanggal),
      semantik: 'Grafik garis berat badan ${balita.nama} empat kunjungan terakhir',
    );
  }
}

class _Legenda extends StatelessWidget {
  final Color warna;
  final Color? garis;
  final String label;
  const _Legenda({required this.warna, required this.label, this.garis});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: warna,
            shape: BoxShape.circle,
            border: garis == null ? null : Border.all(color: garis!.withValues(alpha: 0.4)),
          ),
        ),
        const SizedBox(width: 5),
        Text(label, style: AppText.caption.copyWith(fontSize: 10)),
      ],
    );
  }
}
