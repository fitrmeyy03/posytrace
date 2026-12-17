import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/gizi/status_gizi.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_mascot.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../core/widgets/brand_logo.dart';
import '../../../../core/widgets/posy_widgets.dart';
import '../../../../data/app_state.dart';
import '../../../parent/presentation/pages/article_detail_page.dart';
import '../pages/child_detail_page.dart';
import '../pages/growth_chart_page.dart';
import '../pages/notifications_page.dart';

// Navigasi bersama antarperan.

Future<void> bukaDetailBalita(BuildContext context, String idBalita) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => DetailBalitaPage(idBalita: idBalita)));

Future<void> bukaPerkembangan(BuildContext context, String idBalita) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => PerkembanganPage(idBalita: idBalita)));

Future<void> bukaArtikel(BuildContext context, String idArtikel) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => BacaArtikelPage(idArtikel: idArtikel)));

Future<void> bukaNotifikasi(BuildContext context) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsPage()));

Future<void> tampilkanTentang(BuildContext context) {
  final pos = context.appBaca.namaPosyandu;
  return tampilkanLembar<void>(
    context,
    builder: (ctx) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Center(child: AppMascot(size: 72)),
        const SizedBox(height: 10),
        const Center(child: BrandWordmark(fontSize: 22)),
        const SizedBox(height: 8),
        Text(
          'Versi 1.0 · Pemantauan tumbuh kembang balita di $pos.\n'
          'Status gizi mengikuti standar WHO dan Permenkes No. 2 Tahun 2020.',
          textAlign: TextAlign.center,
          style: AppText.caption.copyWith(height: 1.5),
        ),
        const SizedBox(height: 16),
        AppButton('Tutup', expanded: true, variant: AppButtonVariant.ghost, onPressed: () => Navigator.pop(ctx)),
      ],
    ),
  );
}

/// Baris atas beranda: merek + lonceng notifikasi.
class BarisAtasBeranda extends StatelessWidget {
  const BarisAtasBeranda({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text('PosyTrace', style: AppText.h2.copyWith(color: AppColors.deepOrange)),
        ),
        TombolNotifikasi(onPressed: () => bukaNotifikasi(context)),
      ],
    );
  }
}

/// Avatar dengan warna sesuai status gizi terakhir.
class AvatarBalita extends StatelessWidget {
  final Balita balita;
  final Kunjungan? terakhir;
  final double size;
  const AvatarBalita(this.balita, {super.key, this.terakhir, this.size = AppSpacing.avatar});

  @override
  Widget build(BuildContext context) {
    final nada = terakhir?.terberat.nada;
    return AppAvatar(
      initial: balita.inisial,
      size: size,
      background: nada == null || nada == Nada.baik ? AppColors.tint : nada.background,
      foreground: nada == null || nada == Nada.baik ? AppColors.deepOrange : nada.color,
    );
  }
}

/// Baris balita: nama, keterangan, label status ringkas.
class BarisBalita extends StatelessWidget {
  final Balita balita;
  final String? keterangan;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool tampilkanStatus;
  const BarisBalita(this.balita, {super.key, this.keterangan, this.trailing, this.onTap, this.tampilkanStatus = true});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final v = app.terakhir(balita.id);
    final umur = balita.umurPada(app.hariIni);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AppCard(
        onTap: onTap ?? () => bukaDetailBalita(context, balita.id),
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            AvatarBalita(balita, terakhir: v),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(balita.nama, style: AppText.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  Text(
                    keterangan ?? (v == null ? '$umur bulan · belum ditimbang' : '$umur bulan · ${fPendek(v.tanggal)}'),
                    style: AppText.caption,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            trailing ??
                (tampilkanStatus && v != null
                    ? StatusChip.gizi(v.ringkas, compact: true)
                    : const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted)),
          ],
        ),
      ),
    );
  }
}

/// Ringkasan Z-score tiga indikator dalam satu baris.
String barisZ(Kunjungan v) =>
    'BB/U ${fZ(v.z.bbu)} · TB/U ${fZ(v.z.tbu)} · BB/TB ${fZ(v.z.bbtb)}';

/// Lembar detail jadwal untuk kader: hari ini → catat, akan datang →
/// ubah/hapus, sudah lewat → ringkasan pencatatan.
Future<void> lembarJadwalKader(
  BuildContext context,
  Jadwal j, {
  required VoidCallback onCatat,
  required VoidCallback onUbah,
}) {
  return tampilkanLembar<void>(
    context,
    builder: (ctx) => _LembarJadwal(jadwal: j, onCatat: onCatat, onUbah: onUbah),
  );
}

class _LembarJadwal extends StatefulWidget {
  final Jadwal jadwal;
  final VoidCallback onCatat;
  final VoidCallback onUbah;
  const _LembarJadwal({required this.jadwal, required this.onCatat, required this.onUbah});

  @override
  State<_LembarJadwal> createState() => _LembarJadwalState();
}

class _LembarJadwalState extends State<_LembarJadwal> {
  bool _lihat = false;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final j = app.jadwalById(widget.jadwal.id) ?? widget.jadwal;
    final st = j.statusPada(app.hariIni);
    final head = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LencanaTanggal(j.tanggal, selesai: st == StatusJadwal.selesai),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                switch (st) {
                  StatusJadwal.hariIni => 'HARI INI',
                  StatusJadwal.akanDatang => 'TERJADWAL',
                  StatusJadwal.selesai => 'SUDAH DILAKSANAKAN',
                },
                style: AppText.label.copyWith(fontSize: 10, color: AppColors.deepOrange),
              ),
              const SizedBox(height: 2),
              Text(j.kegiatan, style: AppText.h3),
              const SizedBox(height: 2),
              Text('${fPanjang(j.tanggal)}\n${j.jam} · ${j.lokasi}', style: AppText.caption.copyWith(height: 1.45)),
            ],
          ),
        ),
      ],
    );
    final tutup = AppButton('Tutup', expanded: true, variant: AppButtonVariant.ghost, onPressed: () => Navigator.pop(context));
    final children = <Widget>[head, const SizedBox(height: 16)];
    switch (st) {
      case StatusJadwal.hariIni:
        children.addAll([
          AppButton('Catat kunjungan', icon: Icons.add_rounded, expanded: true, onPressed: () {
            Navigator.pop(context);
            widget.onCatat();
          }),
          const SizedBox(height: 8),
          tutup,
        ]);
      case StatusJadwal.akanDatang:
        children.addAll([
          Row(
            children: [
              Expanded(
                child: AppButton.secondary('Ubah', icon: Icons.edit_outlined, expanded: true, onPressed: () {
                  Navigator.pop(context);
                  widget.onUbah();
                }),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: AppButton('Hapus', icon: Icons.delete_outline_rounded, expanded: true, variant: AppButtonVariant.danger,
                    onPressed: () async {
                  final ok = await konfirmasi(context,
                      judul: 'Hapus jadwal ini?',
                      pesan: '${j.kegiatan}, ${fPanjang(j.tanggal)}. Jadwal hilang dari aplikasi orang tua dan pengingatnya dibatalkan.',
                      ya: 'Hapus',
                      bahaya: true);
                  if (!ok || !context.mounted) return;
                  final nav = Navigator.of(context);
                  await lakukan(context, () => app.hapusJadwal(j.id), berhasil: 'Jadwal dihapus.');
                  nav.pop();
                }),
              ),
            ],
          ),
          const SizedBox(height: 8),
          tutup,
        ]);
      case StatusJadwal.selesai:
        final ks = app.tercatatPada(j);
        children.addAll([
          AppCard(
            color: AppColors.statusNormalBg,
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: AppColors.statusNormal),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${ks.length} dari ${app.semuaBalita.length} balita tercatat',
                          style: AppText.title.copyWith(color: AppColors.statusNormal)),
                      Text('Jadwal ini sudah selesai.', style: AppText.caption),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (_lihat)
            for (final b in ks)
              Builder(builder: (_) {
                final v = app.riwayat(b.id).where((k) => samaHari(k.tanggal, j.tanggal)).firstOrNull;
                return BarisBalita(
                  b,
                  keterangan: v == null ? null : '${n1(v.berat)} kg · ${n1(v.tinggi)} cm',
                  onTap: () {
                    Navigator.pop(context);
                    bukaDetailBalita(context, b.id);
                  },
                );
              })
          else if (ks.isNotEmpty)
            AppButton.secondary('Lihat kunjungan', expanded: true, onPressed: () => setState(() => _lihat = true)),
          const SizedBox(height: 8),
          tutup,
        ]);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children);
  }
}
