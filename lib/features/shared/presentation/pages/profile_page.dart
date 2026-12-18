import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/gizi/status_gizi.dart';
import '../../../../core/theme/app_layout.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../core/widgets/posy_widgets.dart';
import '../../../../data/app_state.dart';
import '../../../midwife/presentation/pages/manage_kader_page.dart';
import '../widgets/bersama.dart';
import 'change_password_page.dart';

/// Profil: data akun, ringkasan layanan, ganti kata sandi, keluar.
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final u = app.saya;
    if (u == null) return const SizedBox.shrink();
    final judul = switch (u.peran) {
      Peran.kader => 'Profil Kader',
      Peran.bidan => 'Profil Bidan',
      Peran.orangTua => 'Profil',
    };
    final anak = u.peran == Peran.orangTua ? app.anakSaya : const <Balita>[];
    final unit = u.peran == Peran.bidan
        ? '${app.pengaturan.puskesmas} · ${app.namaPosyandu}'
        : app.namaPosyandu;

    return AppScaffold(
      children: [
        PageHeading(title: judul),
        const SizedBox(height: AppSpacing.gapLg),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  AppAvatar(initial: u.inisial, size: 60),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(u.nama, style: AppText.h2),
                        const SizedBox(height: 2),
                        Text(u.peran.label, style: AppText.caption.copyWith(
                          color: AppColors.deepOrange,
                          fontWeight: FontWeight.w600,
                        )),
                        Text('$unit · ${fHp(u.noHp)}', style: AppText.caption),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.gapSm),
              if (u.peran == Peran.orangTua)
                Row(
                  children: [
                    Text('Anak terhubung:', style: AppText.caption),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final c in anak)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: AppColors.tint,
                                borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                              ),
                              child: Text(
                                c.namaDepan,
                                style: AppText.caption.copyWith(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.deepOrange,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                )
              else
                const StatusChip('Petugas aktif', Nada.baik, compact: true),
            ],
          ),
        ),
        if (u.peran != Peran.orangTua) ...[
          const SizedBox(height: AppSpacing.gapLg),
          const SectionTitle('Ringkasan layanan'),
          const SizedBox(height: AppSpacing.gapXs),
          Row(
            children: u.peran == Peran.kader
                ? [
                    Expanded(child: StatTile(value: '${app.orangTua.length}', label: 'keluarga')),
                    const SizedBox(width: 8),
                    Expanded(child: StatTile(value: '${app.data.kunjungan.length}', label: 'kunjungan')),
                    const SizedBox(width: 8),
                    Expanded(child: StatTile(value: '${app.jadwalMendatang.length}', label: 'jadwal')),
                  ]
                : [
                    Expanded(child: StatTile(value: '${app.semuaBalita.length}', label: 'balita')),
                    const SizedBox(width: 8),
                    Expanded(child: StatTile(value: '${app.kader.where((k) => k.aktif).length}', label: 'kader aktif')),
                    const SizedBox(width: 8),
                    Expanded(child: StatTile(value: '${app.artikelTerbit.length}', label: 'artikel terbit')),
                  ],
          ),
        ],
        const SizedBox(height: AppSpacing.gapLg),
        const SectionTitle('Akun & preferensi'),
        const SizedBox(height: AppSpacing.gapXs),
        if (u.peran == Peran.bidan)
          _MenuTile(
            icon: Icons.badge_outlined,
            title: 'Kelola akun kader',
            subtitle: 'Buat, aktifkan atau nonaktifkan kader',
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ManageKaderPage())),
          ),
        _MenuTile(
          icon: Icons.notifications_none_rounded,
          title: 'Notifikasi',
          subtitle: switch (u.peran) {
            Peran.orangTua => 'Pengingat jadwal, hasil penimbangan, artikel',
            Peran.bidan => 'Peringatan gizi buruk',
            Peran.kader => 'Kabar dari aplikasi',
          },
          onTap: () => bukaNotifikasi(context),
        ),
        _MenuTile(
          icon: Icons.lock_outline_rounded,
          title: 'Ganti kata sandi',
          subtitle: 'Perbarui kata sandi akun',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ChangePasswordPage()),
          ),
        ),
        _MenuTile(
          icon: Icons.info_outline_rounded,
          title: 'Tentang PosyTrace',
          subtitle: 'Versi 1.0',
          onTap: () => tampilkanTentang(context),
        ),
        const SizedBox(height: AppSpacing.gapSm),
        _MenuTile(
          icon: Icons.logout_rounded,
          title: 'Keluar',
          danger: true,
          onTap: () => _confirmLogout(context),
        ),
        if (app.modeContoh) ...[
          const SizedBox(height: AppSpacing.gapSm),
          const InfoNote('Mode contoh: data tidak disimpan ke server dan kembali seperti semula saat aplikasi dibuka ulang.'),
        ],
        const SizedBox(height: AppSpacing.gapLg),
        Center(child: Text('PosyTrace v1.0', style: AppText.caption)),
      ],
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final ok = await konfirmasi(
      context,
      judul: 'Keluar dari akun?',
      pesan: 'Anda perlu masuk kembali untuk membuka data posyandu.',
      ya: 'Keluar',
      bahaya: true,
    );
    if (!ok || !context.mounted) return;
    final nav = Navigator.of(context);
    await context.appBaca.keluar();
    nav.pushNamedAndRemoveUntil('/login', (route) => false);
  }
}

class _MenuTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final bool danger;

  const _MenuTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.danger = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = danger ? AppColors.danger : AppColors.textPrimary;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AppCard(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Row(
          children: [
            Icon(icon, size: 20, color: danger ? AppColors.danger : AppColors.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppText.bodySm.copyWith(color: color, fontWeight: FontWeight.w600)),
                  if (subtitle != null) Text(subtitle!, style: AppText.caption.copyWith(fontSize: 12)),
                ],
              ),
            ),
            if (!danger) ...[
              const SizedBox(width: 6),
              const Icon(Icons.chevron_right_rounded,
                  size: 20, color: AppColors.textMuted),
            ],
          ],
        ),
      ),
    );
  }
}
