import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../services/auth_service.dart';
import '../utils/app_colors.dart';

class HalamanLogin extends StatefulWidget {
  const HalamanLogin({super.key});

  @override
  State<HalamanLogin> createState() => _HalamanLoginState();
}

class _HalamanLoginState extends State<HalamanLogin> {
  final _formKey = GlobalKey<FormState>();
  final _authService = AuthService();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _sedangProses = false;
  bool _kataSandiTerlihat = false;
  String? _pesanError;

  Future<void> _masuk() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _sedangProses = true;
      _pesanError = null;
    });

    try {
      await _authService.login(
        _emailController.text.trim(),
        _passwordController.text,
      );
      if (!mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil('/app', (_) => false);
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      setState(() {
        _pesanError = switch (error.code) {
          'user-not-found' ||
          'wrong-password' ||
          'invalid-credential' => 'Email atau kata sandi salah.',
          'invalid-email' => 'Format email tidak valid.',
          _ => 'Login gagal: ${error.message ?? error.code}',
        };
      });
    } finally {
      if (mounted) setState(() => _sedangProses = false);
    }
  }

  Future<void> _lupaKataSandi() async {
    final email = await showDialog<String>(
      context: context,
      builder: (_) =>
          _ResetPasswordDialog(initialEmail: _emailController.text.trim()),
    );
    if (email == null || email.isEmpty || !mounted) return;

    setState(() => _sedangProses = true);
    try {
      await _authService.kirimEmailResetKataSandi(email);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Email terkirim'),
          content: Text(
            'Tautan untuk mengubah kata sandi telah dikirim ke $email. '
            'Periksa juga folder spam jika belum terlihat.',
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Mengerti'),
            ),
          ],
        ),
      );
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      final message = switch (error.code) {
        'invalid-email' => 'Format email tidak valid.',
        'user-not-found' =>
          'Email belum terdaftar. Periksa kembali alamat emailmu.',
        _ => 'Email reset gagal dikirim. Coba lagi.',
      };
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _sedangProses = false);
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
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
                  const _AuthBrandHeader(
                    title: 'Selamat datang kembali',
                    subtitle: 'Masuk untuk melanjutkan perjalanan sehatmu.',
                  ),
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
                              'Masuk ke akun',
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Kelola kebiasaan sehatmu dengan lebih mudah.',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 22),
                            if (_pesanError != null) ...[
                              _AuthErrorMessage(message: _pesanError!),
                              const SizedBox(height: 16),
                            ],
                            TextFormField(
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              decoration: _inputDecoration(
                                label: 'Email',
                                icon: Icons.email_outlined,
                              ),
                              validator: (value) =>
                                  value == null || value.trim().isEmpty
                                  ? 'Email tidak boleh kosong'
                                  : null,
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _passwordController,
                              obscureText: !_kataSandiTerlihat,
                              textInputAction: TextInputAction.done,
                              onFieldSubmitted: (_) {
                                if (!_sedangProses) _masuk();
                              },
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
                                  value == null || value.isEmpty
                                  ? 'Kata sandi tidak boleh kosong'
                                  : null,
                            ),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: _sedangProses
                                    ? null
                                    : _lupaKataSandi,
                                style: TextButton.styleFrom(
                                  foregroundColor: AppColors.primaryMint,
                                ),
                                child: const Text('Lupa kata sandi?'),
                              ),
                            ),
                            const SizedBox(height: 24),
                            SizedBox(
                              height: 54,
                              child: ElevatedButton(
                                onPressed: _sedangProses ? null : _masuk,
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
                                    : const Text('Masuk'),
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: _sedangProses
                                  ? null
                                  : () => Navigator.pushNamed(
                                      context,
                                      '/register',
                                    ),
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.primaryMint,
                              ),
                              child: const Text(
                                'Belum punya akun? Daftar di sini',
                              ),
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

class _ResetPasswordDialog extends StatefulWidget {
  const _ResetPasswordDialog({required this.initialEmail});

  final String initialEmail;

  @override
  State<_ResetPasswordDialog> createState() => _ResetPasswordDialogState();
}

class _ResetPasswordDialogState extends State<_ResetPasswordDialog> {
  late final TextEditingController _controller;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final email = _controller.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(() => _error = 'Masukkan email yang valid.');
      return;
    }
    Navigator.pop(context, email);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Lupa kata sandi?'),
      content: TextField(
        controller: _controller,
        autofocus: widget.initialEmail.isEmpty,
        keyboardType: TextInputType.emailAddress,
        onSubmitted: (_) => _submit(),
        decoration: InputDecoration(labelText: 'Email akun', errorText: _error),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Kirim email')),
      ],
    );
  }
}

class _AuthBrandHeader extends StatelessWidget {
  const _AuthBrandHeader({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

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
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 24,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.textSecondary, height: 1.4),
        ),
      ],
    );
  }
}

class _AuthErrorMessage extends StatelessWidget {
  const _AuthErrorMessage({required this.message});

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
