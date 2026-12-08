import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/daily_progress.dart';
import '../models/habit.dart';
import '../models/health_profile.dart';
import '../providers/daily_progress_provider.dart';
import '../providers/food_log_provider.dart';
import '../providers/habit_provider.dart';
import '../services/auth_service.dart';
import '../services/profile_service.dart';
import '../utils/app_colors.dart';
import '../widgets/app_brand_header.dart';
import '../widgets/sehatku_drawer.dart';
import 'halaman_kebiasaan.dart';

class HalamanBeranda extends StatefulWidget {
  const HalamanBeranda({super.key});

  @override
  State<HalamanBeranda> createState() => _HalamanBerandaState();
}

class _HalamanBerandaState extends State<HalamanBeranda> {
  late Future<HealthProfile?> _futureProfil;

  @override
  void initState() {
    super.initState();
    _futureProfil = _muatProfil();
    WidgetsBinding.instance.addPostFrameCallback((_) => _muatDataHariIni());
  }

  Future<void> _muatDataHariIni() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || !mounted) return;

    try {
      await Future.wait([
        context.read<DailyProgressProvider>().load(uid),
        context.read<HabitProvider>().loadHabits(uid),
        context.read<FoodLogProvider>().load(uid),
      ]);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Progres hari ini belum dapat dimuat.')),
      );
    }
  }

  Future<HealthProfile?> _muatProfil() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;

    final cached = await ProfileService().getCachedProfile(uid);
    if (cached != null) return cached;

    final profileData = await AuthService().ambilProfil();
    final healthProfile = profileData?['healthProfile'];
    if (healthProfile is Map) {
      return HealthProfile.fromMap(Map<String, dynamic>.from(healthProfile));
    }
    return null;
  }

  Future<void> _tambahAir() async {
    await _jalankanAksi(
      () => context.read<DailyProgressProvider>().addWater(250),
    );
  }

  Future<void> _tambahOlahraga() async {
    await _jalankanAksi(
      () => context.read<DailyProgressProvider>().addExercise(10),
    );
  }

  Future<void> _catatTidur() async {
    final entry = await showDialog<_SleepEntry>(
      context: context,
      builder: (_) => const SleepLogDialog(),
    );
    if (entry == null || !mounted) return;

    final startMinutes = entry.start.hour * 60 + entry.start.minute;
    final endMinutes = entry.end.hour * 60 + entry.end.minute;
    final duration = DailyProgress.sleepDurationMinutes(
      startMinutes: startMinutes,
      endMinutes: endMinutes,
    );
    if (duration == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Jam tidur dan jam bangun harus berbeda.'),
        ),
      );
      return;
    }

    await _jalankanAksi(
      () => context.read<DailyProgressProvider>().saveSleep(
        sleepMinutes: duration,
        sleepStart: entry.start.format(context),
        sleepEnd: entry.end.format(context),
      ),
    );
  }

  Future<void> _catatProgresKebiasaan(Habit habit) async {
    if (habit.id == null) return;
    final remaining = habit.target - habit.progress;
    if (remaining <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Target ${habit.name} hari ini sudah tercapai.'),
        ),
      );
      return;
    }

    final quickAmount = switch (habit.unit.toLowerCase()) {
      'kali' => remaining,
      'porsi' => remaining < 1 ? remaining : 1.0,
      'menit' => remaining < 5 ? remaining : 5.0,
      _ => null,
    };
    if (quickAmount != null) {
      await _jalankanAksi(
        () => context.read<HabitProvider>().addProgress(habit.id!, quickAmount),
      );
      return;
    }

    final amount = await showDialog<double>(
      context: context,
      builder: (_) => ProgressDialog(habit: habit),
    );
    if (amount == null || !mounted) return;

    await _jalankanAksi(
      () => context.read<HabitProvider>().addProgress(habit.id!, amount),
    );
  }

  Future<void> _jalankanAksi(Future<void> Function() action) async {
    try {
      await action();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Progres belum tersimpan. Coba lagi.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: const AppBrandHeader(compact: true),
      ),
      drawer: const SehatkuDrawer(),
      body: FutureBuilder<HealthProfile?>(
        future: _futureProfil,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _StateMessage(
              message: 'Profil belum dapat dimuat.',
              onRetry: () {
                setState(() {
                  _futureProfil = _muatProfil();
                });
              },
            );
          }

          final profile = snapshot.data;
          if (profile == null) {
            return _StateMessage(
              message: 'Lengkapi profil kesehatan untuk melihat dashboard.',
              actionLabel: 'Lengkapi Profil',
              onRetry: () => Navigator.pushNamed(context, '/profile'),
            );
          }
          return _buildDashboard(profile);
        },
      ),
    );
  }

  Widget _buildDashboard(HealthProfile profile) {
    final userName = profile.namaPanggilan.isEmpty
        ? 'Teman Sehat'
        : profile.namaPanggilan;
    final dailyProgress = context.watch<DailyProgressProvider>();
    final foodLogs = context.watch<FoodLogProvider>();
    final habits = context.watch<HabitProvider>().habits;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
      children: [
        _buildGreeting(profile, userName),
        const SizedBox(height: 24),
        const _SectionTitle(
          title: 'Ringkasan hari ini',
          subtitle: 'Mulai dari satu kebiasaan kecil hari ini.',
        ),
        const SizedBox(height: 12),
        _buildProgressGrid(profile, dailyProgress.today, foodLogs),
        const SizedBox(height: 24),
        _buildHabitProgress(habits),
        const SizedBox(height: 24),
        _buildFocusCard(profile),
        const SizedBox(height: 24),
        const _SectionTitle(
          title: 'Riwayat 7 hari',
          subtitle: 'Lihat konsistensimu dari hari ke hari.',
        ),
        const SizedBox(height: 12),
        _buildHistory(profile, dailyProgress),
        const SizedBox(height: 24),
        const _SectionTitle(
          title: 'Akses cepat',
          subtitle: 'Lanjutkan perjalanan sehatmu.',
        ),
        const SizedBox(height: 12),
        _buildQuickActions(),
      ],
    );
  }

  Widget _buildGreeting(HealthProfile profile, String userName) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primaryMint, Color(0xFF34D399)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Image.asset(
              'assets/images/maskot_minti_sapa.png',
              width: 104,
              height: 104,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Halo,',
                  style: TextStyle(color: AppColors.surface, fontSize: 16),
                ),
                Text(
                  '$userName!',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.surface,
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Minti siap menemani fokusmu: ${profile.fokusUtama}.',
                  style: const TextStyle(
                    color: AppColors.surface,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressGrid(
    HealthProfile profile,
    DailyProgress progress,
    FoodLogProvider foodLogs,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - 12) / 2;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _ProgressMetricCard(
              width: width,
              title: 'Hidrasi',
              value: '${progress.waterMl} / ${profile.targetAirMl} ml',
              caption: 'target air / hari',
              icon: Icons.water_drop_outlined,
              color: AppColors.aqua,
              progress: DailyProgress.percentage(
                progress.waterMl,
                profile.targetAirMl,
              ),
              quickActionLabel: '+250 ml',
              onQuickAction: _tambahAir,
            ),
            _ProgressMetricCard(
              width: width,
              title: 'Olahraga',
              value:
                  '${progress.exerciseMinutes} / ${profile.targetOlahragaMenit} menit',
              caption: 'target aktivitas',
              icon: Icons.directions_run_outlined,
              color: AppColors.primaryMint,
              progress: DailyProgress.percentage(
                progress.exerciseMinutes,
                profile.targetOlahragaMenit,
              ),
              quickActionLabel: '+10 menit',
              onQuickAction: _tambahOlahraga,
            ),
            _ProgressMetricCard(
              width: width,
              title: 'Tidur',
              value:
                  '${_formatMinutes(progress.sleepMinutes)} / ${_formatMinutes(profile.targetTidurMenit)}',
              caption: progress.sleepStart == null
                  ? 'belum dicatat'
                  : '${progress.sleepStart} - ${progress.sleepEnd}',
              icon: Icons.bedtime_outlined,
              color: AppColors.indigo,
              progress: DailyProgress.percentage(
                progress.sleepMinutes,
                profile.targetTidurMenit,
              ),
              quickActionLabel: 'Catat tidur',
              onQuickAction: _catatTidur,
            ),
            _ProgressMetricCard(
              width: width,
              title: 'Kalori',
              value:
                  '${foodLogs.totalCalories.round()} / ${profile.targetKaloriKcal} kkal',
              caption: 'catatan makan hari ini',
              icon: Icons.local_fire_department_outlined,
              color: AppColors.coral,
              progress: profile.targetKaloriKcal <= 0
                  ? 0
                  : (foodLogs.totalCalories / profile.targetKaloriKcal).clamp(
                      0.0,
                      1.0,
                    ),
              quickActionLabel: 'Catat makan',
              onQuickAction: () => Navigator.pushNamed(context, '/nutrition'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildHabitProgress(List<Habit> habits) {
    return Card(
      elevation: 0,
      color: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Kebiasaan tambahan hari ini',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Catat sedikit demi sedikit, lalu lihat progresnya.',
              style: TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            if (habits.isEmpty)
              const Text(
                'Belum ada kebiasaan tambahan. Pilih target dari menu Kebiasaan Tambahan.',
                style: TextStyle(color: AppColors.textSecondary),
              )
            else
              ...habits.map(
                (habit) => Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: _HabitProgressRow(
                    habit: habit,
                    onAdd: () => _catatProgresKebiasaan(habit),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistory(
    HealthProfile profile,
    DailyProgressProvider dailyProgress,
  ) {
    if (dailyProgress.isLoading && dailyProgress.history.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    return Card(
      elevation: 0,
      color: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _WeeklyProgressChart(
              history: dailyProgress.history,
              waterTarget: profile.targetAirMl,
              exerciseTarget: profile.targetOlahragaMenit,
              sleepTarget: profile.targetTidurMenit,
            ),
            const SizedBox(height: 20),
            for (final item in dailyProgress.history)
              _HistoryRow(
                progress: item,
                waterTarget: profile.targetAirMl,
                exerciseTarget: profile.targetOlahragaMenit,
                sleepTarget: profile.targetTidurMenit,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildFocusCard(HealthProfile profile) {
    return Card(
      elevation: 0,
      color: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Image.asset(
                _maskotUntukFokus(profile.fokusUtama),
                width: 76,
                height: 76,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Fokus minggu ini',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: profile.fokusPrioritas
                        .asMap()
                        .entries
                        .map(
                          (entry) => Chip(
                            label: Text('${entry.key + 1}. ${entry.value}'),
                            backgroundColor: AppColors.primaryMint.withValues(
                              alpha: 0.1,
                            ),
                            labelStyle: const TextStyle(
                              color: AppColors.primaryMint,
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                            side: BorderSide.none,
                          ),
                        )
                        .toList(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActions() {
    return Row(
      children: [
        Expanded(
          child: _QuickAction(
            icon: Icons.track_changes_outlined,
            title: 'Kebiasaan Tambahan',
            color: AppColors.primaryMint,
            onTap: () => Navigator.pushNamed(context, '/habits'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _QuickAction(
            icon: Icons.restaurant_outlined,
            title: 'Cek Gizi',
            color: AppColors.coral,
            onTap: () => Navigator.pushNamed(context, '/nutrition'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _QuickAction(
            icon: Icons.person_outline,
            title: 'Profil',
            color: AppColors.indigo,
            onTap: () => Navigator.pushNamed(context, '/profile'),
          ),
        ),
      ],
    );
  }
}

String _maskotUntukFokus(String fokus) {
  return switch (fokus) {
    'Perbanyak Minum Air' => 'assets/images/maskot_minti_haus.png',
    'Jaga Pola Makan' => 'assets/images/minti lapar.png',
    'Rutin Olahraga' => 'assets/images/maskot_minti_semangat.png',
    'Perbaiki Jam Tidur' => 'assets/images/maskot_minti_tidur.png',
    _ => 'assets/images/maskot_minti_semangat.png',
  };
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(subtitle, style: const TextStyle(color: AppColors.textSecondary)),
      ],
    );
  }
}

String _formatMinutes(int minutes) {
  final hours = minutes ~/ 60;
  final remainingMinutes = minutes % 60;
  if (hours == 0) return '$remainingMinutes mnt';
  if (remainingMinutes == 0) return '$hours jam';
  return '$hours jam $remainingMinutes mnt';
}

class _ProgressMetricCard extends StatelessWidget {
  const _ProgressMetricCard({
    required this.width,
    required this.title,
    required this.value,
    required this.caption,
    required this.icon,
    required this.color,
    required this.progress,
    required this.quickActionLabel,
    required this.onQuickAction,
  });

  final double width;
  final String title;
  final String value;
  final String caption;
  final IconData icon;
  final Color color;
  final double progress;
  final String quickActionLabel;
  final VoidCallback onQuickAction;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Card(
        elevation: 0,
        color: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: color.withValues(alpha: 0.12),
                foregroundColor: color,
                child: Icon(icon, size: 22),
              ),
              const SizedBox(height: 14),
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                caption,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 7,
                  backgroundColor: color.withValues(alpha: 0.12),
                  valueColor: AlwaysStoppedAnimation<Color>(color),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${(progress * 100).round()}% tercapai',
                style: TextStyle(
                  color: color,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: onQuickAction,
                  style: TextButton.styleFrom(
                    foregroundColor: color,
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(0, 32),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(quickActionLabel),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HabitProgressRow extends StatelessWidget {
  const _HabitProgressRow({required this.habit, required this.onAdd});

  final Habit habit;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final progress = (habit.progress / habit.target).clamp(0.0, 1.0);
    final value = habit.progress == habit.progress.roundToDouble()
        ? habit.progress.toInt().toString()
        : habit.progress.toStringAsFixed(1);
    final target = habit.target == habit.target.roundToDouble()
        ? habit.target.toInt().toString()
        : habit.target.toStringAsFixed(1);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                habit.name,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              LinearProgressIndicator(
                value: progress,
                minHeight: 6,
                borderRadius: BorderRadius.circular(8),
              ),
              const SizedBox(height: 4),
              Text(
                '$value / $target ${habit.unit}',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        IconButton(
          onPressed: onAdd,
          tooltip: habit.progress >= habit.target
              ? 'Target tercapai'
              : 'Tambah progres',
          icon: Icon(
            habit.progress >= habit.target
                ? Icons.check_circle_outline
                : Icons.add_circle_outline,
          ),
          color: habit.progress >= habit.target
              ? AppColors.primaryMint
              : AppColors.coral,
        ),
      ],
    );
  }
}

class _WeeklyProgressChart extends StatelessWidget {
  const _WeeklyProgressChart({
    required this.history,
    required this.waterTarget,
    required this.exerciseTarget,
    required this.sleepTarget,
  });

  final List<DailyProgress> history;
  final int waterTarget;
  final int exerciseTarget;
  final int sleepTarget;

  @override
  Widget build(BuildContext context) {
    final days = history.reversed.toList();
    const chartHeight = 132.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Pencapaian harian',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: chartHeight + 28,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final day in days)
                Expanded(
                  child: _ChartDay(
                    progress: day,
                    chartHeight: chartHeight,
                    waterTarget: waterTarget,
                    exerciseTarget: exerciseTarget,
                    sleepTarget: sleepTarget,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const Wrap(
          alignment: WrapAlignment.center,
          spacing: 14,
          runSpacing: 6,
          children: [
            _ChartLegend(color: AppColors.aqua, label: 'Air'),
            _ChartLegend(color: AppColors.primaryMint, label: 'Olahraga'),
            _ChartLegend(color: AppColors.indigo, label: 'Tidur'),
          ],
        ),
      ],
    );
  }
}

class _ChartDay extends StatelessWidget {
  const _ChartDay({
    required this.progress,
    required this.chartHeight,
    required this.waterTarget,
    required this.exerciseTarget,
    required this.sleepTarget,
  });

  final DailyProgress progress;
  final double chartHeight;
  final int waterTarget;
  final int exerciseTarget;
  final int sleepTarget;

  @override
  Widget build(BuildContext context) {
    final date = DateTime.tryParse(progress.date);
    final label = progress.date == DailyProgress.dateKey()
        ? 'Hari ini'
        : date?.day.toString() ?? '-';

    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        SizedBox(
          height: chartHeight,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                _ChartBar(
                  height:
                      chartHeight *
                      DailyProgress.percentage(progress.waterMl, waterTarget),
                  color: AppColors.aqua,
                ),
                const SizedBox(width: 2),
                _ChartBar(
                  height:
                      chartHeight *
                      DailyProgress.percentage(
                        progress.exerciseMinutes,
                        exerciseTarget,
                      ),
                  color: AppColors.primaryMint,
                ),
                const SizedBox(width: 2),
                _ChartBar(
                  height:
                      chartHeight *
                      DailyProgress.percentage(
                        progress.sleepMinutes,
                        sleepTarget,
                      ),
                  color: AppColors.indigo,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: progress.date == DailyProgress.dateKey()
                ? AppColors.textPrimary
                : AppColors.textSecondary,
            fontSize: 10,
            fontWeight: progress.date == DailyProgress.dateKey()
                ? FontWeight.w700
                : FontWeight.w400,
          ),
        ),
      ],
    );
  }
}

class _ChartBar extends StatelessWidget {
  const _ChartBar({required this.height, required this.color});

  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 7,
      height: height < 2 ? 2 : height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(5)),
      ),
    );
  }
}

class _ChartLegend extends StatelessWidget {
  const _ChartLegend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
        ),
      ],
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({
    required this.progress,
    required this.waterTarget,
    required this.exerciseTarget,
    required this.sleepTarget,
  });

  final DailyProgress progress;
  final int waterTarget;
  final int exerciseTarget;
  final int sleepTarget;

  @override
  Widget build(BuildContext context) {
    final date = DateTime.tryParse(progress.date);
    final isToday = progress.date == DailyProgress.dateKey();
    final dateLabel = isToday
        ? 'Hari ini'
        : date == null
        ? progress.date
        : '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}';

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            dateLabel,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _HistoryMetric(
                  label: 'Air',
                  value: '${progress.waterMl} ml',
                  progress: DailyProgress.percentage(
                    progress.waterMl,
                    waterTarget,
                  ),
                  color: AppColors.aqua,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _HistoryMetric(
                  label: 'Olahraga',
                  value: '${progress.exerciseMinutes} mnt',
                  progress: DailyProgress.percentage(
                    progress.exerciseMinutes,
                    exerciseTarget,
                  ),
                  color: AppColors.primaryMint,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _HistoryMetric(
                  label: 'Tidur',
                  value: _formatMinutes(progress.sleepMinutes),
                  progress: DailyProgress.percentage(
                    progress.sleepMinutes,
                    sleepTarget,
                  ),
                  color: AppColors.indigo,
                ),
              ),
            ],
          ),
          if (progress.mood != null) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: Chip(
                avatar: Image.asset(
                  _moodAsset(progress.mood),
                  width: 24,
                  height: 24,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) =>
                      const Icon(Icons.mood_outlined, size: 18),
                ),
                label: Text('Mood: ${_moodLabel(progress.mood)}'),
                visualDensity: VisualDensity.compact,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

String _moodAsset(String? mood) => switch (mood) {
  'happy' => 'assets/images/minti_mood_senang.png',
  'energetic' => 'assets/images/minti_mood_semangat.png',
  'neutral' => 'assets/images/minti_mood_biasa.png',
  'sad' => 'assets/images/minti_mood_sedih.png',
  'tired' => 'assets/images/minti_mood_lelah.png',
  'stressed' => 'assets/images/minti_mood_stres.png',
  _ => 'assets/images/minti_mood_biasa.png',
};

String _moodLabel(String? mood) => switch (mood) {
  'happy' => 'Senang',
  'energetic' => 'Semangat',
  'neutral' => 'Biasa',
  'sad' => 'Sedih',
  'tired' => 'Lelah',
  'stressed' => 'Stres',
  _ => 'Belum diketahui',
};

class _HistoryMetric extends StatelessWidget {
  const _HistoryMetric({
    required this.label,
    required this.value,
    required this.progress,
    required this.color,
  });

  final String label;
  final String value;
  final double progress;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 5,
            backgroundColor: color.withValues(alpha: 0.12),
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.title,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Ink(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          children: [
            Icon(icon, color: color),
            const SizedBox(height: 6),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SleepEntry {
  const _SleepEntry({required this.start, required this.end});

  final TimeOfDay start;
  final TimeOfDay end;
}

class SleepLogDialog extends StatefulWidget {
  const SleepLogDialog({super.key});

  @override
  State<SleepLogDialog> createState() => _SleepLogDialogState();
}

class _SleepLogDialogState extends State<SleepLogDialog> {
  TimeOfDay _start = const TimeOfDay(hour: 22, minute: 0);
  TimeOfDay _end = const TimeOfDay(hour: 6, minute: 0);

  Future<void> _pickStart() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _start,
      helpText: 'Pilih jam mulai tidur',
    );
    if (picked != null && mounted) setState(() => _start = picked);
  }

  Future<void> _pickEnd() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _end,
      helpText: 'Pilih jam bangun',
    );
    if (picked != null && mounted) setState(() => _end = picked);
  }

  @override
  Widget build(BuildContext context) {
    final duration = DailyProgress.sleepDurationMinutes(
      startMinutes: _start.hour * 60 + _start.minute,
      endMinutes: _end.hour * 60 + _end.minute,
    );

    return AlertDialog(
      title: const Text('Catat tidur'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Pilih waktu tidur dan bangun untuk menghitung durasi istirahatmu.',
          ),
          const SizedBox(height: 16),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.nightlight_outlined),
            title: const Text('Mulai tidur'),
            trailing: TextButton(
              onPressed: _pickStart,
              child: Text(_start.format(context)),
            ),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.wb_sunny_outlined),
            title: const Text('Jam bangun'),
            trailing: TextButton(
              onPressed: _pickEnd,
              child: Text(_end.format(context)),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Durasi: ${_formatMinutes(duration)}',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: duration == 0
              ? null
              : () => Navigator.pop(
                  context,
                  _SleepEntry(start: _start, end: _end),
                ),
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}

class _StateMessage extends StatelessWidget {
  const _StateMessage({
    required this.message,
    required this.onRetry,
    this.actionLabel = 'Coba Lagi',
  });

  final String message;
  final VoidCallback onRetry;
  final String actionLabel;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Image.asset(
                'assets/images/maskot_minti_sapa.png',
                width: 120,
                height: 120,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            TextButton(onPressed: onRetry, child: Text(actionLabel)),
          ],
        ),
      ),
    );
  }
}
