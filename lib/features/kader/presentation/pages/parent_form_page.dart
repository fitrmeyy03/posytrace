import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/app_layout.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../core/widgets/posy_widgets.dart';
import '../../../../data/app_state.dart';

/// Tambah keluarga: akun orang tua beserta 1–3 balita.
/// Dengan [idOrangTua], form hanya menghubungkan satu balita baru.
class ParentFormPage extends StatefulWidget {
  final String? idOrangTua;
  const ParentFormPage({super.key, this.idOrangTua});

  @override
  State<ParentFormPage> createState() => _ParentFormPageState();
}

class _BlokBalita {
  final nama = TextEditingController();
  DateTime? lahir;
  int jk = 0; // 0 perempuan, 1 laki-laki
}

class _ParentFormPageState extends State<ParentFormPage> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final List<_BlokBalita> _blok = [_BlokBalita()];
  String? _error;
  bool _memuat = false;

  bool get _hubungkan => widget.idOrangTua != null;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    for (final b in _blok) {
      b.nama.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate(_BlokBalita b) async {
    final hariIni = context.appBaca.hariIni;
    final picked = await showDatePicker(
      context: context,
      initialDate: b.lahir ?? tambahBulan(hariIni, -12),
      firstDate: tambahBulan(hariIni, -60),
      lastDate: hariIni,
      helpText: 'Tanggal lahir balita',
    );
    if (picked != null) setState(() => b.lahir = picked);
  }

  Future<void> _save() async {
    final app = context.appBaca;
    final hp = normalisasiHp(_phone.text);
    String? e;
    if (!_hubungkan && _name.text.trim().length < 3) {
      e = 'Isi nama orang tua.';
    } else if (!_hubungkan && !hpValid(hp)) {
      e = 'Nomor HP diawali 08, 10–14 digit.';
    } else if (!_hubungkan && app.data.pengguna.any((p) => p.noHp == hp)) {
      e = 'Nomor HP ini sudah dipakai akun lain.';
    } else {
      for (var i = 0; i < _blok.length; i++) {
        if (_blok[i].nama.text.trim().length < 2) {
          e = 'Isi nama balita ${i + 1}.';
          break;
        }
        if (_blok[i].lahir == null) {
          e = 'Pilih tanggal lahir balita ${i + 1}.';
          break;
        }
      }
    }
    setState(() => _error = e);
    if (e != null) return;
    FocusScope.of(context).unfocus();
    setState(() => _memuat = true);
    final balita = [
      for (final b in _blok)
        Balita(
          id: '',
          idOrangTua: widget.idOrangTua ?? '',
          nama: b.nama.text.trim(),
          jenisKelamin: b.jk == 0 ? 'P' : 'L',
          tanggalLahir: tanggalSaja(b.lahir!),
        ),
    ];
    try {
      if (_hubungkan) {
        await app.simpanBalita(balita.single);
        if (!mounted) return;
        showAppSnackBar(context, 'Balita terhubung.');
        Navigator.pop(context);
      } else {
        final nama = _name.text.trim();
        final akun = await app.tambahKeluarga(namaOrangTua: nama, noHp: hp, balita: balita);
        if (!mounted) return;
        await tampilkanSandiSementara(context, nama: nama, noHp: hp, sandi: akun.sandiSementara, judul: 'Keluarga tersimpan');
        if (mounted) Navigator.pop(context);
      }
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
    final app = context.app;
    final ortu = _hubungkan ? app.pengguna(widget.idOrangTua!) : null;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBarHeader(title: _hubungkan ? 'Hubungkan Balita' : 'Tambah Keluarga'),
      body: ListView(
        padding: AppSpacing.pagePadding,
        children: [
          if (_hubungkan)
            Text('Balita baru untuk ${ortu?.nama ?? 'orang tua ini'}.', style: AppText.body.copyWith(color: AppColors.textSecondary))
          else ...[
            Text('Satu akun orang tua untuk satu atau beberapa balita.', style: AppText.body.copyWith(color: AppColors.textSecondary)),
            const SizedBox(height: AppSpacing.gapLg),
            Text('DATA ORANG TUA', style: AppText.label.copyWith(color: AppColors.deepOrange)),
            const SizedBox(height: AppSpacing.gapSm),
            AppTextField(label: 'Nama Orang Tua', hint: 'Nama lengkap', controller: _name, icon: Icons.person_outline_rounded),
            const SizedBox(height: AppSpacing.gapMd),
            AppTextField(
              label: 'Nomor HP (untuk masuk)',
              hint: 'contoh: 0812 3456 7890',
              controller: _phone,
              icon: Icons.phone_outlined,
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: AppSpacing.gapSm),
            const InfoNote('Kata sandi sementara dibuat otomatis dan wajib diganti saat orang tua pertama kali masuk.'),
          ],
          const SizedBox(height: AppSpacing.gapLg),
          Text('DATA BALITA', style: AppText.label.copyWith(color: AppColors.deepOrange)),
          if (!_hubungkan) ...[
            const SizedBox(height: 2),
            Text('Isi satu balita dulu. Tambah balita lain bila perlu.', style: AppText.caption),
          ],
          const SizedBox(height: AppSpacing.gapSm),
          for (var i = 0; i < _blok.length; i++) ...[
            _kartuBalita(i),
            const SizedBox(height: AppSpacing.gapSm),
          ],
          if (!_hubungkan && _blok.length < 3)
            AppButton('Tambah balita',
                icon: Icons.add_rounded,
                expanded: true,
                variant: AppButtonVariant.ghost,
                onPressed: () => setState(() => _blok.add(_BlokBalita()))),
          if (_error != null) ...[
            const SizedBox(height: AppSpacing.gapSm),
            Text(_error!, style: AppText.caption.copyWith(color: AppColors.danger)),
          ],
          const SizedBox(height: AppSpacing.gapLg),
          AppButton(
            _memuat ? 'Menyimpan…' : (_hubungkan ? 'Simpan balita' : 'Simpan keluarga'),
            expanded: true,
            onPressed: _memuat ? null : _save,
          ),
        ],
      ),
    );
  }

  Widget _kartuBalita(int i) {
    final b = _blok[i];
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('BALITA ${(i + 1).toString().padLeft(2, '0')}',
                    style: AppText.label.copyWith(fontSize: 10, color: AppColors.deepOrange)),
              ),
              if (i > 0)
                IconButton(
                  tooltip: 'Hapus balita ${i + 1}',
                  onPressed: () => setState(() => _blok.removeAt(i).nama.dispose()),
                  icon: const Icon(Icons.close_rounded, size: 18, color: AppColors.textMuted),
                ),
            ],
          ),
          const SizedBox(height: 6),
          AppTextField(label: 'Nama Balita', hint: 'Nama balita', controller: b.nama, icon: Icons.child_care_outlined),
          const SizedBox(height: AppSpacing.gapMd),
          const FieldLabel('Tanggal Lahir'),
          InkWell(
            onTap: () => _pickDate(b),
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            child: Container(
              height: AppSpacing.touch,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                border: Border.all(color: AppColors.border, width: 1.2),
              ),
              child: Row(
                children: [
                  const Icon(Icons.calendar_today_outlined, size: 18, color: AppColors.primary),
                  const SizedBox(width: 10),
                  Text(
                    b.lahir == null ? 'Pilih tanggal' : fTanggal(b.lahir!),
                    style: b.lahir == null ? AppText.bodySm.copyWith(color: AppColors.textMuted) : AppText.bodySm,
                  ),
                  const Spacer(),
                  const Icon(Icons.expand_more_rounded, color: AppColors.textMuted),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.gapMd),
          const FieldLabel('Jenis Kelamin'),
          SegmentTabs(
            labels: const ['Perempuan', 'Laki-laki'],
            index: b.jk,
            onChanged: (v) => setState(() => b.jk = v),
          ),
        ],
      ),
    );
  }
}
