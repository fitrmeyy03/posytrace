import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/app_layout.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../core/widgets/posy_widgets.dart';
import '../../../../data/app_state.dart';

/// Baca artikel: sampul, penulis, isi bacaan.
class BacaArtikelPage extends StatefulWidget {
  final String idArtikel;
  const BacaArtikelPage({super.key, required this.idArtikel});

  @override
  State<BacaArtikelPage> createState() => _BacaArtikelPageState();
}

class _BacaArtikelPageState extends State<BacaArtikelPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final app = context.appBaca;
      final a = app.artikelById(widget.idArtikel);
      if (a != null) app.bacaArtikel(a);
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final a = app.artikelById(widget.idArtikel);
    if (a == null) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBarHeader(title: 'Artikel'),
        body: Padding(padding: AppSpacing.pagePadding, child: InfoNote('Artikel sudah dihapus.')),
      );
    }
    final paragraf = a.isi.split(RegExp(r'\n\s*\n')).map((p) => p.trim()).where((p) => p.isNotEmpty).toList();
    final penulis = a.namaPenulis.isEmpty ? (app.pengguna(a.idBidan)?.nama ?? 'Bidan') : a.namaPenulis;
    final waktu = a.terbit && a.tanggalTerbit != null ? fPendek(a.tanggalTerbit!) : 'Draf';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const AppBarHeader(title: 'Artikel'),
      body: ListView(
        padding: AppSpacing.pagePadding,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
            child: AspectRatio(
              aspectRatio: 1790 / 840,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  SampulArtikel(a),
                  Positioned(
                    left: 12,
                    top: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.white.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                      ),
                      child: Text(a.kategori.toUpperCase(),
                          style: AppText.label.copyWith(fontSize: 9, color: AppColors.deepOrange)),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.gapMd),
          Text(
            '${a.kategori.toUpperCase()}  ·  ${a.menitBaca} MENIT BACA',
            style: AppText.label.copyWith(fontSize: 9, color: AppColors.deepOrange),
          ),
          const SizedBox(height: 6),
          Text(a.judul, style: AppText.h1.copyWith(fontSize: 22)),
          const SizedBox(height: AppSpacing.gapMd),
          AppCard(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                AppAvatar(initial: penulis.replaceFirst(RegExp(r'^(Bidan|Ibu) '), '').characters.first, size: 38),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(penulis, style: AppText.title),
                      Text('$waktu · ${a.menitBaca} menit baca', style: AppText.caption.copyWith(fontSize: 11)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.gapMd),
          for (var i = 0; i < paragraf.length; i++) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                paragraf[i],
                style: AppText.bodySm.copyWith(fontSize: 13, height: 1.7, color: AppColors.textPrimary),
              ),
            ),
            if (i == 0 && paragraf.length > 1) ...[
              Container(
                width: 42,
                height: 3,
                decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(2)),
              ),
              const SizedBox(height: AppSpacing.gapMd),
            ],
          ],
        ],
      ),
    );
  }
}
