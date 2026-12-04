import 'package:shared_preferences/shared_preferences.dart';

class OnboardingService {
  static const String _onboardingSelesaiKey = 'onboarding_selesai';

  Future<bool> sudahSelesai() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getBool(_onboardingSelesaiKey) ?? false;
  }

  Future<void> tandaiSelesai() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(_onboardingSelesaiKey, true);
  }

  /// Dipakai saat pengujian atau bila onboarding ingin ditampilkan kembali.
  Future<void> reset() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_onboardingSelesaiKey);
  }
}
