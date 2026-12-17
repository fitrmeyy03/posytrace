import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/app_layout.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../core/widgets/posy_widgets.dart';
import '../../../../data/app_state.dart';
import '../../../shared/presentation/widgets/bersama.dart';

/// Daftar Artikel — edukasi dari bidan, bisa dicari dan disaring kategori.
class ArticlesPage extends StatefulWidget {
  const ArticlesPage({super.key});

  @override
  State<ArticlesPage> createState() => _ArticlesPageState();
}

class _ArticlesPageState extends State<ArticlesPage> {
  int _filter = 0;
  final _searchController = TextEditingController();
  static const _filters = ['Semua', ...kategoriArtikel];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _open(Artikel article) => bukaArtikel(context, article.id);

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final query = _searchController.text.trim().toLowerCase();
    final semua = app.artikelTerbit;
    final articles = semua.where((article) {
      if (_filter != 0 && article.kategori != _filters[_filter]) return false;
      if (query.isEmpty) return true;
      return '${article.judul} ${article.kategori} ${article.isi}'.toLowerCase().contains(query);
    }).toList();
    final fitur = _filter == 0 && query.isEmpty ? articles.firstOrNull : null;
    final sisa = articles.where((a) => a != fitur).toList();

    return AppScaffold(
      children: [
        const PageHeading(
          title: 'Artikel edukasi',
          subtitle: 'Panduan praktis untuk tumbuh kembang anak',
        ),
        const SizedBox(height: AppSpacing.gapMd),
        _SearchField(
          controller: _searchController,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: AppSpacing.gapSm),
        FilterChips(
          labels: _filters,
          index: _filter,
          onChanged: (i) => setState(() => _filter = i),
        ),
        const SizedBox(height: AppSpacing.gapMd),
        if (articles.isEmpty)
          InfoNote(
            semua.isEmpty
                ? 'Belum ada artikel dari bidan.'
                : 'Artikel tidak ditemukan. Coba kata lain atau pilih kategori Semua.',
            tinted: true,
          )
        else ...[
          if (fitur != null) ...[
            _FeaturedCard(article: fitur, onTap: () => _open(fitur)),
            if (sisa.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.gapMd),
              const SectionTitle('Pilihan untuk keluarga'),
            ],
          ],
          const SizedBox(height: AppSpacing.gapSm),
          ...sisa.map(
            (article) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _ArticleRow(article: article, onTap: () => _open(article)),
            ),
          ),
        ],
      ],
    );
  }
}

class _SearchField extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  const _SearchField({required this.controller, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: AppColors.segmentTrack,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.search_rounded,
            size: 20,
            color: AppColors.textSecondary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              style: AppText.caption.copyWith(color: AppColors.textPrimary),
              decoration: InputDecoration(
                isDense: true,
                filled: false,
                contentPadding: EdgeInsets.zero,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                hintText: 'Cari topik gizi, MP-ASI...',
                hintStyle: AppText.caption.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FeaturedCard extends StatelessWidget {
  final Artikel article;
  final VoidCallback onTap;

  const _FeaturedCard({required this.article, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.tint,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(color: AppColors.border),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 180,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    SampulArtikel(article),
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 0,
                      height: 76,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withValues(alpha: 0.22),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 18,
                      top: 14,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusPill,
                          ),
                        ),
                        child: Text(
                          'PILIHAN BIDAN',
                          style: AppText.label.copyWith(
                            fontSize: 9,
                            color: AppColors.deepOrange,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${article.kategori.toUpperCase()}  ·  '
                      '${article.menitBaca} MENIT BACA',
                      style: AppText.label.copyWith(
                        fontSize: 9,
                        color: AppColors.deepOrange,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      article.judul,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.h3.copyWith(fontSize: 17),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${article.namaPenulis}  ·  ${article.tanggalTerbit == null ? '' : fPendek(article.tanggalTerbit!)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.caption.copyWith(
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        _ReadButton(onTap: onTap),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReadButton extends StatelessWidget {
  final VoidCallback onTap;

  const _ReadButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primaryDark,
      borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          child: Text(
            'Baca  ›',
            style: AppText.label.copyWith(
              fontSize: 10,
              color: AppColors.white,
            ),
          ),
        ),
      ),
    );
  }
}

class _ArticleRow extends StatelessWidget {
  final Artikel article;
  final VoidCallback onTap;

  const _ArticleRow({required this.article, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(12),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 62,
            height: 62,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              border: Border.all(color: AppColors.border),
            ),
            child: SampulArtikel(article, kecil: true),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  article.kategori.toUpperCase(),
                  style: AppText.label.copyWith(
                    fontSize: 9,
                    color: AppColors.deepOrange,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  article.judul,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.caption.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${article.namaPenulis}  ·  ${article.menitBaca} menit',
                  style: AppText.caption.copyWith(fontSize: 9),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
