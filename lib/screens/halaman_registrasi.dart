import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../services/auth_service.dart';
import '../utils/app_colors.dart';

class HalamanRegistrasi extends StatefulWidget {
  const HalamanRegistrasi({super.key});

  @override
  State<HalamanRegistrasi> createState() => _HalamanRegistrasiState();
}

class _HalamanRegistrasiState extends State<HalamanRegistrasi> {
  final _formKey = GlobalKey<FormState>();
  final _authService = AuthService();
  final _namaController = TextEditingController();
  final _teleponController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _konfirmasiPasswordController = TextEditingController();

  bool _sedangProses = false;
  bool _kataSandiTerlihat = false;
  bool _konfirmasiKataSandiTerlihat = false;
  String? _pesanError;

  Future<void> _daftar() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _sedangProses = true;
      _pesanError = null;
    });

    try {
      await _authService.registrasi(
        _emailController.text.trim(),
        _passwordController.text,
        _namaController.text.trim(),
        _teleponController.text.trim(),
      );
      if (mounted) {
        Navigator.of(context).pushNamedAndRemoveUntil('/app', (_) => false);
      }
    } on FirebaseAuthException catch (error) {
      if (mounted) {
        setState(() {
          _pesanError = switch (error.code) {
            'email-already-in-use' => 'Email ini sudah terdaftar.',
            'invalid-email' => 'Format email tidak valid.',
            'weak-password' => 'Kata sandi terlalu lemah.',
            _ => 'Registrasi gagal: ${error.message ?? error.code}',
          };
        });
      }
    } on FirebaseException catch (error) {
      if (mounted) {
        setState(() {
          _pesanError =
              'Akun dibuat, tetapi profil gagal disimpan: ${error.message ?? error.code}';
        });
      }
    } finally {
      if (mounted) setState(() => _sedangProses = false);
    }
  }

  @override
  void dispose() {
    _namaController.dispose();
    _teleponController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _konfirmasiPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Column(
                children: [
                  const _RegisterBrandHeader(),
                  const SizedBox(height: 28),
                  Card(
                    elevation: 0,
                    color: AppColors.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'Buat akun baru',
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Mulai catat kebiasaan sehatmu hari ini.',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 22),
                            if (_pesanError != null) ...[
                              _RegisterErrorMessage(message: _pesanError!),
                              const SizedBox(height: 16),
                            ],
                            TextFormField(
                              controller: _namaController,
                              textInputAction: TextInputAction.next,
                              decoration: _inputDecoration(
                                label: 'Nama Lengkap',
                                icon: Icons.person_outline,
                              ),
                              validator: (value) =>
                                  value == null || value.trim().isEmpty
                                  ? 'Nama tidak boleh kosong'
                                  : null,
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _teleponController,
                              keyboardType: TextInputType.phone,
                              textInputAction: TextInputAction.next,
                              decoration: _inputDecoration(
                                label: 'Nomor Telepon',
                                icon: Icons.phone_outlined,
                              ),
                              validator: (value) =>
                                  value == null || value.trim().isEmpty
                                  ? 'Telepon tidak boleh kosong'
                                  : null,
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              decoration: _inputDecoration(
                                label: 'Email',
                                icon: Icons.email_outlined,
                              ),
                              validator: (value) =>
                                  value == null || !value.trim().contains('@')
                                  ? 'Email tidak valid'
                                  : null,
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _passwordController,
                              obscureText: !_kataSandiTerlihat,
                              textInputAction: TextInputAction.done,
                              decoration: _inputDecoration(
                                label: 'Kata Sandi',
                                icon: Icons.lock_outline,
                                suffixIcon: IconButton(
                                  tooltip: _kataSandiTerlihat
                                      ? 'Sembunyikan kata sandi'
                                      : 'Tampilkan kata sandi',
                                  onPressed: () => setState(
                                    () => _kataSandiTerlihat =
                                        !_kataSandiTerlihat,
                                  ),
                                  icon: Icon(
                                    _kataSandiTerlihat
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                  ),
                                ),
                              ),
                              validator: (value) =>
                                  value == null || value.length < 6
                                  ? 'Minimal 6 karakter'
                                  : null,
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _konfirmasiPasswordController,
                              obscureText: !_konfirmasiKataSandiTerlihat,
                              textInputAction: TextInputAction.done,
                              decoration: _inputDecoration(
                                label: 'Konfirmasi Kata Sandi',
                                icon: Icons.lock_reset_outlined,
                                suffixIcon: IconButton(
                                  tooltip: _konfirmasiKataSandiTerlihat
                                      ? 'Sembunyikan konfirmasi kata sandi'
                                      : 'Tampilkan konfirmasi kata sandi',
                                  onPressed: () => setState(
                                    () => _konfirmasiKataSandiTerlihat =
                                        !_konfirmasiKataSandiTerlihat,
                                  ),
                                  icon: Icon(
                                    _konfirmasiKataSandiTerlihat
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                  ),
                                ),
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Konfirmasi kata sandi wajib diisi';
                                }
                                if (value != _passwordController.text) {
                                  return 'Konfirmasi kata sandi tidak cocok';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 24),
                            SizedBox(
                              height: 54,
                              child: ElevatedButton(
                                onPressed: _sedangProses ? null : _daftar,
                                style: _primaryButtonStyle(),
                                child: _sedangProses
                                    ? const SizedBox(
                                        height: 22,
                                        width: 22,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: AppColors.surface,
                                        ),
                                      )
                                    : const Text('Daftar'),
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: _sedangProses
                                  ? null
                                  : () => Navigator.pop(context),
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.primaryMint,
                              ),
                              child: const Text('Sudah punya akun? Masuk'),
                            ),
                            TextButton.icon(
                              onPressed: _sedangProses
                                  ? null
                                  : () => Navigator.pushNamed(
                                      context,
                                      '/onboarding',
                                    ),
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.textSecondary,
                              ),
                              icon: const Icon(
                                Icons.slideshow_outlined,
                                size: 18,
                              ),
                              label: const Text('Lihat kembali onboarding'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String label,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(
        color: AppColors.textSecondary.withValues(alpha: 0.2),
      ),
    );

    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: AppColors.background,
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: const BorderSide(color: AppColors.primaryMint, width: 1.8),
      ),
      errorBorder: border.copyWith(
        borderSide: const BorderSide(color: AppColors.error),
      ),
      focusedErrorBorder: border.copyWith(
        borderSide: const BorderSide(color: AppColors.error, width: 1.8),
      ),
    );
  }

  ButtonStyle _primaryButtonStyle() {
    return ElevatedButton.styleFrom(
      backgroundColor: AppColors.primaryMint,
      foregroundColor: AppColors.surface,
      disabledBackgroundColor: AppColors.primaryMint.withValues(alpha: 0.5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 0,
      textStyle: const TextStyle(fontWeight: FontWeight.w700),
    );
  }
}

class _RegisterBrandHeader extends StatelessWidget {
  const _RegisterBrandHeader();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: Image.asset(
            'assets/images/maskot_minti.png',
            width: 118,
            height: 118,
            fit: BoxFit.cover,
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Bergabung dengan SehatKu',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 24,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Bangun kebiasaan sehat sedikit demi sedikit.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.textSecondary, height: 1.4),
        ),
      ],
    );
  }
}

class _RegisterErrorMessage extends StatelessWidget {
  const _RegisterErrorMessage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.errorSurface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline, color: AppColors.error, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: AppColors.error, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}
