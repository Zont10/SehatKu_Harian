import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'screens/halaman_beranda.dart';
import 'screens/halaman_form_kebiasaan.dart';
import 'screens/halaman_gizi.dart';
import 'screens/halaman_kebiasaan.dart';
import 'screens/halaman_login.dart';
import 'screens/halaman_onboarding.dart';
import 'screens/halaman_registrasi.dart';
import 'screens/halaman_setup_profil.dart';
import 'screens/halaman_wellness.dart';
import 'screens/halaman_pengaturan.dart';
import 'screens/halaman_olahraga.dart';
import 'providers/habit_provider.dart';
import 'providers/daily_progress_provider.dart';
import 'providers/workout_provider.dart';
import 'providers/food_log_provider.dart';
import 'providers/nutrition_check_provider.dart';
import 'services/auth_service.dart';
import 'services/onboarding_service.dart';
import 'services/profile_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const SehatkuHarianApp());
}

class SehatkuHarianApp extends StatelessWidget {
  const SehatkuHarianApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => HabitProvider()),
        ChangeNotifierProvider(create: (_) => DailyProgressProvider()),
        ChangeNotifierProvider(create: (_) => WorkoutProvider()),
        ChangeNotifierProvider(create: (_) => FoodLogProvider()),
        ChangeNotifierProvider(create: (_) => NutritionCheckProvider()),
      ],
      child: MaterialApp(
        title: 'Sehatku Harian',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
          useMaterial3: true,
        ),
        routes: {
          '/login': (_) => const HalamanLogin(),
          '/register': (_) => const HalamanRegistrasi(),
          '/onboarding': (_) => const HalamanOnboarding(),
          '/setup-profile': (_) => const HalamanSetupProfil(),
          '/profile': (_) => const HalamanSetupProfil(modeEdit: true),
          '/app': (_) => const _GerbangAplikasi(),
          '/home': (_) => const HalamanBeranda(),
          '/habits': (_) => const HalamanKebiasaan(),
          '/habit-form': (_) => const HalamanFormKebiasaan(),
          '/nutrition': (_) => const HalamanGizi(),
          '/hydration': (_) =>
              const HalamanWellness(feature: WellnessFeature.hydration),
          '/exercise': (_) => const HalamanOlahraga(),
          '/sleep-mood': (_) =>
              const HalamanWellness(feature: WellnessFeature.sleepMood),
          '/weekly': (_) =>
              const HalamanWellness(feature: WellnessFeature.weekly),
          '/settings': (_) => const HalamanPengaturan(),
        },
        home: const _GerbangAplikasi(),
      ),
    );
  }
}

class _GerbangAplikasi extends StatefulWidget {
  const _GerbangAplikasi();

  @override
  State<_GerbangAplikasi> createState() => _GerbangAplikasiState();
}

class _GerbangAplikasiState extends State<_GerbangAplikasi> {
  final _authService = AuthService();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: _authService.perubahanStatusLogin,
      builder: (context, authSnapshot) {
        if (authSnapshot.hasError) {
          return const Scaffold(
            body: Center(child: Text('Gagal memeriksa status login.')),
          );
        }

        if (authSnapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final user = authSnapshot.data;
        if (user == null) return const _GerbangPenggunaTamu();
        return _GerbangProfil(userId: user.uid);
      },
    );
  }
}

class _GerbangPenggunaTamu extends StatefulWidget {
  const _GerbangPenggunaTamu();

  @override
  State<_GerbangPenggunaTamu> createState() => _GerbangPenggunaTamuState();
}

class _GerbangPenggunaTamuState extends State<_GerbangPenggunaTamu> {
  late final Future<bool> _onboardingSelesai;

  @override
  void initState() {
    super.initState();
    _onboardingSelesai = OnboardingService().sudahSelesai();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _onboardingSelesai,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Scaffold(
            body: Center(child: Text('Gagal memuat onboarding.')),
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return snapshot.data == true
            ? const HalamanLogin()
            : const HalamanOnboarding();
      },
    );
  }
}

class _GerbangProfil extends StatefulWidget {
  const _GerbangProfil({required this.userId});

  final String userId;

  @override
  State<_GerbangProfil> createState() => _GerbangProfilState();
}

class _GerbangProfilState extends State<_GerbangProfil> {
  late final Future<bool> _profilSelesai;

  @override
  void initState() {
    super.initState();
    _profilSelesai = ProfileService().isProfileSetupComplete(widget.userId);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _profilSelesai,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Scaffold(
            body: Center(child: Text('Gagal memuat profil kesehatan.')),
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return snapshot.data == true
            ? const HalamanBeranda()
            : const HalamanSetupProfil();
      },
    );
  }
}
