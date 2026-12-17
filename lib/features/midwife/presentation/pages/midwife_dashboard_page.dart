import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/app_layout.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_mascot.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../core/widgets/posy_widgets.dart';
import '../../../../data/app_state.dart';
import '../../../shared/presentation/widgets/bersama.dart';
import 'add_article_page.dart';
import 'manage_kader_page.dart';

/// Beranda Bidan: ringkasan Posyandu binaan dan balita perlu pantauan.
class MidwifeDashboardPage extends StatelessWidget {
  final void Function(int)? onTabChange;
  const MidwifeDashboardPage({super.key, this.onTabChange});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final u = app.saya;
    final perlu = app.perluPerhatian;
    final kader = app.kader;
    final kaderAktif = kader.where((k) => k.aktif).length;
    final artikel = [...app.artikelTerbit, ...app.artikelDraf];
    final terbaru = artikel.firstOrNull;

    return AppScaffold(
      children: [
        PageHeading(
          title: 'Halo, ${u?.namaPendek ?? ''}',
          subtitle: 'Bidan · ${app.pengaturan.puskesmas}',
          leading: AppAvatar(initial: u?.inisial ?? '?', size: 44),
          mascot: const AppMascot(size: 56),
          action: TombolNotifikasi(onPressed: () => bukaNotifikasi(context)),
        ),
        const SizedBox(height: AppSpacing.gapLg),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: StatTile(value: '${app.semuaBalita.length}', label: 'Balita')),
              const SizedBox(width: 10),
              Expanded(child: StatTile(value: '$kaderAktif', label: 'Kader aktif')),
              const SizedBox(width: 10),
              Expanded(
                child: StatTile(
                  value: '${perlu.length}',
                  label: 'Perlu pantauan',
                  valueColor: perlu.isEmpty ? null : AppColors.danger,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.gapLg),
        SectionTitle(
          'Balita Perlu Pemantauan',
          actionLabel: 'Lihat semua',
          onAction: () => onTabChange?.call(1),
        ),
        const SizedBox(height: AppSpacing.gapSm),
        if (perlu.isEmpty)
          AppCard(padding: const EdgeInsets.all(14), child: Text('Semua balita dalam batas normal.', style: AppText.caption)),
        for (final b in perlu.take(3))
          BarisBalita(
            b,
            keterangan: app.terakhir(b.id) == null ? null : '${b.umurPada(app.hariIni)} bulan · ${barisZ(app.terakhir(b.id)!)}',
          ),
        const SizedBox(height: AppSpacing.gapXs),
        SectionTitle(
          'Posyandu Binaan',
          actionLabel: 'Kelola kader',
          onAction: () => _kelolaKader(context),
        ),
        const SizedBox(height: AppSpacing.gapSm),
        AppCard(
          padding: const EdgeInsets.all(14),
          onTap: () => _kelolaKader(context),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: AppColors.tint, borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.location_on_outlined, size: 20, color: AppColors.deepOrange),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(app.namaPosyandu, style: AppText.title),
                    const SizedBox(height: 2),
                    Text(
                      '${app.semuaBalita.length} balita · ${kader.length} kader ($kaderAktif aktif)',
                      style: AppText.caption,
                    ),
                  ],
                ),
              ),
              Text(
                '${perlu.length} perlu',
                style: AppText.caption.copyWith(color: AppColors.deepOrange, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.gapLg),
        SectionTitle(
          'Artikel Edukasi',
          actionLabel: 'Semua',
          onAction: () => onTabChange?.call(2),
        ),
        const SizedBox(height: AppSpacing.gapSm),
        AppCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (terbaru == null)
                Text('Belum ada artikel. Artikel terbit langsung dibaca orang tua.', style: AppText.caption)
              else ...[
                Text(terbaru.judul, style: AppText.title),
                const SizedBox(height: 4),
                Text(
                  terbaru.terbit
                      ? 'Terbit · ${fPendek(terbaru.tanggalTerbit ?? app.hariIni)} · dibaca ${terbaru.dibaca} orang tua'
                      : 'Draf · belum terlihat orang tua',
                  style: AppText.caption,
                ),
              ],
              const SizedBox(height: AppSpacing.gapSm),
              AppButton.secondary(
                'Tulis Artikel Baru',
                icon: Icons.add_rounded,
                expanded: true,
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddArticlePage())),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _kelolaKader(BuildContext context) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => const ManageKaderPage()));
}
