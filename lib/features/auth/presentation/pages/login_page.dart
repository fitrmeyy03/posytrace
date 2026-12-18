import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../data/app_state.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_mascot.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../core/widgets/brand_logo.dart';

/// Login — satu layar masuk untuk kader, bidan, dan orang tua.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _phone = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  String? _phoneError;
  String? _passwordError;

  @override
  void dispose() {
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  bool _memuat = false;
  String? _galat;

  Future<void> _submit() async {
    final phone = normalisasiHp(_phone.text);
    setState(() {
      _phoneError = hpValid(phone) ? null : 'Nomor HP diawali 08, 10–14 digit';
      _passwordError =
          _password.text.length < 6 ? 'Kata sandi minimal 6 karakter' : null;
      _galat = null;
    });
    if (_phoneError != null || _passwordError != null) return;
    FocusScope.of(context).unfocus();
    setState(() => _memuat = true);
    final app = context.appBaca;
    try {
      final saya = await app.masuk(phone, _password.text);
      if (!mounted) return;
      Navigator.pushReplacementNamed(
        context,
        saya.sandiSementara ? '/ganti-sandi-wajib' : app.ruteBeranda,
      );
    } on PesanGagal catch (e) {
      if (mounted) setState(() => _galat = e.pesan);
    } catch (_) {
      if (mounted) {
        setState(() => _galat = 'Gagal masuk. Periksa koneksi internet lalu coba lagi.');
      }
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  void _isiContoh(String hp) {
    _phone.text = fHp(hp);
    _password.text = 'posytrace';
    _submit();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
          children: [
            Center(
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.border),
                  boxShadow: [AppColors.cardShadow],
                ),
                child: const AppMascot(size: 88),
              ),
            ),
            const SizedBox(height: 14),
            const Center(child: BrandWordmark(fontSize: 26)),
            const SizedBox(height: 6),
            Center(
              child: Text(
                'Pemantauan tumbuh kembang balita',
                style: AppText.caption,
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 2),
            Center(
              child: Text(
                context.app.namaPosyandu,
                style: AppText.caption.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.deepOrange,
                ),
              ),
            ),
            const SizedBox(height: 28),
            AppTextField(
              label: 'Nomor HP',
              hint: '0812 3456 7890',
              icon: Icons.phone_outlined,
              controller: _phone,
              keyboardType: TextInputType.phone,
              errorText: _phoneError,
            ),
            const SizedBox(height: 14),
            AppTextField(
              label: 'Kata Sandi',
              hint: '••••••••',
              icon: Icons.lock_outline_rounded,
              controller: _password,
              obscure: _obscure,
              errorText: _passwordError,
              suffix: IconButton(
                onPressed: () => setState(() => _obscure = !_obscure),
                icon: Icon(
                  _obscure
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 20,
                ),
              ),
            ),
            const SizedBox(height: 20),
            if (_galat != null) ...[
              Text(_galat!,
                  style: AppText.caption.copyWith(color: AppColors.danger)),
              const SizedBox(height: 10),
            ],
            AppButton(_memuat ? 'Memeriksa…' : 'Masuk',
                expanded: true, onPressed: _memuat ? null : _submit),
            const SizedBox(height: 14),
            RichText(
              textAlign: TextAlign.center,
              text: TextSpan(
                style: AppText.caption,
                children: const [
                  TextSpan(text: 'Lupa kata sandi? Orang tua minta reset ke '),
                  TextSpan(
                    text: 'kader',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.deepOrange,
                    ),
                  ),
                  TextSpan(text: ', kader minta ke '),
                  TextSpan(
                    text: 'bidan',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.deepOrange,
                    ),
                  ),
                  TextSpan(text: '.'),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const InfoNote(
              'Akun dibuatkan oleh kader atau bidan posyandu, tidak ada pendaftaran mandiri.',
            ),
            if (context.app.modeContoh) ...[
              const SizedBox(height: 18),
              AppCard(
                color: AppColors.subtle,
                shadow: false,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Mode contoh', style: AppText.title),
                    const SizedBox(height: 2),
                    Text(
                      'Aplikasi belum tersambung ke Firebase. Data yang tampil '
                      'adalah data contoh dan hilang saat aplikasi ditutup. '
                      'Kata sandi semua akun contoh: posytrace.',
                      style: AppText.caption.copyWith(height: 1.45),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final (label, hp) in const [
                          ('Kader', '081234567890'),
                          ('Orang Tua', '081398765432'),
                          ('Bidan', '081211112222'),
                        ])
                          ActionChip(
                            label: Text('Masuk sebagai $label'),
                            onPressed: _memuat ? null : () => _isiContoh(hp),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
