import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/app_layout.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../core/widgets/posy_widgets.dart';
import '../../../../data/app_state.dart';
import '../../../parent/presentation/pages/schedule_page.dart' show KartuJadwalBerikutnya;
import 'kader_dashboard_page.dart' show bukaLembarJadwal;

/// Jadwal Posyandu milik kader: tambah, ubah, hapus, dan lihat riwayat.
class KaderSchedulePage extends StatefulWidget {
  const KaderSchedulePage({super.key});

  @override
  State<KaderSchedulePage> createState() => _KaderSchedulePageState();
}

class _KaderSchedulePageState extends State<KaderSchedulePage> {
  bool _semuaRiwayat = false;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final mendatang = app.jadwalMendatang;
    final selesai = app.jadwalSelesai;
    final berikutnya = mendatang.firstOrNull;
    final riwayat = _semuaRiwayat ? selesai : selesai.take(3).toList();
    return AppScaffold(
      children: [
        PageHeading(
          title: 'Jadwal Posyandu',
          subtitle: app.namaPosyandu,
          action: TextButton(
            onPressed: () => bukaFormJadwal(context),
            child: Text('+ Tambah', style: AppText.bodySm.copyWith(fontWeight: FontWeight.w700, color: AppColors.deepOrange)),
          ),
        ),
        const SizedBox(height: AppSpacing.gapLg),
        if (berikutnya != null)
          KartuJadwalBerikutnya(jadwal: berikutnya, besar: true, onTap: () => bukaLembarJadwal(context, berikutnya))
        else
          const EmptyState(
            icon: Icons.event_note_outlined,
            title: 'Belum ada jadwal',
            subtitle: 'Tambahkan jadwal posyandu agar orang tua mendapat kabar dan pengingat.',
          ),
        if (mendatang.length > 1) ...[
          const SizedBox(height: AppSpacing.gapLg),
          const SectionTitle('Agenda berikutnya'),
          const SizedBox(height: AppSpacing.gapSm),
          for (final j in mendatang.skip(1)) _BarisJadwalKader(jadwal: j),
        ],
        const SizedBox(height: AppSpacing.gapLg),
        const SectionTitle('Riwayat jadwal'),
        const SizedBox(height: AppSpacing.gapSm),
        if (selesai.isEmpty)
          Text('Belum ada jadwal yang sudah lewat.', style: AppText.caption)
        else ...[
          for (final j in riwayat) _BarisJadwalKader(jadwal: j, selesai: true),
          if (selesai.length > 3 && !_semuaRiwayat)
            Center(
              child: TextButton(
                onPressed: () => setState(() => _semuaRiwayat = true),
                child: const Text('Lihat semua riwayat'),
              ),
            ),
        ],
        const SizedBox(height: AppSpacing.gapMd),
        const InfoNote('Pengingat otomatis dikirim ke orang tua sehari sebelum jadwal, pukul 16.00.'),
      ],
    );
  }
}

class _BarisJadwalKader extends StatelessWidget {
  final Jadwal jadwal;
  final bool selesai;
  const _BarisJadwalKader({required this.jadwal, this.selesai = false});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final tercatat = app.tercatatPada(jadwal).length;
    final hariIni = samaHari(jadwal.tanggal, app.hariIni);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AppCard(
        onTap: () => bukaLembarJadwal(context, jadwal),
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            LencanaTanggal(jadwal.tanggal, selesai: selesai),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(jadwal.kegiatan, style: AppText.title.copyWith(fontSize: 14), maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  Text(
                    selesai
                        ? '${fPanjang(jadwal.tanggal)} · $tercatat balita tercatat'
                        : '${fHari(jadwal.tanggal)} · ${jadwal.jam} · ${jadwal.lokasi}',
                    style: AppText.caption.copyWith(fontSize: 11),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            selesai
                ? const Lencana.selesai()
                : (hariIni ? const Lencana.hariIni() : const Lencana.terjadwal()),
          ],
        ),
      ),
    );
  }
}

Future<void> bukaFormJadwal(BuildContext context, {Jadwal? jadwal}) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => JadwalFormPage(jadwal: jadwal)));

/// Form tambah atau ubah jadwal.
class JadwalFormPage extends StatefulWidget {
  final Jadwal? jadwal;
  const JadwalFormPage({super.key, this.jadwal});

  @override
  State<JadwalFormPage> createState() => _JadwalFormPageState();
}

class _JadwalFormPageState extends State<JadwalFormPage> {
  final _kegiatan = TextEditingController();
  final _lokasi = TextEditingController();
  DateTime? _tanggal;
  TimeOfDay _mulai = const TimeOfDay(hour: 8, minute: 0);
  TimeOfDay _selesai = const TimeOfDay(hour: 11, minute: 0);
  String? _error;
  bool _memuat = false;
  bool _siap = false;

  bool get _ubah => widget.jadwal != null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_siap) return;
    _siap = true;
    final j = widget.jadwal;
    if (j != null) {
      _kegiatan.text = j.kegiatan;
      _lokasi.text = j.lokasi;
      _tanggal = j.tanggal;
      _mulai = _bacaJam(j.jamMulai) ?? _mulai;
      _selesai = _bacaJam(j.jamSelesai) ?? _selesai;
    } else {
      _kegiatan.text = 'Penimbangan rutin';
      _lokasi.text = context.appBaca.pengaturan.lokasiDefault;
    }
  }

  @override
  void dispose() {
    _kegiatan.dispose();
    _lokasi.dispose();
    super.dispose();
  }

  static TimeOfDay? _bacaJam(String s) {
    final p = s.split(RegExp(r'[.:]'));
    if (p.length != 2) return null;
    final h = int.tryParse(p[0]), m = int.tryParse(p[1]);
    if (h == null || m == null) return null;
    return TimeOfDay(hour: h, minute: m);
  }

  static String _tulisJam(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}.${t.minute.toString().padLeft(2, '0')}';

  int _menit(TimeOfDay t) => t.hour * 60 + t.minute;

  Future<void> _pilihTanggal() async {
    final hariIni = context.appBaca.hariIni;
    final awal = _tanggal != null && !_tanggal!.isBefore(hariIni) ? _tanggal! : hariIni;
    final p = await showDatePicker(
      context: context,
      initialDate: awal,
      firstDate: hariIni,
      lastDate: tambahBulan(hariIni, 12),
      helpText: 'Tanggal posyandu',
    );
    if (p != null) setState(() => _tanggal = p);
  }

  Future<void> _pilihJam(bool mulai) async {
    final p = await showTimePicker(
      context: context,
      initialTime: mulai ? _mulai : _selesai,
      helpText: mulai ? 'Jam mulai' : 'Jam selesai',
      builder: (ctx, child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (p == null) return;
    setState(() => mulai ? _mulai = p : _selesai = p);
  }

  Future<void> _simpan() async {
    final app = context.appBaca;
    String? e;
    if (_kegiatan.text.trim().length < 3) {
      e = 'Isi nama kegiatan.';
    } else if (_tanggal == null) {
      e = 'Pilih tanggal posyandu.';
    } else if (_tanggal!.isBefore(app.hariIni)) {
      e = 'Tanggal tidak boleh sebelum hari ini.';
    } else if (_menit(_selesai) <= _menit(_mulai)) {
      e = 'Jam selesai harus setelah jam mulai.';
    } else if (_lokasi.text.trim().length < 3) {
      e = 'Isi lokasi.';
    } else if (app.data.jadwal.any((j) => j.id != widget.jadwal?.id && samaHari(j.tanggal, _tanggal!))) {
      e = 'Sudah ada jadwal di tanggal ini.';
    }
    setState(() => _error = e);
    if (e != null) return;
    FocusScope.of(context).unfocus();
    setState(() => _memuat = true);
    final j = Jadwal(
      id: widget.jadwal?.id ?? '',
      idKader: widget.jadwal?.idKader ?? '',
      tanggal: tanggalSaja(_tanggal!),
      jamMulai: _tulisJam(_mulai),
      jamSelesai: _tulisJam(_selesai),
      lokasi: _lokasi.text.trim(),
      kegiatan: _kegiatan.text.trim(),
    );
    final ok = await lakukan(
      context,
      () => app.simpanJadwal(j),
      berhasil: _ubah ? 'Jadwal diperbarui.' : 'Jadwal tersimpan. Orang tua mendapat kabar.',
    );
    if (!mounted) return;
    setState(() => _memuat = false);
    if (ok) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBarHeader(title: _ubah ? 'Ubah Jadwal' : 'Tambah Jadwal'),
      body: ListView(
        padding: AppSpacing.pagePadding,
        children: [
          AppTextField(label: 'Kegiatan', hint: 'contoh: Penimbangan rutin', controller: _kegiatan, icon: Icons.event_note_outlined),
          const SizedBox(height: AppSpacing.gapMd),
          const FieldLabel('Tanggal'),
          _Pilihan(
            icon: Icons.calendar_today_outlined,
            teks: _tanggal == null ? 'Pilih tanggal' : fPanjang(_tanggal!),
            kosong: _tanggal == null,
            onTap: _pilihTanggal,
          ),
          const SizedBox(height: AppSpacing.gapMd),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const FieldLabel('Jam mulai'),
                    _Pilihan(icon: Icons.schedule_rounded, teks: _tulisJam(_mulai), onTap: () => _pilihJam(true)),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const FieldLabel('Jam selesai'),
                    _Pilihan(icon: Icons.schedule_rounded, teks: _tulisJam(_selesai), onTap: () => _pilihJam(false)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.gapMd),
          AppTextField(label: 'Lokasi', hint: 'Tempat posyandu', controller: _lokasi, icon: Icons.place_outlined),
          const SizedBox(height: AppSpacing.gapSm),
          InfoNote(_ubah
              ? 'Perubahan langsung terlihat di jadwal orang tua. Pengingat H-1 pukul 16.00 ikut menyesuaikan.'
              : 'Orang tua mendapat kabar jadwal baru dan pengingat sehari sebelumnya pukul 16.00.'),
          if (_error != null) ...[
            const SizedBox(height: AppSpacing.gapSm),
            Text(_error!, style: AppText.caption.copyWith(color: AppColors.danger)),
          ],
          const SizedBox(height: AppSpacing.gapLg),
          AppButton(_memuat ? 'Menyimpan…' : 'Simpan jadwal', expanded: true, onPressed: _memuat ? null : _simpan),
        ],
      ),
    );
  }
}

class _Pilihan extends StatelessWidget {
  final IconData icon;
  final String teks;
  final bool kosong;
  final VoidCallback onTap;
  const _Pilihan({required this.icon, required this.teks, required this.onTap, this.kosong = false});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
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
            Icon(icon, size: 18, color: AppColors.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(teks,
                  style: kosong ? AppText.bodySm.copyWith(color: AppColors.textMuted) : AppText.bodySm,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
            ),
            const Icon(Icons.expand_more_rounded, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }
}
