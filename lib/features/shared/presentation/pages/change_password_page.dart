import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/app_layout.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../data/app_state.dart';

/// Ganti Kata Sandi. Wajib saat pertama masuk dengan kata sandi sementara.
class ChangePasswordPage extends StatefulWidget {
  final bool wajib;
  const ChangePasswordPage({super.key, this.wajib = false});

  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> {
  final _old = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();
  String? _error;
  bool _memuat = false;

  @override
  void dispose() {
    _old.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    String? e;
    if (_old.text.isEmpty) {
      e = 'Isi kata sandi lama.';
    } else if (_new.text.length < 6) {
      e = 'Kata sandi baru minimal 6 karakter.';
    } else if (_new.text == _old.text) {
      e = 'Kata sandi baru harus berbeda dari yang lama.';
    } else if (_new.text != _confirm.text) {
      e = 'Konfirmasi kata sandi belum sama.';
    }
    setState(() => _error = e);
    if (e != null) return;
    FocusScope.of(context).unfocus();
    setState(() => _memuat = true);
    final app = context.appBaca;
    try {
      await app.gantiSandi(_old.text, _new.text);
      if (!mounted) return;
      showAppSnackBar(context, 'Kata sandi baru tersimpan.');
      if (widget.wajib) {
        Navigator.pushReplacementNamed(context, app.ruteBeranda);
      } else {
        Navigator.pop(context);
      }
    } on PesanGagal catch (g) {
      if (mounted) setState(() => _error = g.pesan);
    } catch (_) {
      if (mounted) setState(() => _error = 'Gagal menyimpan. Periksa koneksi lalu coba lagi.');
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  Future<void> _keluar() async {
    await context.appBaca.keluar();
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final body = ListView(
      padding: AppSpacing.pagePadding,
      children: [
        if (widget.wajib) ...[
          const SizedBox(height: 12),
          Text('Buat kata sandi baru', style: AppText.h2),
          const SizedBox(height: 6),
        ],
        Text(
          widget.wajib
              ? 'Anda masuk dengan kata sandi sementara. Ganti dulu dengan kata sandi Anda sendiri untuk melanjutkan.'
              : 'Buat kata sandi baru yang mudah Anda ingat.',
          style: AppText.body.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.gapLg),
        AppTextField(
          label: widget.wajib ? 'Kata Sandi Sementara' : 'Kata Sandi Lama',
          hint: '••••••••',
          icon: Icons.lock_outline_rounded,
          obscure: true,
          controller: _old,
        ),
        const SizedBox(height: AppSpacing.gapMd),
        AppTextField(
          label: 'Kata Sandi Baru',
          hint: '••••••••••',
          icon: Icons.lock_reset_rounded,
          obscure: true,
          controller: _new,
        ),
        const SizedBox(height: AppSpacing.gapMd),
        AppTextField(
          label: 'Konfirmasi Kata Sandi Baru',
          hint: '••••••••••',
          icon: Icons.lock_reset_rounded,
          obscure: true,
          controller: _confirm,
        ),
        const SizedBox(height: AppSpacing.gapSm),
        Text('Minimal 6 karakter.', style: AppText.caption),
        if (_error != null) ...[
          const SizedBox(height: AppSpacing.gapXs),
          Text(_error!, style: AppText.caption.copyWith(color: AppColors.danger)),
        ],
        const SizedBox(height: AppSpacing.gapLg),
        AppButton(
          _memuat ? 'Menyimpan…' : 'Simpan Kata Sandi Baru',
          expanded: true,
          onPressed: _memuat ? null : _save,
        ),
        if (widget.wajib) ...[
          const SizedBox(height: 8),
          AppButton('Keluar', expanded: true, variant: AppButtonVariant.ghost, onPressed: _keluar),
        ],
      ],
    );
    return PopScope(
      canPop: !widget.wajib,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: widget.wajib ? null : const AppBarHeader(title: 'Ganti Kata Sandi'),
        body: widget.wajib ? SafeArea(child: body) : body,
      ),
    );
  }
}
