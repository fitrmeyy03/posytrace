import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Maskot PosyTrace yang melambai, melompat kecil, dan berkedip.
///
/// Dipakai di splash dan onboarding. Gerakannya mengikuti [progress]
/// (0 → 1) milik halaman pemakai, jadi tidak ada controller tambahan.
///
/// Gambar berasal dari maskot `beranda-maskot.webp` yang dipisah jadi dua
/// lapis 512×512 berlatar transparan (±20 KB total):
/// - `splash-tangan.webp` : tangan yang melambai (di belakang badan),
/// - `splash-badan.webp`  : badan tanpa tangan itu.
/// Semua posisi di bawah dihitung dari kanvas 512×512 tersebut.
class WavingMascot extends StatelessWidget {
  final double size;
  final Animation<double> progress;

  /// Rentang lambaian dalam [progress], dan berapa kali melambai.
  final double waveStart, waveEnd;
  final int waves;

  /// Rentang lompatan kecil. Isi `hopStart == hopEnd` untuk tanpa lompatan.
  final double hopStart, hopEnd;

  /// Rentang kedipan mata. Isi `blinkStart == blinkEnd` untuk tanpa kedip.
  final double blinkStart, blinkEnd;

  const WavingMascot({
    super.key,
    required this.size,
    required this.progress,
    this.waveStart = 0.18,
    this.waveEnd = 0.80,
    this.waves = 3,
    this.hopStart = 0.24,
    this.hopEnd = 0.40,
    this.blinkStart = 0.56,
    this.blinkEnd = 0.61,
  });

  static const _armAsset = 'assets/maskot/splash-tangan.webp';
  static const _bodyAsset = 'assets/maskot/splash-badan.webp';

  /// Aset yang perlu di-precache oleh halaman pemakai.
  static const assets = [_armAsset, _bodyAsset];

  /// Warna latar asli gambar maskot.
  static const background = Color(0xFFFDF4E2);

  /// Titik bahu (poros putar tangan) pada kanvas 512: (108,5 ; 281,8).
  static const _shoulder = Alignment(-0.576, 0.101);

  static double _phase(double t, double start, double end) {
    if (end <= start) return 0;
    return ((t - start) / (end - start)).clamp(0.0, 1.0);
  }

  /// Sudut tangan, pelan di awal dan akhir lambaian (±18°).
  double _armAngle(double t) {
    final p = _phase(t, waveStart, waveEnd);
    if (p == 0 || p == 1) return 0;
    final envelope = math.sin(math.pi * p);
    return math.sin(p * waves * 2 * math.pi) * 0.32 * envelope;
  }

  /// Lompatan kecil ke atas, dalam piksel.
  double _hop(double t) {
    final p = _phase(t, hopStart, hopEnd);
    if (p == 0 || p == 1) return 0;
    return -math.sin(math.pi * p) * size * 0.06;
  }

  double _blink(double t) {
    final p = _phase(t, blinkStart, blinkEnd);
    if (p == 0 || p == 1) return 0;
    return math.sin(math.pi * p);
  }

  @override
  Widget build(BuildContext context) {
    Widget layer(String asset) => Image.asset(
      asset,
      width: size,
      height: size,
      fit: BoxFit.cover,
      gaplessPlayback: true,
      errorBuilder: (_, _, _) => const SizedBox.shrink(),
    );

    final arm = layer(_armAsset);
    final body = layer(_bodyAsset);

    return Semantics(
      label: 'Maskot PosyTrace melambai',
      image: true,
      child: ClipOval(
        child: ColoredBox(
          color: background,
          child: SizedBox.square(
            dimension: size,
            child: AnimatedBuilder(
              animation: progress,
              builder: (context, _) {
                final t = progress.value;
                return Transform.translate(
                  offset: Offset(0, _hop(t)),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Transform.rotate(
                        angle: _armAngle(t),
                        alignment: _shoulder,
                        child: arm,
                      ),
                      body,
                      CustomPaint(painter: _BlinkPainter(_blink(t))),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Kelopak mata oranye yang menutup sebentar, lalu garis mata terpejam.
class _BlinkPainter extends CustomPainter {
  final double closed; // 0 = terbuka, 1 = terpejam

  _BlinkPainter(this.closed);

  // Posisi & ukuran mata pada kanvas 512×512.
  static const _eyes = [Offset(194.2, 237.6), Offset(310, 236.3)];
  static const _radiusX = 24.5, _radiusY = 25.5;
  static const _lid = Color(0xFFF76C17);
  static const _lash = Color(0xFF4D2F25);

  @override
  void paint(Canvas canvas, Size size) {
    if (closed <= 0) return;
    canvas.save();
    canvas.scale(size.width / 512);
    final lid = Paint()..color = _lid;
    final lash = Paint()
      ..color = _lash
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.5
      ..strokeCap = StrokeCap.round;
    for (final c in _eyes) {
      final eye = Rect.fromCenter(
        center: c,
        width: _radiusX * 2,
        height: _radiusY * 2,
      );
      // Kelopak turun dari atas sesuai tingkat terpejam.
      canvas.save();
      canvas.clipRect(
        Rect.fromLTWH(eye.left, eye.top, eye.width, eye.height * closed),
      );
      canvas.drawOval(eye.inflate(1.5), lid);
      canvas.restore();
      if (closed > 0.7) {
        canvas.drawArc(
          Rect.fromCenter(center: c, width: 33, height: 18),
          0.15,
          math.pi - 0.3,
          false,
          lash,
        );
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BlinkPainter oldDelegate) => oldDelegate.closed != closed;
}
