import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/app_layout.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../core/widgets/posy_widgets.dart';
import '../../../../data/app_state.dart';

/// Jadwal Posyandu untuk orang tua: jadwal berikutnya, mendatang, riwayat.
class SchedulePage extends StatefulWidget {
  /// true bila dibuka dari notifikasi (ada tombol kembali).
  final bool denganKembali;
  const SchedulePage({super.key, this.denganKembali = false});

  @override
  State<SchedulePage> createState() => _SchedulePageState();
}

class _SchedulePageState extends State<SchedulePage> {
  bool _semua = false;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final mendatang = app.jadwalMendatang;
    final nx = mendatang.firstOrNull;
    final sisa = mendatang.skip(1).toList();
    final lewat = app.jadwalSelesai;
    final tampil = _semua ? lewat : lewat.take(2).toList();

    return AppScaffold(
      appBar: widget.denganKembali ? const AppBarHeader(title: 'Jadwal Posyandu') : null,
      children: [
        if (!widget.denganKembali) ...[
          const PageHeading(title: 'Jadwal posyandu', subtitle: 'Jadwal penimbangan dan penyuluhan'),
          const SizedBox(height: AppSpacing.gapMd),
        ],
        if (nx != null)
          KartuJadwalBerikutnya(jadwal: nx, besar: true)
        else
          const InfoNote('Belum ada jadwal posyandu berikutnya.'),
        const SizedBox(height: AppSpacing.gapLg),
        Row(
          children: [
            Text('Jadwal mendatang', style: AppText.h3),
            const Spacer(),
            Text('${sisa.length} JADWAL', style: AppText.label.copyWith(fontSize: 10, color: AppColors.textMuted)),
          ],
        ),
        const SizedBox(height: AppSpacing.gapSm),
        if (sisa.isEmpty) Text('Belum ada jadwal lain.', style: AppText.caption),
        for (final j in sisa)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _BarisJadwal(jadwal: j),
          ),
        const SizedBox(height: AppSpacing.gapMd),
        Text('Riwayat jadwal', style: AppText.h3),
        const SizedBox(height: AppSpacing.gapSm),
        if (lewat.isEmpty) Text('Belum ada jadwal yang lewat.', style: AppText.caption),
        for (final j in tampil)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _BarisJadwal(jadwal: j, selesai: true),
          ),
        if (lewat.length > 2)
          Center(
            child: TextButton(
              onPressed: () => setState(() => _semua = !_semua),
              child: Text(_semua ? 'Tampilkan lebih sedikit' : 'Lihat semua riwayat',
                  style: AppText.bodySm.copyWith(fontWeight: FontWeight.w700, color: AppColors.deepOrange)),
            ),
          ),
      ],
    );
  }
}

/// Kartu oranye jadwal terdekat (beranda dan halaman jadwal orang tua).
class KartuJadwalBerikutnya extends StatelessWidget {
  final Jadwal jadwal;
  final bool besar;
  final VoidCallback? onTap;
  const KartuJadwalBerikutnya({super.key, required this.jadwal, this.besar = false, this.onTap});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final hariIni = samaHari(jadwal.tanggal, app.hariIni);
    final label = hariIni
        ? (besar ? 'HARI INI' : 'POSYANDU HARI INI')
        : (besar ? 'JADWAL BERIKUTNYA' : 'KUNJUNGAN BERIKUTNYA');
    return Material(
      color: AppColors.deepOrange,
      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: AppText.label.copyWith(fontSize: 10, color: const Color(0xFFFFE3CC))),
                    const SizedBox(height: 4),
                    Text(fPanjang(jadwal.tanggal), style: AppText.h3.copyWith(color: AppColors.white)),
                    const SizedBox(height: 2),
                    Text(
                      '${jadwal.jamMulai} – ${jadwal.jamSelesai} · ${jadwal.lokasi}',
                      style: AppText.caption.copyWith(fontSize: 11, fontWeight: FontWeight.w500, color: const Color(0xFFFFE9D8)),
                    ),
                    if (besar)
                      Text(
                        jadwal.kegiatan,
                        style: AppText.caption.copyWith(fontSize: 11, fontWeight: FontWeight.w500, color: const Color(0xFFFFE9D8)),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                width: besar ? 54 : 46,
                height: besar ? 54 : 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.white.withValues(alpha: 0.18)),
                child: Text('${jadwal.tanggal.day}', style: AppText.h2.copyWith(color: AppColors.white)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BarisJadwal extends StatelessWidget {
  final Jadwal jadwal;
  final bool selesai;
  const _BarisJadwal({required this.jadwal, this.selesai = false});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          LencanaTanggal(jadwal.tanggal, selesai: selesai),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(fPanjang(jadwal.tanggal), style: AppText.title.copyWith(fontSize: 14)),
                const SizedBox(height: 2),
                Text(
                  selesai ? 'Sudah dilaksanakan' : '${jadwal.jamMulai} – ${jadwal.jamSelesai} · ${jadwal.lokasi}',
                  style: AppText.caption.copyWith(fontSize: 11),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          selesai ? const Lencana.selesai() : const Lencana.terjadwal(),
        ],
      ),
    );
  }
}
