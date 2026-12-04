import 'package:material_ui/material_ui.dart';

import '../services/auth_service.dart';
import '../widgets/sehatku_drawer.dart';

class HalamanBeranda extends StatefulWidget {
  const HalamanBeranda({super.key});

  @override
  State<HalamanBeranda> createState() => _HalamanBerandaState();
}

class _HalamanBerandaState extends State<HalamanBeranda> {
  final _authService = AuthService();
  late Future<Map<String, dynamic>?> _futureProfil;
  String? _pesanError;

  @override
  void initState() {
    super.initState();
    _futureProfil = _authService.ambilProfil();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Dashboard SehatKu Harian')),
      drawer: const SehatkuDrawer(),
      body: Column(
        children: [
          if (_pesanError != null)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                _pesanError!,
                style: const TextStyle(color: Colors.red),
              ),
            ),
          Expanded(
            child: FutureBuilder<Map<String, dynamic>?>(
              future: _futureProfil,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Text('Gagal memuat profil: ${snapshot.error}'),
                  );
                }
                final profil = snapshot.data;
                if (profil == null) {
                  return const Center(child: Text('Profil tidak ditemukan'));
                }

                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const CircleAvatar(
                        radius: 40,
                        child: Icon(Icons.person, size: 40),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        profil['nama'] as String? ?? '-',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(profil['email'] as String? ?? '-'),
                      Text(profil['telepon'] as String? ?? '-'),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
