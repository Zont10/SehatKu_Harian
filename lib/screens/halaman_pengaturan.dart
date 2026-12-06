import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../services/auth_service.dart';
import '../utils/app_colors.dart';
import '../widgets/app_brand_header.dart';
import '../widgets/sehatku_drawer.dart';

class HalamanPengaturan extends StatefulWidget {
  const HalamanPengaturan({super.key});

  @override
  State<HalamanPengaturan> createState() => _HalamanPengaturanState();
}

class _HalamanPengaturanState extends State<HalamanPengaturan> {
  bool _sedangMengirim = false;

  Future<void> _kirimResetPassword() async {
    final email = FirebaseAuth.instance.currentUser?.email;
    if (email == null || email.isEmpty) {
      _tampilkanPesan('Email akun belum tersedia.');
      return;
    }

    setState(() => _sedangMengirim = true);
    try {
      await AuthService().kirimEmailResetKataSandi(email);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Email terkirim'),
          content: Text('Tautan perubahan kata sandi telah dikirim ke $email.'),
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
      _tampilkanPesan(error.message ?? 'Email reset gagal dikirim.');
    } finally {
      if (mounted) setState(() => _sedangMengirim = false);
    }
  }

  void _tampilkanPesan(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _tampilkanTentangAplikasi() async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.asset(
                'assets/images/logo_sehatku_harian.png',
                width: 36,
                height: 36,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'SehatKu Harian',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  Text(
                    'Versi 1.0.0',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Aplikasi pelacak kebiasaan sehat harian untuk membantu memantau hidrasi, olahraga, tidur, mood, informasi nilai gizi makanan, serta evaluasi capaian mingguan.',
            ),
            SizedBox(height: 12),
            Text(
              'Dikembangkan oleh Kelompok 2 (TIN6145):',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            SizedBox(height: 4),
            Text('• Claresta Nila Kusuma\n• Pramudya Tien Meylandri\n• Naufal Hanif R'),
            SizedBox(height: 12),
            Text(
              'Data gizi didukung oleh Open Food Facts API dan basis data gizi makanan Indonesia.',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: const AppBrandHeader(compact: true),
      ),
      drawer: const SehatkuDrawer(),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Pengaturan',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 26,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Kelola akun dan preferensi SehatKu Harian.',
            style: TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 20),
          Card(
            elevation: 0,
            color: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              children: [
                const ListTile(
                  title: Text(
                    'Akun & Keamanan',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Text('Kelola akses akunmu dengan aman.'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.email_outlined),
                  title: const Text('Email akun'),
                  subtitle: Text(user?.email ?? 'Email belum tersedia'),
                ),
                ListTile(
                  leading: const Icon(Icons.lock_reset_outlined),
                  title: const Text('Ubah kata sandi'),
                  subtitle: const Text('Kirim tautan perubahan ke email'),
                  trailing: _sedangMengirim
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.chevron_right),
                  onTap: _sedangMengirim ? null : _kirimResetPassword,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            elevation: 0,
            color: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
            ),
            child: ListTile(
              leading: const Icon(
                Icons.info_outline,
                color: AppColors.textSecondary,
              ),
              title: const Text('Tentang SehatKu Harian'),
              subtitle: const Text('Catat kebiasaan sehatmu setiap hari.'),
              trailing: const Icon(Icons.chevron_right),
              onTap: _tampilkanTentangAplikasi,
            ),
          ),
        ],
      ),
    );
  }
}
