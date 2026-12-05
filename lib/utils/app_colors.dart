import 'package:material_ui/material_ui.dart';

/// Warna yang digunakan oleh fitur onboarding SehatKu Harian.
///
/// Warna ini sengaja disimpan terpisah agar onboarding tidak mengubah
/// ThemeData global aplikasi yang sudah ada.
abstract final class AppColors {
  static const Color primaryMint = Color(0xFF10B981);
  static const Color softMint = Color(0xFFECFDF5);
  static const Color coral = Color(0xFFF97316);
  static const Color logoutCoral = Color(0xFFEF4444);
  static const Color aqua = Color(0xFF0EA5E9);
  static const Color indigo = Color(0xFF6366F1);

  static const Color background = Color(0xFFF4F9F6);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF1E293B);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color error = Color(0xFFDC2626);
  static const Color errorSurface = Color(0xFFFFF1F2);
}
