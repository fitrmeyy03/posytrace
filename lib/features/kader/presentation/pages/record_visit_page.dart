import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/gizi/status_gizi.dart';
import '../../../../core/theme/app_layout.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../core/widgets/posy_widgets.dart';
import '../../../../data/app_state.dart';
import '../../../shared/presentation/widgets/bersama.dart';

/// Catat Kunjungan: pilih balita, isi hasil ukur, Z-score terhitung otomatis.
/// Satu pintu pencatatan untuk beranda, jadwal hari ini dan detail balita.
class RecordVisitPage extends StatefulWidget {
  final String? idBalita;
  const RecordVisitPage({super.key, this.idBalita});

  @override
  State<RecordVisitPage> createState() => _RecordVisitPageState();
}

class _RecordVisitPageState extends State<RecordVisitPage> {
  String? _idBalita;
  final _bb = TextEditingController();
  final _tb = TextEditingController();
  final _lk = TextEditingController();
  final _lila = TextEditingController();
  String? _error;
  bool _memuat = false;

  @override
  void initState() {
    super.initState();
    _idBalita = widget.idBalita;
  }

  @override
  void dispose() {
    for (final c in [_bb, _tb, _lk, _lila]) {
      c.dispose();
    }
    super.dispose();
  }

  double? get _berat => bacaAngka(_bb.text);
  double? get _tinggi => bacaAngka(_tb.text);

  bool get _siap {
    final b = _berat, t = _tinggi;
    return b != null && t != null && b > 0 && b <= 30 && t >= 40 && t <= 125;
  }

  void _reset() {
    setState(() {
      _idBalita = null;
      for (final c in [_bb, _tb, _lk, _lila]) {
        c.clear();
      }
      _error = null;
    });
  }

  Future<void> _pilihBalita() async {
    final id = await tampilkanLembar<String>(context, builder: (_) => const _PilihBalita());
    if (id != null) setState(() => _idBalita = id);
  }

  Future<void> _simpan() async {
    final app = context.appBaca;
    final balita = _idBalita == null ? null : app.balitaById(_idBalita!);
    final lk = bacaAngka(_lk.text), lila = bacaAngka(_lila.text);
    String? e;
    if (balita == null) {
      e = 'Pilih balita yang ditimbang.';
    } else if (_berat == null || _berat! <= 0 || _berat! > 30) {
      e = 'Isi berat badan 0,5–30 kg.';
    } else if (_tinggi == null || _tinggi! < 40 || _tinggi! > 125) {
      e = 'Isi tinggi atau panjang badan 40–125 cm.';
    } else if (_lk.text.trim().isNotEmpty && (lk == null || lk < 25 || lk > 60)) {
      e = 'Lingkar kepala 25–60 cm, atau kosongkan.';
    } else if (_lila.text.trim().isNotEmpty && (lila == null || lila < 7 || lila > 25)) {
      e = 'Lingkar lengan 7–25 cm, atau kosongkan.';
    }
    setState(() => _error = e);
    if (e != null) return;
    FocusScope.of(context).unfocus();
    setState(() => _memuat = true);
    Kunjungan? k;
    try {
      k = await app.catatKunjungan(
        balita: balita!,
        tanggal: app.hariIni,
        berat: _berat!,
        tinggi: _tinggi!,
        lingkarKepala: lk,
        lingkarLengan: lila,
      );
    } on PesanGagal catch (g) {
      if (mounted) setState(() => _error = g.pesan);
    } catch (_) {
      if (mounted) setState(() => _error = 'Gagal menyimpan. Periksa koneksi internet lalu coba lagi.');
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
    if (k == null || !mounted) return;
    final aksi = await tampilkanLembar<String>(context, builder: (_) => _HasilKunjungan(kunjungan: k!));
    if (!mounted) return;
    if (aksi == 'detail') {
      final id = k.idBalita;
      Navigator.pop(context);
      if (mounted) bukaDetailBalita(context, id);
    } else {
      _reset();
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final balita = _idBalita == null ? null : app.balitaById(_idBalita!);
    final z = (balita != null && _siap)
        ? Who.hitung(
            jk: balita.jenisKelamin,
            umurBulan: balita.umurPada(app.hariIni),
            beratKg: _berat!,
            tinggiCm: _tinggi!,
          )
        : null;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const AppBarHeader(title: 'Catat Kunjungan'),
      body: ListView(
        padding: AppSpacing.pagePadding,
        children: [
          Text('PENGUKURAN · KUNJUNGAN BARU', style: AppText.label.copyWith(color: AppColors.deepOrange)),
          const SizedBox(height: 4),
          Text('Isi hasil ukur, Z-Score dihitung otomatis.', style: AppText.body.copyWith(color: AppColors.textSecondary)),
          const SizedBox(height: AppSpacing.gapLg),
          _kartuBalita(app, balita),
          const SizedBox(height: AppSpacing.gapMd),
          const FieldLabel('Tanggal kunjungan'),
          Container(
            height: AppSpacing.touch,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: AppColors.subtle,
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                const Icon(Icons.calendar_today_outlined, size: 18, color: AppColors.primary),
                const SizedBox(width: 10),
                Expanded(child: Text('Hari ini, ${fTanggal(app.hariIni)}', style: AppText.bodySm)),
                Text('Diisi otomatis', style: AppText.caption),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.gapMd),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _angka('Berat badan', 'contoh: 11,2', 'kg', _bb)),
              const SizedBox(width: 10),
              Expanded(child: _angka('Tinggi/panjang', 'contoh: 86,5', 'cm', _tb)),
            ],
          ),
          const SizedBox(height: AppSpacing.gapMd),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _angka('Lingkar kepala', 'contoh: 48,2', 'cm', _lk)),
              const SizedBox(width: 10),
              Expanded(child: _angka('Lingkar lengan', 'contoh: 15,4', 'cm', _lila)),
            ],
          ),
          const SizedBox(height: AppSpacing.gapSm),
          Text(
            'Lingkar kepala dan lingkar lengan dicatat dan ditampilkan di riwayat, tidak dipakai untuk status gizi.',
            style: AppText.caption,
          ),
          const SizedBox(height: AppSpacing.gapLg),
          Text('Hasil Z-Score (WHO)', style: AppText.label.copyWith(color: AppColors.textPrimary)),
          const SizedBox(height: AppSpacing.gapSm),
          Row(
            children: [
              for (final i in Indikator.values) ...[
                if (i != Indikator.bbu) const SizedBox(width: 8),
                Expanded(
                  child: z == null
                      ? _KotakKosong(i.kode)
                      : ZScoreBox(label: i.kode, value: z.of(i), status: z.label(i)),
                ),
              ],
            ],
          ),
          if (_error != null) ...[
            const SizedBox(height: AppSpacing.gapSm),
            Text(_error!, style: AppText.caption.copyWith(color: AppColors.danger)),
          ],
          const SizedBox(height: AppSpacing.gapLg),
          AppButton(_memuat ? 'Menyimpan…' : 'Simpan Kunjungan', expanded: true, onPressed: _memuat ? null : _simpan),
          const SizedBox(height: AppSpacing.gapSm),
          Center(
            child: Text(
              'Bila hasilnya gizi buruk, bidan dan orang tua langsung menerima peringatan.',
              style: AppText.caption,
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  Widget _kartuBalita(AppState app, Balita? balita) {
    if (balita == null) {
      return AppCard(
        onTap: _pilihBalita,
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: AppSpacing.avatar,
              height: AppSpacing.avatar,
              decoration: BoxDecoration(color: AppColors.tint, borderRadius: BorderRadius.circular(14)),
              child: const Icon(Icons.child_care_outlined, color: AppColors.deepOrange),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Pilih balita', style: AppText.title),
                  Text('Ketuk untuk memilih balita yang ditimbang', style: AppText.caption),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
          ],
        ),
      );
    }
    final ortu = app.pengguna(balita.idOrangTua);
    final v = app.terakhir(balita.id);
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          AvatarBalita(balita, terakhir: v),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(balita.nama, style: AppText.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(
                  '${balita.umurPada(app.hariIni)} bulan · ${balita.jenisKelaminLabel}'
                  '${ortu == null ? '' : ' · ${ortu.nama}'}',
                  style: AppText.caption,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (v != null)
                  Text('Terakhir: ${n1(v.berat)} kg, ${n1(v.tinggi)} cm (${fPendek(v.tanggal)})', style: AppText.caption),
              ],
            ),
          ),
          TextButton(onPressed: _memuat ? null : _pilihBalita, child: const Text('Ganti')),
        ],
      ),
    );
  }

  Widget _angka(String label, String hint, String satuan, TextEditingController c) {
    return AppTextField(
      label: '$label ($satuan)',
      hint: hint,
      controller: c,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      onChanged: (_) => setState(() {}),
    );
  }
}

class _KotakKosong extends StatelessWidget {
  final String label;
  const _KotakKosong(this.label);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
      decoration: BoxDecoration(color: AppColors.subtle, borderRadius: BorderRadius.circular(AppSpacing.radiusMd)),
      child: Column(
        children: [
          Text(label, style: AppText.caption.copyWith(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
          const SizedBox(height: 4),
          Text('—', style: AppText.h3.copyWith(color: AppColors.textMuted)),
          const SizedBox(height: 2),
          Text('Belum ada data', textAlign: TextAlign.center, style: AppText.caption.copyWith(fontSize: 10, color: AppColors.textMuted)),
        ],
      ),
    );
  }
}

/// Lembar pilih balita dengan pencarian.
class _PilihBalita extends StatefulWidget {
  const _PilihBalita();

  @override
  State<_PilihBalita> createState() => _PilihBalitaState();
}

class _PilihBalitaState extends State<_PilihBalita> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final q = _q.trim().toLowerCase();
    final daftar = app.semuaBalita.where((b) {
      if (q.isEmpty) return true;
      final ortu = app.pengguna(b.idOrangTua)?.nama.toLowerCase() ?? '';
      return b.nama.toLowerCase().contains(q) || ortu.contains(q);
    }).toList();
    final tercatat = {for (final k in app.data.kunjungan) if (samaHari(k.tanggal, app.hariIni)) k.idBalita};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Pilih balita', style: AppText.h3),
        const SizedBox(height: AppSpacing.gapSm),
        AppSearchField(hint: 'Cari nama balita atau orang tua', onChanged: (v) => setState(() => _q = v)),
        const SizedBox(height: AppSpacing.gapSm),
        if (daftar.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Text('Balita tidak ditemukan.', style: AppText.caption, textAlign: TextAlign.center),
          ),
        for (final b in daftar)
          BarisBalita(
            b,
            keterangan: [
              '${b.umurPada(app.hariIni)} bulan',
              if (app.pengguna(b.idOrangTua) != null) app.pengguna(b.idOrangTua)!.nama,
              if (tercatat.contains(b.id)) 'sudah dicatat hari ini',
            ].join(' · '),
            trailing: app.terakhir(b.id) == null
                ? const NeutralChip('Baru')
                : StatusChip.gizi(app.terakhir(b.id)!.ringkas, compact: true),
            onTap: () => Navigator.pop(context, b.id),
          ),
      ],
    );
  }
}

/// Lembar hasil setelah kunjungan tersimpan.
class _HasilKunjungan extends StatelessWidget {
  final Kunjungan kunjungan;
  const _HasilKunjungan({required this.kunjungan});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final k = kunjungan;
    final balita = app.balitaById(k.idBalita);
    final ortu = balita == null ? null : app.pengguna(balita.idOrangTua);
    final bidan = app.bidan.map((b) => b.nama).join(', ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: AppColors.statusNormal),
            const SizedBox(width: 8),
            Expanded(child: Text('Kunjungan tersimpan', style: AppText.h3)),
          ],
        ),
        const SizedBox(height: 4),
        Text('${balita?.nama ?? 'Balita'} · ${k.umurBulan} bulan · ${fTanggal(k.tanggal)}', style: AppText.caption),
        const SizedBox(height: AppSpacing.gapMd),
        Row(
          children: [
            for (final i in Indikator.values) ...[
              if (i != Indikator.bbu) const SizedBox(width: 8),
              Expanded(child: ZScoreBox(label: i.kode, value: k.z.of(i), status: k.label(i))),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.gapSm),
        Row(
          children: [
            Expanded(child: MetrikKecil(nilai: n1(k.berat), satuan: 'kg', label: 'BERAT')),
            const SizedBox(width: 6),
            Expanded(child: MetrikKecil(nilai: n1(k.tinggi), satuan: 'cm', label: 'TINGGI')),
            const SizedBox(width: 6),
            Expanded(child: MetrikKecil(nilai: k.lingkarKepala == null ? '–' : n1(k.lingkarKepala!), satuan: k.lingkarKepala == null ? '' : 'cm', label: 'LK')),
            const SizedBox(width: 6),
            Expanded(child: MetrikKecil(nilai: k.lingkarLengan == null ? '–' : n1(k.lingkarLengan!), satuan: k.lingkarLengan == null ? '' : 'cm', label: 'LILA')),
          ],
        ),
        if (k.giziBuruk) ...[
          const SizedBox(height: AppSpacing.gapMd),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: AppColors.dangerBg, borderRadius: BorderRadius.circular(AppSpacing.radiusMd)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.warning_amber_rounded, color: AppColors.danger, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Hasil menunjukkan gizi buruk. Notifikasi peringatan dikirim ke '
                    '${bidan.isEmpty ? 'bidan' : bidan} dan ${ortu?.nama ?? 'orang tua'}.',
                    style: AppText.caption.copyWith(color: AppColors.danger, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.gapLg),
        AppButton('Catat balita lain', expanded: true, onPressed: () => Navigator.pop(context, 'lagi')),
        const SizedBox(height: AppSpacing.gapSm),
        AppButton.secondary('Lihat detail balita', expanded: true, onPressed: () => Navigator.pop(context, 'detail')),
      ],
    );
  }
}
