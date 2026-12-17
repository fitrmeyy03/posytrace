import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../data/app_state.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/brand_logo.dart';
import '../../../../core/widgets/waving_mascot.dart';

/// Splash Screen — maskot melambai di atas latar oranye, sebelum onboarding.
///
/// Animasi dibuat ringan:
/// - Hanya memakai animasi bawaan Flutter (satu [AnimationController],
///   transisi bawaan, dan [CustomPainter] kecil). Tidak ada Lottie, Rive,
///   GIF, atau video, dan tidak ada paket baru.
/// - Maskot melambai karena gambarnya dipisah jadi dua lapis kecil
///   (badan dan tangan, ±20 KB total) yang dipotong dari maskot yang sudah
///   ada. Tangan diputar di bahu, mata berkedip digambar dengan kode.
/// - Hanya bagian yang bergerak yang digambar ulang tiap frame.
/// - Jika pengguna mematikan animasi di pengaturan HP, splash tampil diam.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  /// Durasi total splash, termasuk jeda singkat setelah animasi selesai.
  static const Duration totalDuration = Duration(milliseconds: 2600);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: SplashScreen.totalDuration,
  );

  // Semua bagian bergerak dari satu controller yang sama.
  late final Animation<double> _mascotFade = _curved(0.00, 0.12);
  late final Animation<double> _mascotScale = Tween<double>(
    begin: 0.4,
    end: 1,
  ).animate(_curved(0.00, 0.32, Curves.elasticOut));
  late final Animation<double> _ring = _curved(0.08, 0.45);
  late final Animation<double> _titleFade = _curved(0.30, 0.50);
  late final Animation<Offset> _titleSlide = Tween<Offset>(
    begin: const Offset(0, 0.4),
    end: Offset.zero,
  ).animate(_curved(0.30, 0.50, Curves.easeOutCubic));
  late final Animation<double> _taglineFade = _curved(0.40, 0.58);
  late final Animation<double> _line = _curved(0.48, 0.72, Curves.easeInOut);
  late final Animation<double> _footerFade = _curved(0.60, 0.78);

  Timer? _reducedMotionTimer;
  bool _started = false;
  bool _navigated = false;

  Animation<double> _curved(
    double begin,
    double end, [
    Curve curve = Curves.easeOut,
  ]) => CurvedAnimation(
    parent: _controller,
    curve: Interval(begin, end, curve: curve),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;

    // Muat kedua lapis maskot lebih dulu supaya tidak muncul tiba-tiba.
    for (final asset in WavingMascot.assets) {
      precacheImage(AssetImage(asset), context, onError: (_, _) {});
    }

    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) {
      // Tampil diam, lalu pindah setelah jeda singkat.
      _controller.value = 1;
      _reducedMotionTimer = Timer(const Duration(milliseconds: 1200), _goNext);
    } else {
      _controller
        ..addStatusListener((status) {
          if (status == AnimationStatus.completed) _goNext();
        })
        ..forward();
    }
  }

  void _goNext() {
    if (!mounted || _navigated) return;
    _navigated = true;
    final app = context.appBaca;
    final saya = app.saya;
    String tujuan = '/onboarding';
    if (saya != null) {
      tujuan = saya.sandiSementara ? '/ganti-sandi-wajib' : app.ruteBeranda;
    }
    Navigator.pushReplacementNamed(context, tujuan);
  }

  @override
  void dispose() {
    _reducedMotionTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primary,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SizedBox.square(
                  dimension: 196,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Gelombang lingkaran tipis di belakang maskot.
                      RepaintBoundary(
                        child: CustomPaint(
                          size: const Size.square(196),
                          painter: _RingPainter(_ring),
                        ),
                      ),
                      FadeTransition(
                        opacity: _mascotFade,
                        child: ScaleTransition(
                          scale: _mascotScale,
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.deepOrange.withValues(
                                    alpha: 0.28,
                                  ),
                                  blurRadius: 24,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            child: WavingMascot(
                              size: 132,
                              progress: _controller,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.gapSm),
                FadeTransition(
                  opacity: _titleFade,
                  child: SlideTransition(
                    position: _titleSlide,
                    child: const BrandWordmark(fontSize: 30, light: true),
                  ),
                ),
                const SizedBox(height: AppSpacing.gapXs),
                FadeTransition(
                  opacity: _taglineFade,
                  child: Text(
                    'Pemantauan tumbuh kembang balita',
                    textAlign: TextAlign.center,
                    style: AppText.bodySm.copyWith(
                      color: AppColors.surface.withValues(alpha: 0.9),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.gapSm),
                // Garis pertumbuhan yang tergambar dari kiri ke kanan.
                RepaintBoundary(
                  child: CustomPaint(
                    size: const Size(120, 28),
                    painter: _GrowthLinePainter(_line),
                  ),
                ),
                const SizedBox(height: AppSpacing.gapLg),
                FadeTransition(
                  opacity: _footerFade,
                  child: Column(
                    children: [
                      Text(
                        'Posyandu Tracking & Growth Monitoring System',
                        textAlign: TextAlign.center,
                        style: AppText.caption.copyWith(
                          color: AppColors.surface.withValues(alpha: 0.8),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'PosyTrace v1.0',
                        textAlign: TextAlign.center,
                        style: AppText.caption.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.surface.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Satu lingkaran putih tipis yang membesar lalu memudar.
class _RingPainter extends CustomPainter {
  final Animation<double> progress;

  _RingPainter(this.progress) : super(repaint: progress);

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    if (t <= 0 || t >= 1) return;
    const startRadius = 72.0;
    final endRadius = size.shortestSide / 2 - 2;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = AppColors.surface.withValues(alpha: 0.45 * (1 - t));
    canvas.drawCircle(
      size.center(Offset.zero),
      startRadius + (endRadius - startRadius) * t,
      paint,
    );
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// Garis naik seperti grafik pertumbuhan, dengan titik di ujungnya.
class _GrowthLinePainter extends CustomPainter {
  final Animation<double> progress;

  _GrowthLinePainter(this.progress) : super(repaint: progress);

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    if (t <= 0) return;

    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(4, h * 0.85)
      ..lineTo(w * 0.25, h * 0.65)
      ..lineTo(w * 0.45, h * 0.72)
      ..lineTo(w * 0.70, h * 0.38)
      ..lineTo(w - 4, h * 0.15);

    final metric = path.computeMetrics().first;
    final length = metric.length * t;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = AppColors.surface.withValues(alpha: 0.9);
    canvas.drawPath(metric.extractPath(0, length), paint);

    final tip = metric.getTangentForOffset(length)?.position;
    if (tip != null) {
      canvas.drawCircle(tip, 4, Paint()..color = AppColors.surface);
    }
  }

  @override
  bool shouldRepaint(_GrowthLinePainter oldDelegate) =>
      oldDelegate.progress != progress;
}
