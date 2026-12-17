import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/app_layout.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../data/app_state.dart';
import '../../../shared/presentation/widgets/bersama.dart';

/// Daftar balita, terurut dari status paling berisiko, dengan saringan
/// label status yang sama persis dengan label di daftar.
/// Dipakai kader ("Daftar Balita") dan bidan ("Pantauan Balita").
class ChildrenPage extends StatefulWidget {
  final String judul;
  final bool denganKembali;
  const ChildrenPage({super.key, this.judul = 'Daftar Balita', this.denganKembali = false});

  @override
  State<ChildrenPage> createState() => _ChildrenPageState();
}

class _ChildrenPageState extends State<ChildrenPage> {
  String _label = 'Semua';
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final semua = app.urutRisiko(app.semuaBalita);
    final labels = <String>[];
    for (final b in semua) {
      final v = app.terakhir(b.id);
      if (v != null && !labels.contains(v.ringkas.label)) labels.add(v.ringkas.label);
    }
    if (!labels.contains(_label)) _label = 'Semua';
    final q = _query.trim().toLowerCase();
    final daftar = semua.where((b) {
      if (q.isNotEmpty && !b.nama.toLowerCase().contains(q)) return false;
      if (_label == 'Semua') return true;
      return app.terakhir(b.id)?.ringkas.label == _label;
    }).toList();
    final pilihan = ['Semua', ...labels];
    final jumlah = Text('${semua.length} anak', style: AppText.caption.copyWith(fontWeight: FontWeight.w700, color: AppColors.deepOrange));

    return AppScaffold(
      appBar: widget.denganKembali ? AppBarHeader(title: widget.judul, action: Padding(padding: const EdgeInsets.only(right: 8), child: jumlah)) : null,
      children: [
        if (!widget.denganKembali) ...[
          PageHeading(title: widget.judul, action: jumlah),
          const SizedBox(height: AppSpacing.gapMd),
        ],
        AppSearchField(hint: 'Cari nama balita', onChanged: (v) => setState(() => _query = v)),
        const SizedBox(height: AppSpacing.gapSm),
        FilterChips(
          labels: pilihan,
          index: pilihan.indexOf(_label),
          onChanged: (i) => setState(() => _label = pilihan[i]),
        ),
        const SizedBox(height: AppSpacing.gapMd),
        if (daftar.isEmpty)
          const EmptyState(icon: Icons.search_rounded, title: 'Tidak ada balita', subtitle: 'Coba kata lain atau pilih Semua.'),
        for (final b in daftar)
          Builder(builder: (_) {
            final v = app.terakhir(b.id);
            final umur = b.umurPada(app.hariIni);
            return BarisBalita(b, keterangan: v == null ? '$umur bulan · belum ditimbang' : '$umur bulan · ${barisZ(v)}');
          }),
        const SizedBox(height: AppSpacing.gapXs),
        const InfoNote('Daftar terurut dari status paling berisiko. Status diambil dari indikator BB/U, TB/U dan BB/TB yang paling berisiko.'),
      ],
    );
  }
}
