import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/app_state.dart';
import '../constants/app_colors.dart';
import '../gizi/status_gizi.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import 'app_widgets.dart';

/// Gambar sampul artikel: aset bawaan, gambar pilihan bidan (base64),
/// atau sampul default sesuai kategori bila kosong.
class SampulArtikel extends StatelessWidget {
  final Artikel artikel;

  /// true untuk gambar kecil di daftar.
  final bool kecil;
  final BoxFit fit;

  const SampulArtikel(this.artikel, {super.key, this.kecil = false, this.fit = BoxFit.cover});

  static String bannerKategori(String kategori) => switch (kategori) {
        'PMT' => 'assets/images/banner/banner-pmt-1790x840.png',
        'Stimulasi' => 'assets/images/banner/banner-stimulasi-1790x840.png',
        'Imunisasi' => 'assets/images/banner/banner-imunisasi.png',
        _ => 'assets/images/banner/banner-gizi-1790x840.png',
      };

  @override
  Widget build(BuildContext context) {
    final s = artikel.gambarSampul;
    Widget cadangan() => Image.asset(bannerKategori(artikel.kategori), fit: fit, cacheWidth: kecil ? 200 : 720,
        errorBuilder: (_, _, _) => const ColoredBox(color: Color(0xFFF8C48F)));
    if (s.startsWith('asset:')) {
      final nama = s.substring(6);
      final path = kecil
          ? 'assets/images/banner/artikel/$nama.png'
          : 'assets/images/banner/${nama.replaceFirst('artikel-', 'banner-')}-1790x840.png';
      return Image.asset(path, fit: fit, cacheWidth: kecil ? 200 : 720, errorBuilder: (_, _, _) => cadangan());
    }
    if (s.isNotEmpty) {
      try {
        final bytes = base64Decode(s.contains(',') ? s.split(',').last : s);
        return Image.memory(bytes, fit: fit, cacheWidth: kecil ? 200 : 720, errorBuilder: (_, _, _) => cadangan());
      } catch (_) {
        return cadangan();
      }
    }
    return cadangan();
  }
}

/// Tiga indikator status gizi. Untuk kader dan bidan: kode, Z-score dan
/// label. Untuk orang tua ([polos]): kalimat sehari-hari tanpa angka.
class StatusTigaIndikator extends StatelessWidget {
  final Kunjungan kunjungan;
  final bool polos;
  const StatusTigaIndikator(this.kunjungan, {super.key, this.polos = false});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final i in Indikator.values)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 10,
                  height: 10,
                  margin: const EdgeInsets.only(top: 4),
                  decoration: BoxDecoration(color: kunjungan.label(i).nada.color, shape: BoxShape.circle),
                ),
                const SizedBox(width: 10),
                if (polos)
                  Expanded(
                    child: Text.rich(TextSpan(children: [
                      TextSpan(text: '${i.labelOrangTua}: ', style: AppText.caption.copyWith(color: AppColors.textSecondary)),
                      TextSpan(
                        text: kunjungan.label(i).kalimatOrangTua,
                        style: AppText.caption.copyWith(fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                      ),
                    ])),
                  )
                else ...[
                  SizedBox(width: 52, child: Text(i.kode, style: AppText.caption.copyWith(fontWeight: FontWeight.w700, color: AppColors.textPrimary))),
                  SizedBox(width: 46, child: Text(fZ(kunjungan.z.of(i)), style: AppText.caption.copyWith(color: AppColors.textSecondary))),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: StatusChip.gizi(kunjungan.label(i), compact: true),
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

/// Lembar bawah standar dengan pegangan.
Future<T?> tampilkanLembar<T>(BuildContext context, {required WidgetBuilder builder}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    showDragHandle: false,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(99)),
                ),
              ),
              const SizedBox(height: 16),
              builder(ctx),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Dialog konfirmasi. Mengembalikan true bila pengguna menyetujui.
Future<bool> konfirmasi(
  BuildContext context, {
  required String judul,
  required String pesan,
  required String ya,
  bool bahaya = false,
}) async {
  final r = await tampilkanLembar<bool>(
    context,
    builder: (ctx) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(judul, style: AppText.h2),
        const SizedBox(height: 6),
        Text(pesan, style: AppText.caption.copyWith(height: 1.5)),
        const SizedBox(height: 18),
        AppButton(ya, expanded: true, variant: bahaya ? AppButtonVariant.danger : AppButtonVariant.primary,
            onPressed: () => Navigator.pop(ctx, true)),
        const SizedBox(height: 8),
        AppButton('Batal', expanded: true, variant: AppButtonVariant.ghost, onPressed: () => Navigator.pop(ctx, false)),
      ],
    ),
  );
  return r ?? false;
}

/// Menampilkan kata sandi sementara yang baru dibuat.
Future<void> tampilkanSandiSementara(BuildContext context, {required String nama, required String noHp, required String sandi, String judul = 'Akun dibuat'}) {
  return tampilkanLembar<void>(
    context,
    builder: (ctx) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(judul, style: AppText.h2),
        const SizedBox(height: 6),
        Text('Berikan nomor HP dan kata sandi sementara ini kepada $nama. '
            'Kata sandi wajib diganti saat pertama kali masuk.', style: AppText.caption.copyWith(height: 1.5)),
        const SizedBox(height: 14),
        AppCard(
          color: AppColors.tint,
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              DetailBaris('Nomor HP', fHp(noHp)),
              DetailBaris('Kata sandi sementara', sandi, tebal: true),
            ],
          ),
        ),
        const SizedBox(height: 14),
        AppButton('Salin kata sandi', icon: Icons.copy_rounded, expanded: true, variant: AppButtonVariant.secondary, onPressed: () {
          Clipboard.setData(ClipboardData(text: sandi));
          showAppSnackBar(ctx, 'Kata sandi disalin.');
        }),
        const SizedBox(height: 8),
        AppButton('Selesai', expanded: true, onPressed: () => Navigator.pop(ctx)),
      ],
    ),
  );
}

class DetailBaris extends StatelessWidget {
  final String label;
  final String nilai;
  final bool tebal;
  const DetailBaris(this.label, this.nilai, {super.key, this.tebal = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(label, style: AppText.caption)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              nilai,
              textAlign: TextAlign.right,
              style: AppText.bodySm.copyWith(
                fontWeight: tebal ? FontWeight.w800 : FontWeight.w600,
                fontSize: tebal ? 16 : null,
                color: tebal ? AppColors.deepOrange : AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tombol lonceng dengan jumlah notifikasi belum dibaca.
class TombolNotifikasi extends StatelessWidget {
  final VoidCallback onPressed;
  const TombolNotifikasi({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final n = context.app.notifikasiBaru;
    return IconButton(
      onPressed: onPressed,
      tooltip: n > 0 ? 'Notifikasi, $n belum dibaca' : 'Notifikasi',
      color: AppColors.textPrimary,
      icon: Badge(
        isLabelVisible: n > 0,
        backgroundColor: AppColors.danger,
        label: Text('$n'),
        child: const Icon(Icons.notifications_none_rounded, size: 24),
      ),
    );
  }
}

/// Metrik kecil (angka + satuan + label).
class MetrikKecil extends StatelessWidget {
  final String nilai;
  final String satuan;
  final String label;
  const MetrikKecil({super.key, required this.nilai, required this.satuan, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 58,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(color: AppColors.subtle, borderRadius: BorderRadius.circular(AppSpacing.radiusSm + 1)),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(nilai, style: AppText.title.copyWith(fontSize: 15, fontWeight: FontWeight.w700)),
                if (satuan.isNotEmpty) ...[
                  const SizedBox(width: 2),
                  Padding(padding: const EdgeInsets.only(bottom: 1), child: Text(satuan, style: AppText.caption.copyWith(fontSize: 10))),
                ],
              ],
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(label, maxLines: 1, style: AppText.label.copyWith(fontSize: 8, letterSpacing: 0.2, color: AppColors.textSecondary)),
          ),
        ],
      ),
    );
  }
}

/// Lencana tanggal (angka hari + bulan) untuk baris jadwal.
class LencanaTanggal extends StatelessWidget {
  final DateTime tanggal;
  final bool selesai;
  const LencanaTanggal(this.tanggal, {super.key, this.selesai = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 46,
      height: 50,
      decoration: BoxDecoration(
        color: selesai ? AppColors.statusNormalBg : AppColors.tint,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('${tanggal.day}',
              style: AppText.title.copyWith(
                  fontSize: 15, fontWeight: FontWeight.w700, height: 1.1, color: selesai ? AppColors.statusNormal : AppColors.deepOrange)),
          Text(fBulanPendek(tanggal).toUpperCase(),
              style: AppText.label.copyWith(fontSize: 8, color: selesai ? AppColors.statusNormal : const Color(0xFF9A390B))),
        ],
      ),
    );
  }
}

class Lencana extends StatelessWidget {
  final String label;
  final Color color;
  final Color background;
  const Lencana(this.label, {super.key, required this.color, required this.background});

  const Lencana.terjadwal({super.key})
      : label = 'TERJADWAL',
        color = const Color(0xFF9A390B),
        background = const Color(0xFFFFE8D6);

  const Lencana.selesai({super.key})
      : label = 'SELESAI',
        color = AppColors.statusNormal,
        background = AppColors.statusNormalBg;

  const Lencana.hariIni({super.key})
      : label = 'HARI INI',
        color = AppColors.white,
        background = AppColors.primaryDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(AppSpacing.radiusSm)),
      child: Text(label, style: AppText.label.copyWith(fontSize: 8, letterSpacing: 0.3, color: color)),
    );
  }
}

/// Menjalankan aksi async dengan pesan galat yang ramah.
/// Mengembalikan hasil aksi, atau null bila gagal.
Future<T?> jalankan<T>(BuildContext context, Future<T> Function() aksi, {String? berhasil}) async {
  final (ok, hasil) = await _coba(context, aksi);
  if (ok && berhasil != null && context.mounted) showAppSnackBar(context, berhasil);
  return hasil;
}

/// Seperti [jalankan], mengembalikan true bila aksi berhasil.
Future<bool> lakukan(BuildContext context, Future<void> Function() aksi, {String? berhasil}) async {
  final (ok, _) = await _coba(context, aksi);
  if (ok && berhasil != null && context.mounted) showAppSnackBar(context, berhasil);
  return ok;
}

Future<(bool, T?)> _coba<T>(BuildContext context, Future<T> Function() aksi) async {
  try {
    return (true, await aksi());
  } on PesanGagal catch (e) {
    if (context.mounted) showAppSnackBar(context, e.pesan);
  } catch (e) {
    if (context.mounted) {
      showAppSnackBar(context, 'Gagal menyimpan. Periksa koneksi internet lalu coba lagi.');
    }
  }
  return (false, null);
}
