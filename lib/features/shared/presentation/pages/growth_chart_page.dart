import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/gizi/status_gizi.dart';
import '../../../../core/theme/app_layout.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_mascot.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../core/widgets/grafik_garis.dart';
import '../../../../data/app_state.dart';
import '../widgets/bersama.dart';
import 'child_detail_page.dart';

/// Grafik dan riwayat kunjungan dalam satu layar.
/// Orang tua: "Perkembangan Anak" dengan bahasa sehari-hari.
/// Kader & bidan: "Grafik & Riwayat" lengkap dengan Z-score.
class PerkembanganPage extends StatefulWidget {
  final String idBalita;
  const PerkembanganPage({super.key, required this.idBalita});

  @override
  State<PerkembanganPage> createState() => _PerkembanganPageState();
}

class _PerkembanganPageState extends State<PerkembanganPage> {
  Indikator _ind = Indikator.bbu;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final polos = app.saya?.peran == Peran.orangTua;
    final judul = polos ? 'Perkembangan Anak' : 'Grafik & Riwayat';
    final b = app.balitaById(widget.idBalita);
    final riw = b == null ? const <Kunjungan>[] : app.riwayat(b.id);
    if (b == null || riw.isEmpty) {
      return AppScaffold(
        appBar: AppBarHeader(title: judul),
        children: [InfoNote(b == null ? 'Data anak tidak ditemukan.' : 'Belum ada pengukuran untuk anak ini.')],
      );
    }
    final v = riw.last;
    final pv = riw.length > 1 ? riw[riw.length - 2] : null;
    final d = pv == null ? 0.0 : v.berat - pv.berat;
    final naik = d > 0.05, turun = d < -0.05;
    final ok = v.terberat.normal;
    final nx = app.jadwalBerikutnya;
    final umur = b.umurPada(app.hariIni);
    final lb = v.label(_ind);
    final nilai = _ind == Indikator.tbu ? '${n1(v.tinggi)} cm' : '${n1(v.berat)} kg';
    final kalimat = pv == null
        ? 'Ini pengukuran pertama.'
        : naik
            ? 'Berat naik ${n1(d)} kg dari kunjungan lalu.'
            : turun
                ? 'Berat turun ${n1(-d)} kg dari kunjungan lalu.'
                : 'Berat tidak naik dari kunjungan lalu.';
    final senang = ok && !turun;

    return AppScaffold(
      appBar: AppBarHeader(title: judul),
      children: [
        Text('Kurva anak dibanding standar WHO', style: AppText.caption),
        const SizedBox(height: AppSpacing.gapXs),
        AppCard(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              AvatarBalita(b, terakhir: v),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(b.nama, style: AppText.title),
                    Text('${b.jenisKelaminLabel} · $umur bulan', style: AppText.caption),
                  ],
                ),
              ),
              StatusChip.gizi(v.ringkas, compact: true),
            ],
          ),
        ),
        if (polos) ...[
          const SizedBox(height: AppSpacing.gapXs),
          AppCard(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                for (final i in Indikator.values)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(color: v.label(i).nada.color, shape: BoxShape.circle),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text.rich(
                            TextSpan(children: [
                              TextSpan(text: '${i.labelOrangTua}: ', style: const TextStyle(fontWeight: FontWeight.w700)),
                              TextSpan(text: v.label(i).kalimatOrangTua.toLowerCase()),
                            ]),
                            style: AppText.bodySm,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.gapMd),
        SegmentTabs(
          labels: [for (final i in Indikator.values) polos ? i.tabOrangTua : i.kode],
          index: Indikator.values.indexOf(_ind),
          onChanged: (i) => setState(() => _ind = Indikator.values[i]),
        ),
        const SizedBox(height: AppSpacing.gapSm),
        AppCard(
          padding: const EdgeInsets.fromLTRB(12, 14, 12, 10),
          child: GrafikIndikator(balita: b, riwayat: riw, indikator: _ind, polos: polos),
        ),
        const SizedBox(height: AppSpacing.gapSm),
        AppCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('PENGUKURAN TERAKHIR · ${fPendek(v.tanggal).toUpperCase()}', style: AppText.label.copyWith(fontSize: 10)),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: Text(polos ? nilai : '$nilai · Z ${fZ(v.z.of(_ind))} SD',
                        style: AppText.h3.copyWith(fontSize: 17)),
                  ),
                  StatusChip.gizi(lb, compact: true),
                ],
              ),
              if (polos) ...[
                const SizedBox(height: 4),
                Text('${lb.kalimatOrangTua}.', style: AppText.caption),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.gapSm),
        AppCard(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              AppMascot(mood: senang ? MascotMood.normal : MascotMood.attention, size: 56, circular: false),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(kalimat,
                        style: AppText.title.copyWith(color: senang ? AppColors.textPrimary : AppColors.statusUnder)),
                    const SizedBox(height: 2),
                    Text(
                      ok
                          ? 'Pertumbuhan tetap di rentang normal.'
                          : polos
                              ? 'Konsultasikan dengan bidan saat Posyandu.'
                              : 'Pantau dan rujuk ke bidan bila perlu.',
                      style: AppText.caption,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.gapLg),
        Row(
          children: [
            const Expanded(child: SectionTitle('Riwayat kunjungan')),
            Text('${riw.length} kunjungan', style: AppText.caption),
          ],
        ),
        const SizedBox(height: AppSpacing.gapXs),
        for (var i = riw.length - 1; i >= 0; i--)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _BarisRiwayat(x: riw[i], sebelum: i > 0 ? riw[i - 1] : null, polos: polos),
          ),
        InfoNote(
          '${b.namaDepan} tercatat ${riw.length} kali kunjungan.'
          '${nx == null ? '' : ' Kunjungan berikutnya: ${samaHari(nx.tanggal, app.hariIni) ? 'hari ini, ' : ''}${fPanjang(nx.tanggal)}.'}',
        ),
      ],
    );
  }
}

class _BarisRiwayat extends StatelessWidget {
  final Kunjungan x;
  final Kunjungan? sebelum;
  final bool polos;
  const _BarisRiwayat({required this.x, required this.sebelum, required this.polos});

  @override
  Widget build(BuildContext context) {
    final dd = sebelum == null ? 0.0 : x.berat - sebelum!.berat;
    final ubah = sebelum == null
        ? ''
        : dd > 0.05
            ? ' · naik ${n1(dd)} kg'
            : dd < -0.05
                ? ' · turun ${n1(-dd)} kg'
                : ' · tetap';
    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('${fPendek(x.tanggal)} · ${x.umurBulan} bln',
                    style: AppText.bodySm.copyWith(fontWeight: FontWeight.w700)),
              ),
              StatusChip.gizi(x.ringkas, compact: true),
            ],
          ),
          const SizedBox(height: 4),
          Text('${ringkasUkuran(x)}$ubah', style: AppText.caption.copyWith(fontSize: 12)),
          if (!polos)
            Text(barisZ(x), style: AppText.caption.copyWith(fontSize: 11, color: AppColors.textMuted)),
        ],
      ),
    );
  }
}
