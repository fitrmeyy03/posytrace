import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/gizi/status_gizi.dart';
import '../../../../core/theme/app_layout.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../core/widgets/grafik_garis.dart';
import '../../../../core/widgets/posy_widgets.dart';
import '../../../../data/app_state.dart';
import '../../../kader/presentation/pages/record_visit_page.dart';
import '../widgets/bersama.dart';

/// Detail balita untuk kader dan bidan.
class DetailBalitaPage extends StatelessWidget {
  final String idBalita;
  const DetailBalitaPage({super.key, required this.idBalita});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final b = app.balitaById(idBalita);
    final kader = app.saya?.peran == Peran.kader;
    final aksi = kader && b != null
        ? TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => RecordVisitPage(idBalita: b.id)),
            ),
            child: Text('+ Catat', style: AppText.bodySm.copyWith(fontWeight: FontWeight.w700, color: AppColors.deepOrange)),
          )
        : null;
    final appBar = AppBarHeader(title: 'Detail Balita', action: aksi);
    if (b == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: appBar,
        body: const Padding(padding: AppSpacing.pagePadding, child: InfoNote('Data balita tidak ditemukan.')),
      );
    }
    final umur = b.umurPada(app.hariIni);
    final ortu = app.pengguna(b.idOrangTua);
    final riw = app.riwayat(b.id);
    final v = riw.isEmpty ? null : riw.last;

    final kartu = AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AvatarBalita(b, terakhir: v, size: 56),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(b.nama, style: AppText.h2),
                    Text('${b.jenisKelaminLabel} · $umur bulan', style: AppText.caption),
                    if (v != null) ...[
                      const SizedBox(height: 6),
                      StatusChip.gizi(v.ringkas, compact: true),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'ID: ${b.kode} · ${app.namaPosyandu}\n'
            'Lahir: ${fTanggal(b.tanggalLahir)}\n'
            'Orang tua: ${ortu?.nama ?? '-'}',
            style: AppText.caption.copyWith(height: 1.5),
          ),
        ],
      ),
    );

    if (v == null) {
      return AppScaffold(
        appBar: appBar,
        children: [
          kartu,
          const SizedBox(height: AppSpacing.gapMd),
          const InfoNote('Belum ada pengukuran. Catat kunjungan pertama saat Posyandu.'),
        ],
      );
    }

    final w = v.terberat;
    final ok = w.normal;
    return AppScaffold(
      appBar: appBar,
      children: [
        kartu,
        const SizedBox(height: AppSpacing.gapLg),
        const SectionTitle('Pemantauan rutin'),
        const SizedBox(height: AppSpacing.gapXs),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: ok ? AppColors.statusNormalBg : w.nada.background,
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(ok ? Icons.check_circle_rounded : Icons.warning_amber_rounded, color: ok ? AppColors.statusNormal : w.nada.color),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(ok ? 'Tumbuh sesuai kurva WHO' : 'Perlu pemantauan: ${w.label.toLowerCase()}',
                        style: AppText.title.copyWith(color: ok ? AppColors.statusNormal : w.nada.color)),
                    const SizedBox(height: 4),
                    for (final i in Indikator.values)
                      Text('${i.kode} ${fZ(v.z.of(i))} · ${v.label(i).label}', style: AppText.caption),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.gapLg),
        SectionTitle('Pengukuran terakhir · ${fPendek(v.tanggal)}'),
        const SizedBox(height: AppSpacing.gapXs),
        Row(
          children: [
            Expanded(child: MetrikKecil(nilai: n1(v.berat), satuan: 'kg', label: 'BERAT')),
            const SizedBox(width: 6),
            Expanded(child: MetrikKecil(nilai: n1(v.tinggi), satuan: 'cm', label: 'TINGGI')),
            const SizedBox(width: 6),
            Expanded(child: MetrikKecil(nilai: v.lingkarKepala == null ? '–' : n1(v.lingkarKepala!), satuan: 'cm', label: 'KEPALA')),
            const SizedBox(width: 6),
            Expanded(child: MetrikKecil(nilai: v.lingkarLengan == null ? '–' : n1(v.lingkarLengan!), satuan: 'cm', label: 'LENGAN (LiLA)')),
          ],
        ),
        const SizedBox(height: AppSpacing.gapLg),
        Row(
          children: [
            const Expanded(child: SectionTitle('Ringkasan pertumbuhan')),
            Text('${riw.length} pengukuran', style: AppText.caption),
          ],
        ),
        const SizedBox(height: AppSpacing.gapXs),
        AppCard(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text('Berat (kg)', style: AppText.title)),
                  Text('per kunjungan', style: AppText.caption),
                ],
              ),
              const SizedBox(height: 8),
              GrafikBeratKecil(balita: b, riwayat: riw),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.gapSm),
        AppButton.secondary('Lihat grafik & riwayat lengkap',
            icon: Icons.show_chart_rounded, expanded: true, onPressed: () => bukaPerkembangan(context, b.id)),
        const SizedBox(height: AppSpacing.gapLg),
        const SectionTitle('Kunjungan terakhir'),
        const SizedBox(height: AppSpacing.gapXs),
        AppCard(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              for (final x in riw.reversed.take(2))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Container(width: 8, height: 8, decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${fPendek(x.tanggal)} · ${x.umurBulan} bln', style: AppText.bodySm.copyWith(fontWeight: FontWeight.w700)),
                            Text(ringkasUkuran(x), style: AppText.caption.copyWith(fontSize: 11)),
                          ],
                        ),
                      ),
                      StatusChip.gizi(x.ringkas, compact: true),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// "BB 11,2 kg · TB 86,5 cm · LK 47,0 cm · LiLA 15,0 cm"
String ringkasUkuran(Kunjungan x) => [
      'BB ${n1(x.berat)} kg',
      'TB ${n1(x.tinggi)} cm',
      if (x.lingkarKepala != null) 'LK ${n1(x.lingkarKepala!)} cm',
      if (x.lingkarLengan != null) 'LiLA ${n1(x.lingkarLengan!)} cm',
    ].join(' · ');
