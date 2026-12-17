import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/app_layout.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../core/widgets/posy_widgets.dart';
import '../../../../data/app_state.dart';

Future<void> bukaFormArtikel(BuildContext context, {Artikel? artikel}) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => AddArticlePage(artikel: artikel)));

/// Tulis atau ubah artikel: judul, kategori, sampul, isi.
class AddArticlePage extends StatefulWidget {
  final Artikel? artikel;
  const AddArticlePage({super.key, this.artikel});

  @override
  State<AddArticlePage> createState() => _AddArticlePageState();
}

class _AddArticlePageState extends State<AddArticlePage> {
  final _judul = TextEditingController();
  final _isi = TextEditingController();
  int _kategori = 0;
  String _sampul = '';
  String? _error;
  bool _memuat = false;

  /// Batas aman ukuran sampul base64 agar dokumen Firestore tetap kecil.
  static const _batasSampul = 600 * 1024;

  bool get _ubah => widget.artikel != null;
  bool get _sudahTerbit => widget.artikel?.terbit ?? false;

  @override
  void initState() {
    super.initState();
    final a = widget.artikel;
    if (a != null) {
      _judul.text = a.judul;
      _isi.text = a.isi;
      _kategori = kategoriArtikel.indexOf(a.kategori).clamp(0, kategoriArtikel.length - 1);
      _sampul = a.gambarSampul;
    }
  }

  @override
  void dispose() {
    _judul.dispose();
    _isi.dispose();
    super.dispose();
  }

  Future<void> _pilihGambar() async {
    try {
      final f = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 900, maxHeight: 600, imageQuality: 70);
      if (f == null) return;
      final bytes = await f.readAsBytes();
      final b64 = base64Encode(bytes);
      if (b64.length > _batasSampul) {
        setState(() => _error = 'Gambar terlalu besar. Pilih gambar lain yang lebih kecil.');
        return;
      }
      setState(() {
        _sampul = b64;
        _error = null;
      });
    } catch (_) {
      if (mounted) setState(() => _error = 'Gambar tidak bisa dibuka. Coba gambar lain.');
    }
  }

  Future<void> _simpan({required bool terbitkan}) async {
    final app = context.appBaca;
    String? e;
    if (_judul.text.trim().length < 5) {
      e = 'Judul artikel wajib diisi.';
    } else if (terbitkan && _isi.text.trim().split(RegExp(r'\s+')).length < 20) {
      e = 'Isi artikel terlalu pendek untuk diterbitkan.';
    }
    setState(() => _error = e);
    if (e != null) return;
    FocusScope.of(context).unfocus();
    final saya = app.saya!;
    final lama = widget.artikel;
    final a = Artikel(
      id: lama?.id ?? '',
      idBidan: lama?.idBidan ?? saya.id,
      namaPenulis: lama?.namaPenulis ?? saya.nama,
      judul: _judul.text.trim(),
      kategori: kategoriArtikel[_kategori],
      isi: _isi.text.trim(),
      gambarSampul: _sampul,
      terbit: lama?.terbit ?? false,
      dibuatPada: lama?.dibuatPada,
      tanggalTerbit: lama?.tanggalTerbit,
      dibaca: lama?.dibaca ?? 0,
    );
    setState(() => _memuat = true);
    final ok = await lakukan(
      context,
      () => app.simpanArtikel(a, terbitkan: terbitkan),
      berhasil: !terbitkan
          ? 'Draf tersimpan.'
          : (_sudahTerbit ? 'Perubahan artikel tersimpan.' : 'Artikel terbit dan orang tua mendapat kabar.'),
    );
    if (!mounted) return;
    setState(() => _memuat = false);
    if (ok) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final pratinjau = Artikel(
      id: '',
      idBidan: '',
      namaPenulis: '',
      judul: '',
      kategori: kategoriArtikel[_kategori],
      isi: '',
      gambarSampul: _sampul,
    );
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBarHeader(title: _ubah ? 'Ubah Artikel' : 'Tulis Artikel'),
      body: ListView(
        padding: AppSpacing.pagePadding,
        children: [
          AppTextField(label: 'Judul Artikel', controller: _judul, hint: 'Judul yang jelas dan singkat'),
          const SizedBox(height: AppSpacing.gapMd),
          const FieldLabel('Kategori'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: List.generate(kategoriArtikel.length, (i) {
              final active = i == _kategori;
              return GestureDetector(
                onTap: () => setState(() => _kategori = i),
                child: Container(
                  height: 36,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: active ? AppColors.tint : AppColors.surface,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                    border: Border.all(color: active ? AppColors.tint : AppColors.border),
                  ),
                  child: Center(
                    widthFactor: 1,
                    child: Text(
                      kategoriArtikel[i],
                      style: AppText.caption.copyWith(
                        fontWeight: FontWeight.w600,
                        color: active ? AppColors.deepOrange : AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: AppSpacing.gapMd),
          const FieldLabel('Gambar Sampul'),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            child: AspectRatio(aspectRatio: 1790 / 840, child: SampulArtikel(pratinjau)),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text(
                  _sampul.isEmpty ? 'Kosongkan bila tidak ada gambar. Sampul default akan dipakai.' : 'Gambar pilihan sendiri.',
                  style: AppText.caption,
                ),
              ),
              TextButton.icon(
                onPressed: _pilihGambar,
                icon: const Icon(Icons.image_outlined, size: 18),
                label: Text(_sampul.isEmpty ? 'Pilih gambar' : 'Ganti'),
              ),
              if (_sampul.isNotEmpty)
                TextButton(onPressed: () => setState(() => _sampul = ''), child: const Text('Hapus')),
            ],
          ),
          const SizedBox(height: AppSpacing.gapSm),
          const FieldLabel('Isi Artikel'),
          TextField(
            controller: _isi,
            maxLines: 12,
            minLines: 8,
            style: AppText.bodySm,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(hintText: 'Tulis isi artikel edukasi. Pisahkan paragraf dengan baris kosong.'),
          ),
          if (_error != null) ...[
            const SizedBox(height: AppSpacing.gapXs),
            Text(_error!, style: AppText.caption.copyWith(color: AppColors.danger)),
          ],
          const SizedBox(height: AppSpacing.gapLg),
          if (_sudahTerbit)
            AppButton(_memuat ? 'Menyimpan…' : 'Simpan perubahan', expanded: true, onPressed: _memuat ? null : () => _simpan(terbitkan: true))
          else
            Row(
              children: [
                Expanded(
                  child: AppButton.secondary('Simpan Draf', onPressed: _memuat ? null : () => _simpan(terbitkan: false)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AppButton(_memuat ? 'Menyimpan…' : 'Terbitkan', onPressed: _memuat ? null : () => _simpan(terbitkan: true)),
                ),
              ],
            ),
          const SizedBox(height: AppSpacing.gapSm),
          Text(
            _sudahTerbit
                ? 'Artikel ini sudah terbit. Perubahan langsung terlihat orang tua tanpa notifikasi baru.'
                : 'Saat diterbitkan, semua orang tua mendapat notifikasi artikel baru.',
            style: AppText.caption,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
