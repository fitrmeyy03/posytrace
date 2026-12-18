import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/app_layout.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../core/widgets/posy_widgets.dart';
import '../../../../data/app_state.dart';
import '../../../shared/presentation/widgets/bersama.dart';
import 'parent_form_page.dart';

/// Detail orang tua: balita terhubung, ubah nama, reset kata sandi.
class ParentDetailPage extends StatelessWidget {
  final String idOrangTua;
  const ParentDetailPage({super.key, required this.idOrangTua});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = app.pengguna(idOrangTua);
    if (p == null) {
      return const AppScaffold(appBar: AppBarHeader(title: 'Detail Orang Tua'), children: [InfoNote('Data tidak ditemukan.')]);
    }
    final anak = app.balitaMilik(p.id);
    return AppScaffold(
      appBar: AppBarHeader(
        title: 'Detail Orang Tua',
        action: IconButton(
          tooltip: 'Ubah nama',
          onPressed: () => _ubahNama(context, p),
          icon: const Icon(Icons.edit_outlined, size: 20, color: AppColors.deepOrange),
        ),
      ),
      children: [
        AppCard(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              AppAvatar(initial: p.inisial, size: 52),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.nama, style: AppText.h3),
                    Text(fHp(p.noHp), style: AppText.caption),
                  ],
                ),
              ),
              NeutralChip('${anak.length} anak'),
            ],
          ),
        ),
        if (!p.sudahMasuk) ...[
          const SizedBox(height: AppSpacing.gapSm),
          const InfoNote(
            'Belum pernah masuk. Sampaikan kata sandi sementara kepada orang tua, atau buat kata sandi sementara baru di bawah.',
            tinted: true,
          ),
        ],
        const SizedBox(height: AppSpacing.gapLg),
        const SectionTitle('Balita terhubung'),
        const SizedBox(height: AppSpacing.gapSm),
        if (anak.isEmpty)
          AppCard(padding: const EdgeInsets.all(14), child: Text('Belum ada balita.', style: AppText.caption)),
        for (final b in anak)
          BarisBalita(b, keterangan: '${b.jenisKelaminLabel} · ${b.umurPada(app.hariIni)} bulan'),
        AppButton.secondary(
          'Hubungkan balita lain',
          icon: Icons.add_rounded,
          expanded: true,
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => ParentFormPage(idOrangTua: p.id)),
          ),
        ),
        const SizedBox(height: AppSpacing.gapLg),
        const SectionTitle('Keamanan akun'),
        const SizedBox(height: AppSpacing.gapSm),
        AppCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Orang tua lupa kata sandi? Buat kata sandi sementara baru dan sampaikan langsung kepadanya. '
                'Ia wajib menggantinya saat pertama masuk.',
                style: AppText.caption.copyWith(height: 1.5),
              ),
              const SizedBox(height: 12),
              AppButton('Reset kata sandi', expanded: true, variant: AppButtonVariant.danger, onPressed: () => resetSandiAkun(context, p)),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _ubahNama(BuildContext context, Pengguna p) async {
    final c = TextEditingController(text: p.nama);
    final ok = await tampilkanLembar<bool>(
      context,
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Ubah nama orang tua', style: AppText.h2),
          const SizedBox(height: 4),
          Text('Nomor HP tidak bisa diubah karena dipakai untuk masuk.', style: AppText.caption),
          const SizedBox(height: 14),
          AppTextField(label: 'Nama', controller: c, icon: Icons.person_outline_rounded),
          const SizedBox(height: 16),
          AppButton('Simpan', expanded: true, onPressed: () => Navigator.pop(ctx, true)),
        ],
      ),
    );
    final nama = c.text.trim();
    c.dispose();
    if (ok != true || nama.length < 3 || nama == p.nama || !context.mounted) return;
    await lakukan(context, () => context.appBaca.ubahNama(p, nama), berhasil: 'Nama disimpan.');
  }
}

/// Konfirmasi, buat kata sandi sementara baru, lalu tampilkan.
Future<void> resetSandiAkun(BuildContext context, Pengguna p) async {
  final ok = await konfirmasi(
    context,
    judul: 'Reset kata sandi ${p.nama}?',
    pesan: 'Kata sandi lama tidak berlaku lagi. Kata sandi sementara baru akan dibuat dan wajib diganti saat masuk.',
    ya: 'Reset kata sandi',
    bahaya: true,
  );
  if (!ok || !context.mounted) return;
  final sandi = await jalankan(context, () => context.appBaca.resetSandi(p));
  if (sandi == null || !context.mounted) return;
  await tampilkanSandiSementara(context, nama: p.nama, noHp: p.noHp, sandi: sandi, judul: 'Kata sandi baru');
}
