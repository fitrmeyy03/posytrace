import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/gizi/status_gizi.dart';
import '../../../../core/theme/app_layout.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../data/app_state.dart';
import 'parent_detail_page.dart';
import 'parent_form_page.dart';

/// Manajemen Orang Tua: daftar keluarga di posyandu.
class ParentsPage extends StatefulWidget {
  const ParentsPage({super.key});

  @override
  State<ParentsPage> createState() => _ParentsPageState();
}

class _ParentsPageState extends State<ParentsPage> {
  String _query = '';
  int _filter = 0;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final semua = app.orangTua;
    bool perhatian(Pengguna p) => !p.sudahMasuk || app.balitaMilik(p.id).any(app.perlu);
    final q = _query.trim().toLowerCase();
    final digit = q.replaceAll(RegExp(r'\D'), '');
    final parents = semua.where((p) {
      final cocok = q.isEmpty || p.nama.toLowerCase().contains(q) || (digit.isNotEmpty && p.noHp.contains(digit));
      return cocok && (_filter == 0 || perhatian(p));
    }).toList();

    return AppScaffold(
      children: [
        PageHeading(
          title: 'Orang Tua',
          subtitle: '${semua.length} keluarga · ${app.semuaBalita.length} balita terhubung',
          action: TextButton(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ParentFormPage())),
            child: Text('+ Tambah', style: AppText.bodySm.copyWith(fontWeight: FontWeight.w700, color: AppColors.deepOrange)),
          ),
        ),
        const SizedBox(height: AppSpacing.gapMd),
        AppSearchField(hint: 'Cari nama atau nomor HP', onChanged: (v) => setState(() => _query = v)),
        const SizedBox(height: AppSpacing.gapSm),
        FilterChips(labels: const ['Semua', 'Perlu perhatian'], index: _filter, onChanged: (i) => setState(() => _filter = i)),
        const SizedBox(height: AppSpacing.gapMd),
        if (parents.isEmpty)
          AppCard(padding: const EdgeInsets.all(14), child: Text('Tidak ada orang tua yang cocok.', style: AppText.caption)),
        ...parents.map(
          (parent) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: AppCard(
              padding: const EdgeInsets.all(14),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => ParentDetailPage(idOrangTua: parent.id)),
              ),
              child: Row(
                children: [
                  AppAvatar(initial: parent.inisial),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(parent.nama, style: AppText.title),
                        const SizedBox(height: 2),
                        Text('${app.balitaMilik(parent.id).length} balita · ${fHp(parent.noHp)}', style: AppText.caption),
                      ],
                    ),
                  ),
                  if (!parent.sudahMasuk)
                    const StatusChip('Belum masuk', Nada.lebih, compact: true)
                  else
                    const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
                ],
              ),
            ),
          ),
        ),
        if (semua.any((p) => !p.sudahMasuk)) ...[
          const SizedBox(height: AppSpacing.gapSm),
          const InfoNote(
            'Label "Belum masuk" artinya orang tua belum pernah masuk dengan kata sandi sementara. '
            'Sampaikan lagi kata sandinya, atau buat yang baru di halaman detail.',
          ),
        ],
      ],
    );
  }
}
