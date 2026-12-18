import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/gizi/status_gizi.dart';
import '../../../../core/theme/app_layout.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../core/widgets/posy_widgets.dart';
import '../../../../data/app_state.dart';
import '../../../kader/presentation/pages/parent_detail_page.dart' show resetSandiAkun;

/// Kelola Akun Kader: bidan membuat, menonaktifkan dan mereset akun kader.
class ManageKaderPage extends StatelessWidget {
  const ManageKaderPage({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final kader = app.kader;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const AppBarHeader(title: 'Kelola Akun Kader'),
      body: ListView(
        padding: AppSpacing.pagePadding,
        children: [
          InfoNote(
            'Akun kader hanya dibuat oleh bidan, terikat ke ${app.namaPosyandu}, dan memakai kata sandi sementara.',
          ),
          const SizedBox(height: AppSpacing.gapMd),
          if (kader.isEmpty)
            const EmptyState(
              icon: Icons.badge_outlined,
              title: 'Belum ada kader',
              subtitle: 'Buat akun kader agar pencatatan posyandu bisa dimulai.',
            ),
          for (final k in kader)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AppCard(
                padding: const EdgeInsets.all(14),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => KaderDetailPage(idKader: k.id))),
                child: Row(
                  children: [
                    AppAvatar(initial: k.inisial),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(k.nama, style: AppText.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                          Text(
                            k.sudahMasuk ? 'Kader · ${fHp(k.noHp)}' : 'Kader · belum masuk',
                            style: AppText.caption,
                          ),
                        ],
                      ),
                    ),
                    _ActiveSwitch(active: k.aktif, onChanged: (v) => ubahStatusKader(context, k, v)),
                  ],
                ),
              ),
            ),
          const SizedBox(height: AppSpacing.gapSm),
          AppButton(
            'Buat Akun Kader',
            icon: Icons.add_rounded,
            expanded: true,
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const KaderFormPage())),
          ),
        ],
      ),
    );
  }
}

/// Konfirmasi lalu ubah status aktif kader.
Future<void> ubahStatusKader(BuildContext context, Pengguna k, bool aktif) async {
  final ok = await konfirmasi(
    context,
    judul: aktif ? 'Aktifkan ${k.nama}?' : 'Nonaktifkan ${k.nama}?',
    pesan: aktif
        ? 'Kader bisa masuk dan mencatat kunjungan lagi.'
        : 'Kader tidak bisa masuk sampai diaktifkan kembali. Data yang sudah dicatat tetap tersimpan.',
    ya: aktif ? 'Aktifkan' : 'Nonaktifkan',
    bahaya: !aktif,
  );
  if (!ok || !context.mounted) return;
  await lakukan(
    context,
    () => context.appBaca.setAktif(k, aktif),
    berhasil: aktif ? 'Akun ${k.namaPendek} aktif kembali.' : 'Akun ${k.namaPendek} dinonaktifkan.',
  );
}

class _ActiveSwitch extends StatelessWidget {
  final bool active;
  final ValueChanged<bool> onChanged;

  const _ActiveSwitch({required this.active, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Transform.scale(
          scale: 0.8,
          child: Switch(
            value: active,
            onChanged: onChanged,
            activeThumbColor: AppColors.white,
            activeTrackColor: AppColors.statusNormal,
            inactiveThumbColor: AppColors.white,
            inactiveTrackColor: AppColors.textMuted,
          ),
        ),
        Text(
          active ? 'Aktif' : 'Nonaktif',
          style: AppText.caption.copyWith(
            fontSize: 10,
            color: active ? AppColors.statusNormal : AppColors.textMuted,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

/// Form akun kader baru.
class KaderFormPage extends StatefulWidget {
  const KaderFormPage({super.key});

  @override
  State<KaderFormPage> createState() => _KaderFormPageState();
}

class _KaderFormPageState extends State<KaderFormPage> {
  final _nama = TextEditingController();
  final _hp = TextEditingController();
  String? _error;
  bool _memuat = false;

  @override
  void dispose() {
    _nama.dispose();
    _hp.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    final app = context.appBaca;
    final hp = normalisasiHp(_hp.text);
    String? e;
    if (_nama.text.trim().length < 3) {
      e = 'Isi nama kader.';
    } else if (!hpValid(hp)) {
      e = 'Nomor HP diawali 08, 10–14 digit.';
    } else if (app.data.pengguna.any((p) => p.noHp == hp)) {
      e = 'Nomor HP ini sudah dipakai akun lain.';
    }
    setState(() => _error = e);
    if (e != null) return;
    FocusScope.of(context).unfocus();
    setState(() => _memuat = true);
    try {
      final nama = _nama.text.trim();
      final akun = await app.buatKader(nama: nama, noHp: hp);
      if (!mounted) return;
      await tampilkanSandiSementara(context, nama: nama, noHp: hp, sandi: akun.sandiSementara, judul: 'Akun kader dibuat');
      if (mounted) Navigator.pop(context);
    } on PesanGagal catch (g) {
      if (mounted) setState(() => _error = g.pesan);
    } catch (_) {
      if (mounted) setState(() => _error = 'Gagal menyimpan. Periksa koneksi internet lalu coba lagi.');
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const AppBarHeader(title: 'Buat Akun Kader'),
      body: ListView(
        padding: AppSpacing.pagePadding,
        children: [
          AppTextField(label: 'Nama Kader', hint: 'Nama lengkap', controller: _nama, icon: Icons.person_outline_rounded),
          const SizedBox(height: AppSpacing.gapMd),
          AppTextField(
            label: 'Nomor HP (untuk masuk)',
            hint: 'contoh: 0812 3456 7890',
            controller: _hp,
            icon: Icons.phone_outlined,
            keyboardType: TextInputType.phone,
          ),
          const SizedBox(height: AppSpacing.gapSm),
          const InfoNote('Kata sandi sementara dibuat otomatis dan wajib diganti saat kader pertama kali masuk.'),
          if (_error != null) ...[
            const SizedBox(height: AppSpacing.gapSm),
            Text(_error!, style: AppText.caption.copyWith(color: AppColors.danger)),
          ],
          const SizedBox(height: AppSpacing.gapLg),
          AppButton(_memuat ? 'Menyimpan…' : 'Buat akun', expanded: true, onPressed: _memuat ? null : _simpan),
        ],
      ),
    );
  }
}

/// Detail kader: status aktif, ubah nama, reset kata sandi.
class KaderDetailPage extends StatelessWidget {
  final String idKader;
  const KaderDetailPage({super.key, required this.idKader});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final k = app.pengguna(idKader);
    if (k == null) {
      return const AppScaffold(appBar: AppBarHeader(title: 'Detail Kader'), children: [InfoNote('Data tidak ditemukan.')]);
    }
    final dicatat = app.data.kunjungan.where((v) => v.idKader == k.id).length;
    final jadwal = app.data.jadwal.where((j) => j.idKader == k.id).length;
    return AppScaffold(
      appBar: AppBarHeader(
        title: 'Detail Kader',
        action: IconButton(
          tooltip: 'Ubah nama',
          onPressed: () => _ubahNama(context, k),
          icon: const Icon(Icons.edit_outlined, size: 20, color: AppColors.deepOrange),
        ),
      ),
      children: [
        AppCard(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              AppAvatar(initial: k.inisial, size: 52),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(k.nama, style: AppText.h3),
                    Text('Kader · ${app.namaPosyandu}', style: AppText.caption),
                    Text(fHp(k.noHp), style: AppText.caption),
                  ],
                ),
              ),
              k.aktif ? StatusChip('Aktif', Nada.baik) : const NeutralChip('Nonaktif'),
            ],
          ),
        ),
        if (!k.sudahMasuk) ...[
          const SizedBox(height: AppSpacing.gapSm),
          const InfoNote(
            'Belum pernah masuk. Sampaikan kata sandi sementara kepada kader, atau buat yang baru di bawah.',
            tinted: true,
          ),
        ],
        const SizedBox(height: AppSpacing.gapMd),
        Row(
          children: [
            Expanded(child: StatTile(value: '$dicatat', label: 'Kunjungan dicatat')),
            const SizedBox(width: 12),
            Expanded(child: StatTile(value: '$jadwal', label: 'Jadwal dibuat')),
          ],
        ),
        const SizedBox(height: AppSpacing.gapLg),
        AppCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Status akun', style: AppText.title),
              const SizedBox(height: 4),
              Text(
                k.aktif
                    ? 'Aktif. Kader bisa masuk, mencatat kunjungan dan mengelola jadwal.'
                    : 'Nonaktif. Kader tidak bisa masuk sampai diaktifkan kembali.',
                style: AppText.caption,
              ),
              const SizedBox(height: AppSpacing.gapSm),
              AppButton(
                k.aktif ? 'Nonaktifkan akun' : 'Aktifkan akun',
                expanded: true,
                variant: k.aktif ? AppButtonVariant.danger : AppButtonVariant.primary,
                onPressed: () => ubahStatusKader(context, k, !k.aktif),
              ),
              const SizedBox(height: AppSpacing.gapSm),
              AppButton('Reset kata sandi', expanded: true, variant: AppButtonVariant.ghost, onPressed: () => resetSandiAkun(context, k)),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _ubahNama(BuildContext context, Pengguna k) async {
    final c = TextEditingController(text: k.nama);
    final ok = await tampilkanLembar<bool>(
      context,
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Ubah nama kader', style: AppText.h2),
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
    if (ok != true || !context.mounted || nama.length < 3 || nama == k.nama) return;
    await lakukan(context, () => context.appBaca.ubahNama(k, nama), berhasil: 'Nama diperbarui.');
  }
}
