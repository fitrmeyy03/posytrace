import 'package:flutter/material.dart';
import '../../../../core/theme/app_layout.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_mascot.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../core/widgets/posy_widgets.dart';
import '../../../../data/app_state.dart';
import '../../../shared/presentation/widgets/bersama.dart';
import 'children_page.dart';
import 'kader_schedule_page.dart';
import 'record_visit_page.dart';

/// Beranda Kader: sesi posyandu, ringkasan, balita perlu perhatian.
class KaderDashboardPage extends StatelessWidget {
  final void Function(int)? onTabChange;

  const KaderDashboardPage({super.key, this.onTabChange});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final u = app.saya;
    final nx = app.jadwalBerikutnya;
    final hariIni = nx != null && samaHari(nx.tanggal, app.hariIni);
    final perhatian = app.perluPerhatian;
    final terbaru = <Balita>[];
    for (final k in app.kunjunganTerbaru) {
      final b = app.balitaById(k.idBalita);
      if (b != null && !terbaru.contains(b)) terbaru.add(b);
      if (terbaru.length == 3) break;
    }

    return AppScaffold(
      children: [
        PageHeading(
          title: 'Halo, ${u?.namaPendek ?? ''}',
          subtitle: fPanjang(app.hariIni),
          leading: AppAvatar(initial: u?.inisial ?? '?', size: 44),
          mascot: const AppMascot(size: 56),
          action: TombolNotifikasi(onPressed: () => bukaNotifikasi(context)),
        ),
        const SizedBox(height: AppSpacing.gapLg),
        if (nx != null)
          GestureDetector(
            onTap: () => bukaLembarJadwal(context, nx),
            child: HeroCard(
              label: hariIni ? 'Sesi hari ini' : 'Sesi berikutnya',
              title: '${app.namaPosyandu} · ${fPendek(nx.tanggal)}',
              subtitle: '${nx.kegiatan}\n${nx.lokasi} · ${nx.jam}',
              action: hariIni
                  ? HeroOutlinedButton('Mulai Pencatatan', onPressed: () => _catat(context))
                  : HeroOutlinedButton('Lihat jadwal', onPressed: () => onTabChange?.call(2)),
            ),
          )
        else
          InfoNote('Belum ada jadwal posyandu berikutnya. Tambahkan di menu Jadwal.',
              tinted: true),
        if (!hariIni) ...[
          const SizedBox(height: AppSpacing.gapSm),
          AppButton.secondary('Catat kunjungan', icon: Icons.add_rounded, expanded: true, onPressed: () => _catat(context)),
        ],
        const SizedBox(height: AppSpacing.gapMd),
        Text('RINGKASAN BULAN INI', style: AppText.label.copyWith(fontSize: 10)),
        const SizedBox(height: AppSpacing.gapXs),
        Row(
          children: [
            Expanded(child: StatTile(value: '${app.semuaBalita.length}', label: 'Balita terdaftar')),
            const SizedBox(width: 12),
            Expanded(child: StatTile(value: '${app.kunjunganBulanIni}', label: 'Kunjungan tercatat')),
          ],
        ),
        const SizedBox(height: AppSpacing.gapLg),
        SectionTitle(
          'Perlu perhatian (${perhatian.length})',
          actionLabel: 'Semua balita',
          onAction: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ChildrenPage(judul: 'Daftar Balita', denganKembali: true)),
          ),
        ),
        const SizedBox(height: AppSpacing.gapSm),
        if (perhatian.isEmpty)
          AppCard(padding: const EdgeInsets.all(14), child: Text('Tidak ada balita yang perlu perhatian.', style: AppText.caption)),
        for (final b in perhatian) BarisBalita(b),
        const SizedBox(height: AppSpacing.gapXs),
        const SectionTitle('Aktivitas terakhir'),
        const SizedBox(height: AppSpacing.gapSm),
        if (terbaru.isEmpty)
          AppCard(padding: const EdgeInsets.all(14), child: Text('Belum ada kunjungan tercatat.', style: AppText.caption)),
        for (final b in terbaru) BarisBalita(b, tampilkanStatus: false),
      ],
    );
  }

  void _catat(BuildContext context) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => const RecordVisitPage()));
  }
}

/// Lembar jadwal kader dengan aksi catat dan ubah.
Future<void> bukaLembarJadwal(BuildContext context, Jadwal j) => lembarJadwalKader(
      context,
      j,
      onCatat: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RecordVisitPage())),
      onUbah: () => Navigator.push(context, MaterialPageRoute(builder: (_) => JadwalFormPage(jadwal: j))),
    );
