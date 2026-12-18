import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/gizi/status_gizi.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_mascot.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../core/widgets/waving_mascot.dart';

/// Onboarding 1–3: perkenalan pencatatan, Z-Score otomatis, lalu edukasi.
///
/// Tiap slide punya animasi masuk singkat (±1,4 detik) yang ringan: satu
/// [AnimationController] per slide yang tampil, transisi bawaan Flutter,
/// dan maskot melambai dari aset yang sudah ada. Tanpa paket tambahan.
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final _controller = PageController();
  int _index = 0;

  static const _slides = [
    _SlideData(
      tag: 'LANGKAH 1 DARI 3',
      title: 'Pantau Tumbuh Kembang Balita',
      body: 'Setiap kunjungan posyandu tercatat rapi — berat dan tinggi badan anak terpantau dari bulan ke bulan, tidak lagi hilang di buku tulis.',
      mascotLine: 'Halo! Aku bantu catat tumbuh kembang si kecil, ya.',
      visual: _VisualKind.measurement,
      mood: MascotMood.greeting,
    ),
    _SlideData(
      tag: 'LANGKAH 2 DARI 3',
      title: 'Status Gizi Terhitung Otomatis',
      body: 'BB/U, TB/U, dan BB/TB dihitung dengan Z-Score metode LMS standar WHO — kader dan orang tua langsung melihat status gizi anak tanpa menghitung manual.',
      mascotLine: 'Status gizi langsung terbaca, tanpa hitung manual.',
      visual: _VisualKind.zscore,
      mood: MascotMood.normal,
    ),
    _SlideData(
      tag: 'LANGKAH 3 DARI 3',
      title: 'Edukasi & Pengingat untuk Orang Tua',
      body: 'Hasil kunjungan, jadwal posyandu, dan artikel edukasi dari bidan terkirim sebagai notifikasi.',
      mascotLine: 'Jadwal posyandu dan artikel bidan tidak akan terlewat.',
      visual: _VisualKind.notification,
      mood: MascotMood.greeting,
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _next() {
    if (_index == _slides.length - 1) {
      Navigator.pushReplacementNamed(context, '/login');
      return;
    }
    _controller.nextPage(
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final last = _index == _slides.length - 1;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 12, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'PosyTrace',
                    style: AppText.h3.copyWith(color: AppColors.deepOrange),
                  ),
                  TextButton(
                    onPressed: () =>
                        Navigator.pushReplacementNamed(context, '/login'),
                    child: const Text('Lewati'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: _slides.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (context, i) => _SlideView(_slides[i]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_slides.length, (i) {
                      final active = i == _index;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 280),
                        curve: Curves.easeOutCubic,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        height: 6,
                        width: active ? 22 : 6,
                        decoration: BoxDecoration(
                          color: active ? AppColors.primary : AppColors.tint,
                          borderRadius: BorderRadius.circular(99),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 20),
                  // Teks tombol berganti halus saat sampai slide terakhir.
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: ScaleTransition(
                        scale: Tween<double>(
                          begin: 0.96,
                          end: 1,
                        ).animate(animation),
                        child: child,
                      ),
                    ),
                    child: AppButton(
                      last ? 'Mulai' : 'Lanjut',
                      key: ValueKey(last),
                      expanded: true,
                      onPressed: _next,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _VisualKind { measurement, zscore, notification }

class _SlideData {
  const _SlideData({
    required this.tag,
    required this.title,
    required this.body,
    required this.visual,
    required this.mascotLine,
    required this.mood,
  });
  final String tag;
  final String title;
  final String body;
  final String mascotLine;
  final MascotMood mood;
  final _VisualKind visual;
}

class _SlideView extends StatefulWidget {
  final _SlideData data;
  const _SlideView(this.data);

  @override
  State<_SlideView> createState() => _SlideViewState();
}

class _SlideViewState extends State<_SlideView>
    with SingleTickerProviderStateMixin {
  // Slide dibangun saat mulai terlihat, jadi animasinya langsung jalan.
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );
  bool _started = false;

  _SlideData get data => widget.data;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (data.mood == MascotMood.greeting) {
      for (final asset in WavingMascot.assets) {
        precacheImage(AssetImage(asset), context, onError: (_, _) {});
      }
    }
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) {
      _anim.value = 1;
    } else {
      _anim.forward();
    }
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight - 20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _AnimatedMascotSpeech(
                message: data.mascotLine,
                mood: data.mood,
                animation: _anim,
              ),
              const SizedBox(height: 20),
              _visual(),
              const SizedBox(height: 28),
              _Reveal(
                animation: _anim,
                start: 0.45,
                end: 0.70,
                child: Text(
                  data.tag,
                  style: AppText.label.copyWith(color: AppColors.deepOrange),
                ),
              ),
              const SizedBox(height: 8),
              _Reveal(
                animation: _anim,
                start: 0.50,
                end: 0.78,
                child: Text(
                  data.title,
                  style: AppText.display.copyWith(fontSize: 24),
                ),
              ),
              const SizedBox(height: 10),
              _Reveal(
                animation: _anim,
                start: 0.56,
                end: 0.86,
                child: Text(
                  data.body,
                  style: AppText.body.copyWith(color: AppColors.textSecondary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _visual() {
    switch (data.visual) {
      case _VisualKind.measurement:
        return Row(
          children: [
            Expanded(
              child: _Reveal(
                animation: _anim,
                start: 0.22,
                end: 0.50,
                child: _BigStat(
                  value: 9.8,
                  unit: 'kg',
                  label: 'BERAT BADAN',
                  icon: Icons.monitor_weight_outlined,
                  countUp: _curve(0.25, 0.70),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _Reveal(
                animation: _anim,
                start: 0.30,
                end: 0.58,
                child: _BigStat(
                  value: 86.5,
                  unit: 'cm',
                  label: 'TINGGI BADAN',
                  icon: Icons.straighten_rounded,
                  countUp: _curve(0.33, 0.78),
                ),
              ),
            ),
          ],
        );
      case _VisualKind.zscore:
        const boxes = [('BB/U', -1.2), ('TB/U', -0.8), ('BB/TB', -1.5)];
        return _Reveal(
          animation: _anim,
          start: 0.20,
          end: 0.48,
          child: AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'HASIL Z-SCORE · AISYAH, 24 BULAN',
                  style: AppText.label.copyWith(fontSize: 11),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    for (var i = 0; i < boxes.length; i++) ...[
                      if (i > 0) const SizedBox(width: 8),
                      Expanded(
                        child: _Pop(
                          animation: _anim,
                          start: 0.32 + i * 0.08,
                          end: 0.58 + i * 0.08,
                          child: ZScoreBox(
                            label: boxes[i].$1,
                            value: boxes[i].$2,
                            status: labelDari(Indikator.values[i], boxes[i].$2),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
                _Reveal(
                  animation: _anim,
                  start: 0.58,
                  end: 0.80,
                  offset: const Offset(-0.1, 0),
                  child: Row(
                    children: [
                      const StatusChip('Gizi baik', Nada.baik, compact: true),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Status gizi dihitung otomatis',
                          style: AppText.caption,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      case _VisualKind.notification:
        const notifs = [
          _MiniNotif(
            icon: Icons.event_available_rounded,
            title: 'Pengingat Posyandu',
            body: 'Sabtu, 14 Nov · Balai Dusun Krajan',
          ),
          _MiniNotif(
            icon: Icons.menu_book_rounded,
            title: 'Artikel baru dari Bidan Ratna',
            body: 'MP-ASI Kaya Protein untuk Cegah Stunting',
          ),
          _MiniNotif(
            icon: Icons.check_circle_rounded,
            title: 'Hasil kunjungan Aisyah',
            body: 'Status Gizi Baik · 24 Okt 2026',
            success: true,
          ),
        ];
        // Notifikasi masuk satu per satu dari kanan, seperti baru tiba.
        return Column(
          children: [
            for (var i = 0; i < notifs.length; i++) ...[
              if (i > 0) const SizedBox(height: 10),
              _Reveal(
                animation: _anim,
                start: 0.22 + i * 0.12,
                end: 0.50 + i * 0.12,
                offset: const Offset(0.35, 0),
                curve: Curves.easeOutBack,
                child: notifs[i],
              ),
            ],
          ],
        );
    }
  }

  Animation<double> _curve(double start, double end) => CurvedAnimation(
    parent: _anim,
    curve: Interval(start, end, curve: Curves.easeOutCubic),
  );
}

/// Muncul memudar sambil bergeser ke posisi akhirnya.
class _Reveal extends StatelessWidget {
  final Animation<double> animation;
  final double start, end;
  final Offset offset;
  final Curve curve;
  final Widget child;

  const _Reveal({
    required this.animation,
    required this.start,
    required this.end,
    required this.child,
    this.offset = const Offset(0, 0.25),
    this.curve = Curves.easeOutCubic,
  });

  @override
  Widget build(BuildContext context) {
    final fade = CurvedAnimation(
      parent: animation,
      curve: Interval(start, end, curve: Curves.easeOut),
    );
    final move = CurvedAnimation(
      parent: animation,
      curve: Interval(start, end, curve: curve),
    );
    return FadeTransition(
      opacity: fade,
      child: SlideTransition(
        position: Tween<Offset>(begin: offset, end: Offset.zero).animate(move),
        child: child,
      ),
    );
  }
}

/// Muncul memudar sambil membesar sedikit memantul.
class _Pop extends StatelessWidget {
  final Animation<double> animation;
  final double start, end;
  final Widget child;

  const _Pop({
    required this.animation,
    required this.start,
    required this.end,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: CurvedAnimation(
        parent: animation,
        curve: Interval(start, end, curve: Curves.easeOut),
      ),
      child: ScaleTransition(
        scale: Tween<double>(begin: 0.7, end: 1).animate(
          CurvedAnimation(
            parent: animation,
            curve: Interval(start, end, curve: Curves.easeOutBack),
          ),
        ),
        child: child,
      ),
    );
  }
}

/// Seperti [MascotSpeech], tetapi maskot dan balonnya bergerak saat masuk.
///
/// Maskot yang menyapa ikut melambai dua kali; maskot lain melompat kecil.
class _AnimatedMascotSpeech extends StatelessWidget {
  final String message;
  final MascotMood mood;
  final Animation<double> animation;

  static const double _size = 64;

  const _AnimatedMascotSpeech({
    required this.message,
    required this.mood,
    required this.animation,
  });

  @override
  Widget build(BuildContext context) {
    final Widget mascot = mood == MascotMood.greeting
        ? Container(
            width: _size,
            height: _size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.border, width: 2),
            ),
            child: WavingMascot(
              size: _size - 4,
              progress: animation,
              waveStart: 0.20,
              waveEnd: 0.80,
              waves: 2,
              hopStart: 0.12,
              hopEnd: 0.28,
              blinkStart: 0.84,
              blinkEnd: 0.90,
            ),
          )
        : AnimatedBuilder(
            animation: animation,
            builder: (context, child) {
              final p = const Interval(0.25, 0.50).transform(animation.value);
              final hop = p == 0 || p == 1 ? 0.0 : -math.sin(math.pi * p) * 6;
              return Transform.translate(offset: Offset(0, hop), child: child);
            },
            child: AppMascot(mood: mood, size: _size),
          );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        FadeTransition(
          opacity: CurvedAnimation(
            parent: animation,
            curve: const Interval(0, 0.12),
          ),
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.5, end: 1).animate(
              CurvedAnimation(
                parent: animation,
                curve: const Interval(0, 0.40, curve: Curves.elasticOut),
              ),
            ),
            child: mascot,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: FadeTransition(
            opacity: CurvedAnimation(
              parent: animation,
              curve: const Interval(0.12, 0.32),
            ),
            child: ScaleTransition(
              alignment: Alignment.bottomLeft,
              scale: Tween<double>(begin: 0.8, end: 1).animate(
                CurvedAnimation(
                  parent: animation,
                  curve: const Interval(0.12, 0.40, curve: Curves.easeOutBack),
                ),
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: AppColors.tint,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(14),
                    topRight: Radius.circular(14),
                    bottomRight: Radius.circular(14),
                    bottomLeft: Radius.circular(4),
                  ),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  message,
                  style: AppText.caption.copyWith(
                    color: AppColors.deepOrange,
                    fontWeight: FontWeight.w600,
                    height: 1.45,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _BigStat extends StatelessWidget {
  final double value;
  final String unit;
  final String label;
  final IconData icon;

  /// Angka naik dari 0 ke [value] mengikuti animasi ini.
  final Animation<double> countUp;

  const _BigStat({
    required this.value,
    required this.unit,
    required this.label,
    required this.icon,
    required this.countUp,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.tint,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: AppColors.deepOrange),
          ),
          const SizedBox(height: 14),
          AnimatedBuilder(
            animation: countUp,
            builder: (context, _) {
              final shown = (value * countUp.value)
                  .toStringAsFixed(1)
                  .replaceAll('.', ',');
              return Text(
                '$shown $unit',
                style: AppText.number.copyWith(fontSize: 22),
              );
            },
          ),
          const SizedBox(height: 2),
          Text(label, style: AppText.label.copyWith(fontSize: 10)),
        ],
      ),
    );
  }
}

class _MiniNotif extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  final bool success;

  const _MiniNotif({
    required this.icon,
    required this.title,
    required this.body,
    this.success = false,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: success ? AppColors.statusNormalBg : AppColors.tint,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              size: 19,
              color: success ? AppColors.statusNormal : AppColors.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppText.title.copyWith(fontSize: 14)),
                const SizedBox(height: 2),
                Text(body, style: AppText.caption),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
