import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../services/auth_service.dart';

class SehatkuDrawer extends StatelessWidget {
  const SehatkuDrawer({super.key});

  static const _destinations = [
    ('/home', 'Beranda', Icons.home_outlined),
    ('/habits', 'Pelacak Kebiasaan', Icons.track_changes_outlined),
    ('/nutrition', 'Cek Gizi Makanan', Icons.restaurant_outlined),
  ];

  Future<void> _logout(BuildContext context) async {
    try {
      await AuthService().logout();
      if (!context.mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
    } on FirebaseException catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Logout gagal: ${error.message ?? error.code}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentRoute = ModalRoute.of(context)?.settings.name;
    final user = FirebaseAuth.instance.currentUser;

    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            UserAccountsDrawerHeader(
              accountName: Text(user?.displayName ?? 'SehatKu Harian'),
              accountEmail: Text(user?.email ?? ''),
              currentAccountPicture: const CircleAvatar(
                child: Icon(Icons.person_outline),
              ),
            ),
            for (final (route, label, icon) in _destinations)
              ListTile(
                leading: Icon(icon),
                title: Text(label),
                selected: currentRoute == route,
                onTap: () {
                  Navigator.pop(context);
                  if (currentRoute != route) {
                    Navigator.of(context).pushReplacementNamed(route);
                  }
                },
              ),
            const Spacer(),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Keluar'),
              onTap: () => _logout(context),
            ),
          ],
        ),
      ),
    );
  }
}
