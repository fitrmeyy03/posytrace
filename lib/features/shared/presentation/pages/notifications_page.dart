import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/app_layout.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../core/widgets/posy_widgets.dart';
import '../../../../data/app_state.dart';
import '../../../parent/presentation/pages/schedule_page.dart';
import '../widgets/bersama.dart';

/// Daftar notifikasi pengguna yang sedang masuk.
class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final semua = app.notifikasiSaya;
    final baru = semua.where((n) => !n.sudahDibaca).toList();
    final lama = semua.where((n) => n.sudahDibaca).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBarHeader(
        title: 'Notifikasi',
        action: baru.isEmpty
            ? null
            : TextButton(
                onPressed: () => lakukan(context, app.tandaiSemuaDibaca),
                child: Text('Tandai dibaca', style: AppText.caption.copyWith(fontWeight: FontWeight.w700, color: AppColors.deepOrange)),
              ),
      ),
      body: ListView(
        padding: AppSpacing.pagePadding,
        children: [
          Text('${baru.length} baru', style: AppText.caption),
          const SizedBox(height: AppSpacing.gapSm),
          if (baru.isNotEmpty) ...[
            Text('BARU', style: AppText.label.copyWith(fontSize: 10)),
            const SizedBox(height: 6),
            for (final n in baru) _NotifTile(n),
          ],
          if (lama.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.gapSm),
            Text('SEBELUMNYA', style: AppText.label.copyWith(fontSize: 10)),
            const SizedBox(height: 6),
            for (final n in lama) _NotifTile(n),
          ],
          if (semua.isEmpty)
            const EmptyState(
              icon: Icons.notifications_none_rounded,
              title: 'Belum ada notifikasi',
              subtitle: 'Kabar penting dari posyandu akan muncul di sini.',
            ),
        ],
      ),
    );
  }
}

class _NotifTile extends StatelessWidget {
  final Notifikasi n;
  const _NotifTile(this.n);

  @override
  Widget build(BuildContext context) {
    final bahaya = n.jenis == JenisNotifikasi.giziBuruk;
    final ikon = switch (n.jenis) {
      JenisNotifikasi.giziBuruk => Icons.warning_amber_rounded,
      JenisNotifikasi.artikelBaru => Icons.menu_book_outlined,
      _ => Icons.event_outlined,
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AppCard(
        onTap: () => _buka(context),
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: bahaya ? AppColors.statusSevereBg : AppColors.tint,
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              ),
              child: Icon(ikon, size: 20, color: bahaya ? AppColors.statusSevere : AppColors.deepOrange),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(n.judul, style: AppText.title)),
                      if (!n.sudahDibaca)
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                        ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(n.pesan, style: AppText.caption.copyWith(height: 1.4)),
                  const SizedBox(height: 2),
                  Text(fWaktuNotif(n.dibuatPada, context.app.sekarang), style: AppText.caption.copyWith(fontSize: 11, color: AppColors.textMuted)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _buka(BuildContext context) async {
    final app = context.appBaca;
    if (!n.sudahDibaca) await lakukan(context, () => app.tandaiDibaca(n));
    if (!context.mounted) return;
    final ortu = app.saya?.peran == Peran.orangTua;
    final aksi = switch (n.jenis) {
      JenisNotifikasi.giziBuruk => ortu ? 'Lihat perkembangan' : 'Lihat detail balita',
      JenisNotifikasi.artikelBaru => 'Baca artikel',
      _ => 'Lihat jadwal',
    };
    await tampilkanLembar<void>(
      context,
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            switch (n.jenis) {
              JenisNotifikasi.giziBuruk => 'PERINGATAN',
              JenisNotifikasi.artikelBaru => 'ARTIKEL',
              _ => 'JADWAL',
            },
            style: AppText.label.copyWith(fontSize: 10, color: AppColors.deepOrange),
          ),
          const SizedBox(height: 4),
          Text(n.judul, style: AppText.h2),
          const SizedBox(height: 6),
          Text(n.pesan, style: AppText.caption.copyWith(height: 1.5)),
          const SizedBox(height: 4),
          Text(fWaktuNotif(n.dibuatPada, context.app.sekarang), style: AppText.caption.copyWith(fontSize: 11, color: AppColors.textMuted)),
          const SizedBox(height: 16),
          AppButton(aksi, expanded: true, onPressed: () {
            Navigator.pop(ctx);
            _ikuti(context, ortu);
          }),
          const SizedBox(height: 8),
          AppButton('Tutup', expanded: true, variant: AppButtonVariant.ghost, onPressed: () => Navigator.pop(ctx)),
        ],
      ),
    );
  }

  void _ikuti(BuildContext context, bool ortu) {
    final app = context.appBaca;
    switch (n.jenis) {
      case JenisNotifikasi.giziBuruk:
        final k = n.idKunjungan == null ? null : app.kunjunganById(n.idKunjungan!);
        if (k == null || app.balitaById(k.idBalita) == null) {
          showAppSnackBar(context, 'Data balita tidak ditemukan.');
          return;
        }
        ortu ? bukaPerkembangan(context, k.idBalita) : bukaDetailBalita(context, k.idBalita);
      case JenisNotifikasi.artikelBaru:
        if (n.idArtikel == null || app.artikelById(n.idArtikel!) == null) {
          showAppSnackBar(context, 'Artikel sudah dihapus.');
          return;
        }
        bukaArtikel(context, n.idArtikel!);
      case JenisNotifikasi.jadwalBaru:
      case JenisNotifikasi.pengingatJadwal:
        Navigator.push(context, MaterialPageRoute(builder: (_) => const SchedulePage(denganKembali: true)));
    }
  }
}
