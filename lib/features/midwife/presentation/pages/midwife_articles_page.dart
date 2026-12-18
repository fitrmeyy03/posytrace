import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/app_layout.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../core/widgets/posy_widgets.dart';
import '../../../../data/app_state.dart';
import '../../../shared/presentation/widgets/bersama.dart';
import 'add_article_page.dart';

/// Artikel Saya: artikel terbit dan draf beserta jumlah pembaca.
class MidwifeArticlesPage extends StatelessWidget {
  const MidwifeArticlesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final daftar = [...app.artikelDraf, ...app.artikelTerbit];
    return AppScaffold(
      children: [
        PageHeading(
          title: 'Artikel Saya',
          subtitle: '${app.artikelTerbit.length} terbit · ${app.artikelDraf.length} draf',
          action: TextButton(
            onPressed: () => bukaFormArtikel(context),
            child: Text('+ Tulis', style: AppText.bodySm.copyWith(fontWeight: FontWeight.w700, color: AppColors.deepOrange)),
          ),
        ),
        const SizedBox(height: AppSpacing.gapMd),
        if (daftar.isEmpty)
          const EmptyState(
            icon: Icons.menu_book_outlined,
            title: 'Belum ada artikel',
            subtitle: 'Tulis artikel edukasi gizi, PMT, imunisasi atau stimulasi untuk orang tua.',
          ),
        for (final a in daftar)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: AppCard(
              padding: const EdgeInsets.all(12),
              onTap: () => _aksi(context, a),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: SizedBox(width: 56, height: 56, child: SampulArtikel(a, kecil: true)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(a.judul, style: AppText.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            _StatusTag(published: a.terbit),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                a.terbit
                                    ? '${a.kategori} · ${fPendek(a.tanggalTerbit ?? app.hariIni)} · dibaca ${a.dibaca}'
                                    : '${a.kategori} · Belum terlihat orang tua',
                                style: AppText.caption,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
                ],
              ),
            ),
          ),
        const SizedBox(height: AppSpacing.gapXs),
        const InfoNote('Artikel terbit langsung muncul di menu Artikel orang tua dan terkirim sebagai notifikasi.'),
      ],
    );
  }

  Future<void> _aksi(BuildContext context, Artikel a) async {
    final pilih = await tampilkanLembar<String>(
      context,
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(a.judul, style: AppText.h3),
          const SizedBox(height: 4),
          Text(a.terbit ? 'Terbit · dibaca ${a.dibaca} orang tua' : 'Draf · belum terlihat orang tua', style: AppText.caption),
          const SizedBox(height: 16),
          AppButton('Baca artikel', expanded: true, icon: Icons.visibility_outlined, onPressed: () => Navigator.pop(ctx, 'baca')),
          const SizedBox(height: 8),
          AppButton.secondary('Ubah artikel', expanded: true, icon: Icons.edit_outlined, onPressed: () => Navigator.pop(ctx, 'ubah')),
          const SizedBox(height: 8),
          AppButton('Hapus artikel', expanded: true, variant: AppButtonVariant.danger, icon: Icons.delete_outline_rounded,
              onPressed: () => Navigator.pop(ctx, 'hapus')),
        ],
      ),
    );
    if (!context.mounted || pilih == null) return;
    switch (pilih) {
      case 'baca':
        bukaArtikel(context, a.id);
      case 'ubah':
        bukaFormArtikel(context, artikel: a);
      case 'hapus':
        final ok = await konfirmasi(
          context,
          judul: 'Hapus artikel ini?',
          pesan: a.terbit
              ? 'Artikel hilang dari menu Artikel orang tua. Tindakan ini tidak bisa dibatalkan.'
              : 'Draf akan dihapus dan tidak bisa dikembalikan.',
          ya: 'Hapus',
          bahaya: true,
        );
        if (ok && context.mounted) {
          await lakukan(context, () => context.appBaca.hapusArtikel(a.id), berhasil: 'Artikel dihapus.');
        }
    }
  }
}

class _StatusTag extends StatelessWidget {
  final bool published;
  const _StatusTag({required this.published});

  @override
  Widget build(BuildContext context) {
    final color = published ? AppColors.statusNormal : AppColors.statusUnder;
    final bg = published ? AppColors.statusNormalBg : AppColors.statusUnderBg;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(AppSpacing.radiusPill)),
      child: Text(
        published ? 'Terbit' : 'Draf',
        style: AppText.caption.copyWith(fontSize: 11, fontWeight: FontWeight.w700, color: color),
      ),
    );
  }
}
