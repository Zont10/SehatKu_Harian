import 'package:material_ui/material_ui.dart';

import '../services/onboarding_service.dart';
import '../utils/app_colors.dart';
import '../widgets/app_brand_header.dart';

class HalamanOnboarding extends StatefulWidget {
  const HalamanOnboarding({super.key, this.onSelesai});

  /// Callback opsional agar pemanggil dapat mengatur navigasi sendiri.
  ///
  /// Jika tidak diberikan, onboarding akan membuka route `/login`.
  final VoidCallback? onSelesai;

  @override
  State<HalamanOnboarding> createState() => _HalamanOnboardingState();
}

class _HalamanOnboardingState extends State<HalamanOnboarding> {
  final _pageController = PageController();
  final _onboardingService = OnboardingService();

  int _halamanAktif = 0;
  bool _sedangMenyimpan = false;

  static const _halaman = [
    _OnboardingPageData(
      title: 'Kenali SehatKu Harian',
      description:
          'Teman sederhana untuk membantu kamu membangun kebiasaan sehat '
          'setiap hari.',
      imagePath: 'assets/images/maskot_minti_sapa.png',
      color: AppColors.primaryMint,
      highlights: ['Kebiasaan sehat', 'Catatan harian'],
    ),
    _OnboardingPageData(
      title: 'Pantau Kebiasaan Sehat',
      description:
          'Catat minum air, makanan bergizi, dan aktivitas olahraga agar '
          'kemajuanmu lebih mudah terlihat.',
      imagePath: 'assets/images/maskot_minti_haus.png',
      color: AppColors.aqua,
      highlights: ['Minum air', 'Makanan & gizi', 'Olahraga'],
    ),
    _OnboardingPageData(
      title: 'Pahami Kondisi Tubuh',
      description:
          'Perhatikan tidur, mood, dan statistik kesehatan untuk mengenali '
          'pola tubuhmu dengan lebih baik.',
      imagePath: 'assets/images/maskot_minti_tidur.png',
      color: AppColors.indigo,
      highlights: ['Tidur', 'Mood', 'Statistik kesehatan'],
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _selesaikanOnboarding() async {
    if (_sedangMenyimpan) return;

    setState(() => _sedangMenyimpan = true);
    await _onboardingService.tandaiSelesai();

    if (!mounted) return;
    if (widget.onSelesai != null) {
      widget.onSelesai!();
    } else {
      Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
    }
  }

  void _lanjutkan() {
    if (_halamanAktif == _halaman.length - 1) {
      _selesaikanOnboarding();
      return;
    }

    _pageController.nextPage(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 16, 0),
              child: Row(
                children: [
                  const Expanded(child: AppBrandHeader(compact: true)),
                  TextButton(
                    onPressed: _sedangMenyimpan ? null : _selesaikanOnboarding,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.textSecondary,
                    ),
                    child: const Text('Lewati'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _halaman.length,
                onPageChanged: (index) {
                  setState(() => _halamanAktif = index);
                },
                itemBuilder: (context, index) {
                  return _OnboardingSlide(data: _halaman[index]);
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      _halaman.length,
                      (index) => _PageIndicator(
                        aktif: index == _halamanAktif,
                        color: _halaman[_halamanAktif].color,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _sedangMenyimpan ? null : _lanjutkan,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _halaman[_halamanAktif].color,
                        foregroundColor: AppColors.surface,
                        disabledBackgroundColor: _halaman[_halamanAktif].color
                            .withValues(alpha: 0.5),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 0,
                      ),
                      child: _sedangMenyimpan
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.surface,
                              ),
                            )
                          : Text(
                              _halamanAktif == _halaman.length - 1
                                  ? 'Mulai Sehat'
                                  : 'Berikutnya',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OnboardingSlide extends StatelessWidget {
  const _OnboardingSlide({required this.data});

  final _OnboardingPageData data;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(32, 16, 32, 16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 16),
          Container(
            height: 190,
            width: 190,
            decoration: BoxDecoration(
              color: data.color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: Image.asset(data.imagePath, fit: BoxFit.cover),
              ),
            ),
          ),
          const SizedBox(height: 36),
          Text(
            data.title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 28,
              fontWeight: FontWeight.w800,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            data.description,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 16,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 24),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: data.highlights
                .map(
                  (highlight) => Chip(
                    label: Text(highlight),
                    backgroundColor: data.color.withValues(alpha: 0.1),
                    labelStyle: TextStyle(
                      color: data.color,
                      fontWeight: FontWeight.w600,
                    ),
                    side: BorderSide.none,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }
}

class _PageIndicator extends StatelessWidget {
  const _PageIndicator({required this.aktif, required this.color});

  final bool aktif;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      margin: const EdgeInsets.symmetric(horizontal: 4),
      height: 8,
      width: aktif ? 24 : 8,
      decoration: BoxDecoration(
        color: aktif ? color : AppColors.textSecondary.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(8),
      ),
    );
  }
}

class _OnboardingPageData {
  const _OnboardingPageData({
    required this.title,
    required this.description,
    required this.imagePath,
    required this.color,
    required this.highlights,
  });

  final String title;
  final String description;
  final String imagePath;
  final Color color;
  final List<String> highlights;
}
