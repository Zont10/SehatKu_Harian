import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../models/health_profile.dart';
import '../services/auth_service.dart';
import '../utils/app_colors.dart';
import 'app_brand_header.dart';

class SehatkuDrawer extends StatefulWidget {
  const SehatkuDrawer({super.key});

  @override
  State<SehatkuDrawer> createState() => _SehatkuDrawerState();
}

class _SehatkuDrawerState extends State<SehatkuDrawer> {
  late final Future<_DrawerAccount> _account;

  static const _mainDestinations = [
    ('/home', 'Beranda', Icons.home_outlined),
    ('/hydration', 'Hidrasi & Minum Air', Icons.water_drop_outlined),
    ('/nutrition', 'Cek & Input Gizi Makanan', Icons.restaurant_outlined),
    ('/exercise', 'Pelacak Olahraga', Icons.directions_run_outlined),
    ('/sleep-mood', 'Tidur & Mood Harian', Icons.bedtime_outlined),
    ('/habits', 'Kebiasaan Tambahan', Icons.track_changes_outlined),
  ];

  static const _accountDestinations = [
    ('/weekly', 'Evaluasi Mingguan', Icons.bar_chart_outlined),
    ('/profile', 'Profil Kesehatan', Icons.person_outline),
    ('/settings', 'Pengaturan', Icons.settings_outlined),
  ];

  @override
  void initState() {
    super.initState();
    _account = _loadAccount();
  }

  Future<_DrawerAccount> _loadAccount() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const _DrawerAccount(
        name: 'Teman Sehat',
        email: '',
        focus: 'Perbanyak Minum Air',
      );
    }

    try {
      final data = await AuthService().ambilProfil();
      final healthProfileData = data?['healthProfile'];
      final healthProfile = healthProfileData is Map
          ? HealthProfile.fromMap(Map<String, dynamic>.from(healthProfileData))
          : null;
      final name = data?['nama'] as String?;
      return _DrawerAccount(
        name: name?.trim().isNotEmpty == true
            ? name!.trim()
            : healthProfile?.namaPanggilan.isNotEmpty == true
            ? healthProfile!.namaPanggilan
            : user.displayName ?? 'Teman Sehat',
        email: user.email ?? '',
        focus: healthProfile?.fokusUtama ?? 'Perbanyak Minum Air',
      );
    } catch (_) {
      return _DrawerAccount(
        name: user.displayName ?? 'Teman Sehat',
        email: user.email ?? '',
        focus: 'Perbanyak Minum Air',
      );
    }
  }

  Future<void> _logout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text(
          'Kamu perlu login kembali untuk mengakses data kesehatanmu.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.logoutCoral,
              foregroundColor: AppColors.surface,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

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

    return Drawer(
      backgroundColor: AppColors.background,
      child: SafeArea(
        child: Column(
          children: [
            FutureBuilder<_DrawerAccount>(
              future: _account,
              builder: (context, snapshot) {
                final account =
                    snapshot.data ??
                    const _DrawerAccount(
                      name: 'Teman Sehat',
                      email: '',
                      focus: 'Perbanyak Minum Air',
                    );
                return _DrawerHeader(account: account);
              },
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  for (final destination in _mainDestinations)
                    _buildDestination(context, currentRoute, destination),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    child: Divider(height: 1),
                  ),
                  for (final destination in _accountDestinations)
                    _buildDestination(context, currentRoute, destination),
                ],
              ),
            ),
            const Divider(indent: 20, endIndent: 20),
            _DrawerItem(
              icon: Icons.logout,
              label: 'Keluar',
              color: AppColors.logoutCoral,
              onTap: () => _logout(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDestination(
    BuildContext context,
    String? currentRoute,
    (String, String, IconData) destination,
  ) {
    final (route, label, icon) = destination;
    final selected = route == '/home'
        ? currentRoute == '/home' ||
              currentRoute == '/app' ||
              currentRoute == null
        : currentRoute == route;
    return _DrawerItem(
      icon: icon,
      label: label,
      selected: selected,
      onTap: () {
        Navigator.pop(context);
        if (currentRoute != route) {
          Navigator.of(context).pushReplacementNamed(route);
        }
      },
    );
  }
}

class _DrawerAccount {
  const _DrawerAccount({
    required this.name,
    required this.email,
    required this.focus,
  });

  final String name;
  final String email;
  final String focus;
}

class _DrawerHeader extends StatelessWidget {
  const _DrawerHeader({required this.account});

  final _DrawerAccount account;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      decoration: const BoxDecoration(
        color: AppColors.softMint,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppBrandHeader(),
          const SizedBox(height: 16),
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Image.asset(
                  'assets/images/maskot_minti_sapa.png',
                  width: 64,
                  height: 64,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Halo, ${account.name}!',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      account.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryMint.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'Fokus: ${account.focus}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.primaryMint,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  const _DrawerItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
    this.color,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool selected;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(
        icon,
        color:
            color ??
            (selected ? AppColors.primaryMint : AppColors.textSecondary),
      ),
      title: Text(
        label,
        style: TextStyle(
          color:
              color ??
              (selected ? AppColors.primaryMint : AppColors.textPrimary),
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
      selected: selected,
      selectedTileColor: AppColors.primaryMint.withValues(alpha: 0.1),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      onTap: onTap,
    );
  }
}
