import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'screens/halaman_beranda.dart';
import 'screens/halaman_gizi.dart';
import 'screens/halaman_kebiasaan.dart';
import 'screens/halaman_login.dart';
import 'screens/halaman_registrasi.dart';
import 'providers/habit_provider.dart';
import 'services/auth_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const SehatkuHarianApp());
}

class SehatkuHarianApp extends StatelessWidget {
  const SehatkuHarianApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => HabitProvider(),
      child: MaterialApp(
        title: 'Sehatku Harian',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
          useMaterial3: true,
        ),
        routes: {
          '/login': (_) => const HalamanLogin(),
          '/register': (_) => const HalamanRegistrasi(),
          '/home': (_) => const HalamanBeranda(),
          '/habits': (_) => const HalamanKebiasaan(),
          '/nutrition': (_) => const HalamanGizi(),
        },
        home: StreamBuilder(
          stream: AuthService().perubahanStatusLogin,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Scaffold(
                body: Center(child: Text('Gagal memeriksa status login.')),
              );
            }
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }
            return snapshot.data == null
                ? const HalamanLogin()
                : const HalamanBeranda();
          },
        ),
      ),
    );
  }
}
