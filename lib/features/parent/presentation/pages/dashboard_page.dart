import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/app_layout.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_mascot.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../data/app_state.dart';
import '../../../shared/presentation/widgets/bersama.dart';
import 'schedule_page.dart';

/// Beranda Orang Tua: kartu anak digeser seperti kartu bank.
class DashboardPage extends StatefulWidget {
  final void Function(int)? onTabChange;
  const DashboardPage({super.key, this.onTabChange});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final PageController _controller = PageController(viewportFraction: 0.96);
  int _index = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final anak = app.anakSaya;
    final saya = app.saya;
    final nx = app.jadwalBerikutnya;

    return AppScaffold(
      children: [
        const BarisAtasBeranda(),
        const SizedBox(height: AppSpacing.gapXs),
        Text('Halo, ${saya?.namaPendek ?? ''}', style: AppText.h1.copyWith(fontSize: 24)),
        const SizedBox(height: 2),
        Text('Pantau tumbuh kembang anak Anda', style: AppText.caption),
        const SizedBox(height: AppSpacing.gapMd),
        if (anak.isEmpty)
          const InfoNote('Belum ada anak yang terhubung ke akun ini. Minta kader posyandu menghubungkan data anak Anda.')
        else ...[
          Row(
            children: [
              Text('ANAK SAYA', style: AppText.label.copyWith(fontSize: 10)),
              const Spacer(),
              Text(
                anak.length > 1 ? '${anak.length} ANAK  ·  GESER' : '1 ANAK',
                style: AppText.label.copyWith(fontSize: 10, color: AppColors.textMuted),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.gapSm),
          SizedBox(
            height: 226,
            child: PageView.builder(
              controller: _controller,
              padEnds: false,
              itemCount: anak.length,
              onPageChanged: (i) => setState(() => _index = i),
              itemBuilder: (context, i) => Padding(
                padding: EdgeInsets.only(right: anak.length > 1 ? 14 : 0),
                child: _ChildCard(
                  balita: anak[i],
                  onChart: () => bukaPerkembangan(context, anak[i].id),
                ),
              ),
            ),
          ),
          if (anak.length > 1) ...[
            const SizedBox(height: AppSpacing.gapSm),
            Text(
              '‹   Geser kartu untuk melihat anak berikutnya   ›',
              textAlign: TextAlign.center,
              style: AppText.caption.copyWith(fontSize: 11),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < anak.length; i++)
                  Semantics(
                    button: true,
                    label: 'Kartu ${anak[i].namaDepan}',
                    selected: i == _index,
                    child: GestureDetector(
                      onTap: () => _controller.animateToPage(i,
                          duration: const Duration(milliseconds: 260), curve: Curves.easeOut),
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: i == _index ? AppColors.primary : AppColors.border,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
        const SizedBox(height: AppSpacing.gapMd),
        if (nx != null)
          KartuJadwalBerikutnya(jadwal: nx, onTap: () => widget.onTabChange?.call(1)),
        if (anak.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.gapMd),
          Row(
            children: [
              const Expanded(child: SectionTitle('Kunjungan terakhir')),
              Text(anak[_index.clamp(0, anak.length - 1)].namaDepan, style: AppText.caption),
            ],
          ),
          const SizedBox(height: AppSpacing.gapXs),
          _KunjunganTerakhir(balita: anak[_index.clamp(0, anak.length - 1)]),
        ],
      ],
    );
  }
}

class _KunjunganTerakhir extends StatelessWidget {
  final Balita balita;
  const _KunjunganTerakhir({required this.balita});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final v = app.terakhir(balita.id);
    final pv = app.sebelumnya(balita.id);
    if (v == null) {
      return AppCard(padding: const EdgeInsets.all(14), child: Text('Belum ada kunjungan.', style: AppText.caption));
    }
    final d = pv == null ? 0.0 : v.berat - pv.berat;
    return AppCard(
      padding: const EdgeInsets.all(14),
      onTap: () => bukaPerkembangan(context, balita.id),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${fPendek(v.tanggal)}  ·  ${v.umurBulan} bulan',
                  style: AppText.caption.copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  'BB ${n1(v.berat)} kg  ·  TB ${n1(v.tinggi)} cm'
                  '${v.lingkarLengan == null ? '' : '  ·  LiLA ${n1(v.lingkarLengan!)} cm'}',
                  style: AppText.caption.copyWith(fontSize: 11),
                ),
              ],
            ),
          ),
          if (pv != null)
            Text(
              d > 0.05 ? '↑ ${n1(d)} kg' : d < -0.05 ? '↓ ${n1(-d)} kg' : 'tetap',
              style: AppText.caption.copyWith(
                fontWeight: FontWeight.w700,
                color: d < -0.05 ? AppColors.statusUnder : AppColors.statusNormal,
              ),
            ),
        ],
      ),
    );
  }
}

/// Kartu anak: header oranye dengan maskot, diikuti ringkasan BB/TB.
class _ChildCard extends StatelessWidget {
  final Balita balita;
  final VoidCallback onChart;

  const _ChildCard({required this.balita, required this.onChart});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final v = app.terakhir(balita.id);
    final ok = v == null || v.terberat.normal;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg + 2),
        border: Border.all(color: AppColors.border),
        boxShadow: [AppColors.cardShadow],
      ),
      child: Column(
        children: [
          Container(
            height: 78,
            color: AppColors.primaryDark,
            padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        balita.nama,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.h3.copyWith(
                          color: AppColors.white,
                          fontSize: 17,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              '${balita.jenisKelaminLabel}  ·  ${balita.umurPada(app.hariIni)} bulan',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.caption.copyWith(
                                fontSize: 10,
                                fontWeight: FontWeight.w500,
                                color: const Color(0xFFFFE7D5),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (v != null) _StatusBadge(v.ringkas.label, waspada: !ok),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                AppMascot(size: 54, mood: ok ? MascotMood.greeting : MascotMood.attention),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _Metric(
                        value: v == null ? '–' : n1(v.berat),
                        unit: 'kg',
                        label: 'BERAT BADAN',
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: _Metric(
                        value: v == null ? '–' : n1(v.tinggi),
                        unit: 'cm',
                        label: 'TINGGI BADAN',
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: _Metric(
                        value: v == null ? '–' : fPendek(v.tanggal).split(' ').take(2).join(' '),
                        unit: '',
                        label: 'KUNJUNGAN',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _ChartButton(onPressed: onChart),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String label;
  final bool waspada;

  const _StatusBadge(this.label, {this.waspada = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: waspada ? AppColors.white : const Color(0xFFFFE8D6),
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      ),
      child: Text(
        label.toUpperCase(),
        style: AppText.label.copyWith(
          fontSize: 8,
          letterSpacing: 0.3,
          color: waspada ? AppColors.statusSevere : const Color(0xFF9A390B),
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  final String value;
  final String unit;
  final String label;

  const _Metric({required this.value, required this.unit, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: AppColors.subtle,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm + 1),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  value,
                  style: AppText.title.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (unit.isNotEmpty) ...[
                  const SizedBox(width: 2),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 1),
                    child: Text(
                      unit,
                      style: AppText.caption.copyWith(fontSize: 10),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.label.copyWith(
              fontSize: 8,
              letterSpacing: 0.2,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _ChartButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _ChartButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primaryDark,
      borderRadius: BorderRadius.circular(AppSpacing.radiusSm + 1),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm + 1),
        child: SizedBox(
          height: 38,
          child: Center(
            child: Text(
              'Lihat perkembangan  ›',
              style: AppText.button.copyWith(fontSize: 12),
            ),
          ),
        ),
      ),
    );
  }
}
