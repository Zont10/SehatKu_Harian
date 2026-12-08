import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/health_profile.dart';
import '../models/workout_session.dart';
import '../providers/daily_progress_provider.dart';
import '../providers/workout_provider.dart';
import '../services/profile_service.dart';
import '../utils/app_colors.dart';
import '../widgets/app_brand_header.dart';
import '../widgets/sehatku_drawer.dart';
import 'halaman_rincian_olahraga.dart';

class HalamanOlahraga extends StatefulWidget {
  const HalamanOlahraga({super.key});

  @override
  State<HalamanOlahraga> createState() => _HalamanOlahragaState();
}

class _HalamanOlahragaState extends State<HalamanOlahraga> {
  late final Future<HealthProfile?> _futureProfile;
  WorkoutActivity _activity = WorkoutActivity.defaults.first;
  WorkoutIntensity _intensity = WorkoutIntensity.moderate;
  Timer? _timer;
  DateTime? _startedAt;
  Duration _accumulated = Duration.zero;
  bool _hasStarted = false;
  bool _isSaving = false;

  Duration get _elapsed {
    if (_startedAt == null) return _accumulated;
    return _accumulated + DateTime.now().difference(_startedAt!);
  }

  bool get _isRunning => _timer != null;

  @override
  void initState() {
    super.initState();
    _futureProfile = _loadProfile();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadSessions());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<HealthProfile?> _loadProfile() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;
    return ProfileService().getCachedProfile(uid);
  }

  Future<void> _loadSessions() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || !mounted) return;
    final workoutProvider = context.read<WorkoutProvider>();
    final dailyProgress = context.read<DailyProgressProvider>();
    await workoutProvider.load(uid);
    await dailyProgress.load(uid);
  }

  void _pilihAktivitas(WorkoutActivity activity) {
    if (_hasStarted) return;
    setState(() => _activity = activity);
  }

  Future<void> _tambahKustom() async {
    if (_hasStarted) return;
    final selection = await showDialog<_CustomWorkoutSelection>(
      context: context,
      builder: (_) => const _CustomWorkoutDialog(),
    );
    if (selection == null || !mounted) return;
    setState(() {
      _activity = selection.activity;
      _intensity = selection.intensity;
    });
  }

  void _toggleTimer() {
    if (_isRunning) {
      _timer?.cancel();
      setState(() {
        _accumulated = _elapsed;
        _startedAt = null;
        _timer = null;
      });
      return;
    }

    setState(() {
      _hasStarted = true;
      _startedAt ??= DateTime.now();
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    });
  }

  Future<void> _selesaikan(HealthProfile profile) async {
    if (_isRunning) {
      _timer?.cancel();
      setState(() {
        _accumulated = _elapsed;
        _startedAt = null;
        _timer = null;
      });
    }
    final duration = _elapsed;
    if (duration.inSeconds < 1 || _isSaving) return;

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final workoutProvider = context.read<WorkoutProvider>();
    final dailyProgress = context.read<DailyProgressProvider>();
    setState(() => _isSaving = true);

    final session = WorkoutSession(
      activityName: _activity.name,
      category: _activity.category,
      intensity: _intensity,
      durationSeconds: duration.inSeconds,
      caloriesKcal: WorkoutSession.estimateCalories(
        weightKg: profile.beratBadan,
        met: _activity.met,
        durationSeconds: duration.inSeconds,
        intensity: _intensity,
      ),
      startedAt: DateTime.now().subtract(duration),
      completedAt: DateTime.now(),
    );

    try {
      await workoutProvider.save(uid, session);
      await dailyProgress.addExercise(session.durationMinutes);
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => HalamanRincianOlahraga(
            session: session,
            targetMinutes: profile.targetOlahragaMenit,
          ),
        ),
      );
      if (mounted) _resetTimer();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sesi olahraga belum tersimpan.')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _resetTimer() {
    setState(() {
      _timer?.cancel();
      _timer = null;
      _startedAt = null;
      _accumulated = Duration.zero;
      _hasStarted = false;
    });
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
        future: _futureProfile,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final profile = snapshot.data;
          if (profile == null) {
            return const Center(
              child: Text('Profil kesehatan belum tersedia.'),
            );
          }
          return _buildBody(profile);
        },
      ),
    );
  }

  Widget _buildBody(HealthProfile profile) {
    final minutes = (_elapsed.inSeconds / 60).floor();
    final dailyProgress = context.watch<DailyProgressProvider>();
    final workoutProvider = context.watch<WorkoutProvider>();
    final targetSeconds = profile.targetOlahragaMenit * 60;
    final sessionProgress = targetSeconds <= 0
        ? 0.0
        : (_elapsed.inSeconds / targetSeconds).clamp(0.0, 1.0);
    final todayMinutes =
        dailyProgress.today.exerciseMinutes + (_elapsed.inSeconds / 60).ceil();
    final speech = !_hasStarted
        ? 'Pilih olahragamu hari ini! Yuk gerak biar makin bugar.'
        : _isRunning
        ? 'Keren! Kamu sudah ${_activity.name} selama $minutes menit, lanjut terus.'
        : 'Sesi dijeda. Siap lanjut lagi?';

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
      children: [
        const Text(
          'Pelacak Olahraga',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 26,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Pilih aktivitas, mulai stopwatch, dan catat progresmu.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 18),
        _buildActivityPicker(),
        const SizedBox(height: 16),
        Card(
          elevation: 0,
          color: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Image.asset(
                      'assets/images/maskot_minti_semangat.png',
                      width: 92,
                      height: 105,
                      fit: BoxFit.contain,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.softMint,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          speech,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  _activity.name.toUpperCase(),
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 4),
                _WorkoutProgressRing(
                  progress: sessionProgress,
                  activityName: _activity.name,
                  duration: _elapsed,
                ),
                Text(
                  'Target ${profile.targetOlahragaMenit} menit',
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _MetricPill(
                      label: 'Kalori',
                      value: '${_estimatedCalories(profile)} kkal',
                      color: AppColors.coral,
                    ),
                    const SizedBox(width: 10),
                    _MetricPill(
                      label: 'Intensitas',
                      value: _intensityLabel(_intensity),
                      color: AppColors.primaryMint,
                    ),
                    _MetricPill(
                      label: 'Hari ini',
                      value: '$todayMinutes mnt',
                      color: AppColors.aqua,
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                if (!_hasStarted)
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _isSaving ? null : _toggleTimer,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.coral,
                        foregroundColor: AppColors.surface,
                        minimumSize: const Size.fromHeight(52),
                      ),
                      icon: const Icon(Icons.play_arrow),
                      label: Text('Mulai ${_activity.name}'),
                    ),
                  )
                else
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _isSaving ? null : _toggleTimer,
                        icon: Icon(_isRunning ? Icons.pause : Icons.play_arrow),
                        label: Text(_isRunning ? 'Jeda' : 'Lanjutkan'),
                      ),
                      FilledButton.icon(
                        onPressed: _isSaving
                            ? null
                            : () => _selesaikan(profile),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.coral,
                          foregroundColor: AppColors.surface,
                        ),
                        icon: _isSaving
                            ? const SizedBox(
                                height: 18,
                                width: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.surface,
                                ),
                              )
                            : const Icon(Icons.stop),
                        label: const Text('Selesai'),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        _buildWorkoutHistory(
          workoutProvider.sessions,
          profile.targetOlahragaMenit,
        ),
      ],
    );
  }

  Widget _buildWorkoutHistory(
    List<WorkoutSession> sessions,
    int targetMinutes,
  ) {
    final recent = sessions.take(3).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Riwayat Olahraga Terakhir',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            if (sessions.length > 3)
              TextButton(
                onPressed: () => _showAllWorkouts(sessions, targetMinutes),
                child: const Text('Lihat Semua'),
              ),
          ],
        ),
        const SizedBox(height: 8),
        if (recent.isEmpty)
          Card(
            elevation: 0,
            color: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Padding(
              padding: EdgeInsets.all(18),
              child: Text(
                'Belum ada sesi olahraga. Mulai sesi pertamamu hari ini!',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
          )
        else
          for (final session in recent)
            _WorkoutHistoryTile(
              session: session,
              onTap: () => _openWorkoutDetail(session, targetMinutes),
            ),
      ],
    );
  }

  Future<void> _showAllWorkouts(
    List<WorkoutSession> sessions,
    int targetMinutes,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            const Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: Text(
                'Semua Riwayat Olahraga',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
            ),
            for (final session in sessions)
              _WorkoutHistoryTile(
                session: session,
                onTap: () {
                  Navigator.pop(sheetContext);
                  _openWorkoutDetail(session, targetMinutes);
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _openWorkoutDetail(
    WorkoutSession session,
    int targetMinutes,
  ) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => HalamanRincianOlahraga(
          session: session,
          targetMinutes: targetMinutes,
        ),
      ),
    );
  }

  Widget _buildActivityPicker() {
    return SizedBox(
      height: 98,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (final activity in WorkoutActivity.defaults)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                avatar: Icon(_workoutIconData(activity.icon), size: 18),
                label: Text(activity.name),
                selected: _activity.name == activity.name,
                onSelected: (_) => _pilihAktivitas(activity),
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ActionChip(
              avatar: const Icon(Icons.add, size: 18),
              label: const Text('Kustom'),
              onPressed: _tambahKustom,
            ),
          ),
        ],
      ),
    );
  }

  int _estimatedCalories(HealthProfile profile) {
    return WorkoutSession.estimateCalories(
      weightKg: profile.beratBadan,
      met: _activity.met,
      durationSeconds: _elapsed.inSeconds,
      intensity: _intensity,
    );
  }
}

class _WorkoutProgressRing extends StatelessWidget {
  const _WorkoutProgressRing({
    required this.progress,
    required this.activityName,
    required this.duration,
  });

  final double progress;
  final String activityName;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 190,
      height: 190,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: 182,
            height: 182,
            child: CircularProgressIndicator(
              value: 1,
              strokeWidth: 12,
              color: AppColors.coral.withValues(alpha: 0.12),
            ),
          ),
          SizedBox(
            width: 182,
            height: 182,
            child: CircularProgressIndicator(
              value: progress,
              strokeWidth: 12,
              color: AppColors.coral,
              strokeCap: StrokeCap.round,
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                activityName.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _formatDuration(duration),
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 27,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                '${(progress * 100).round()}% target',
                style: const TextStyle(
                  color: AppColors.coral,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WorkoutHistoryTile extends StatelessWidget {
  const _WorkoutHistoryTile({required this.session, required this.onTap});

  final WorkoutSession session;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: AppColors.surface,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: AppColors.primaryMint.withValues(alpha: 0.12),
          child: Icon(
            _workoutIconData(_workoutIcon(session.activityName)),
            size: 20,
          ),
        ),
        title: Text(
          session.activityName,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Text(
          '${_formatDateTime(session.completedAt)} • '
          '${_formatDuration(Duration(seconds: session.durationSeconds))} • '
          '${session.caloriesKcal} kkal',
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
        ),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}

class _MetricPill extends StatelessWidget {
  const _MetricPill({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(color: color, fontWeight: FontWeight.w800),
          ),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

class _CustomWorkoutSelection {
  const _CustomWorkoutSelection({
    required this.activity,
    required this.intensity,
  });

  final WorkoutActivity activity;
  final WorkoutIntensity intensity;
}

class _CustomWorkoutDialog extends StatefulWidget {
  const _CustomWorkoutDialog();

  @override
  State<_CustomWorkoutDialog> createState() => _CustomWorkoutDialogState();
}

class _CustomWorkoutDialogState extends State<_CustomWorkoutDialog> {
  final _nameController = TextEditingController();
  WorkoutIntensity _intensity = WorkoutIntensity.moderate;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Nama olahraga wajib diisi.');
      return;
    }
    final met = switch (_intensity) {
      WorkoutIntensity.light => 3,
      WorkoutIntensity.moderate => 5,
      WorkoutIntensity.heavy => 8,
    };
    Navigator.pop(
      context,
      _CustomWorkoutSelection(
        activity: WorkoutActivity(
          name: name,
          icon: 'fitness_center',
          category: WorkoutCategory.custom,
          met: met.toDouble(),
        ),
        intensity: _intensity,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Tambah olahraga kustom'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _nameController,
            autofocus: true,
            decoration: InputDecoration(
              labelText: 'Nama olahraga',
              hintText: 'Contoh: Lompat tali',
              errorText: _error,
            ),
          ),
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Intensitas',
              style: Theme.of(context).textTheme.labelLarge,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            children: [
              for (final intensity in WorkoutIntensity.values)
                ChoiceChip(
                  label: Text(_intensityLabel(intensity)),
                  selected: _intensity == intensity,
                  onSelected: (_) => setState(() => _intensity = intensity),
                ),
            ],
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Pilih')),
      ],
    );
  }
}

String _intensityLabel(WorkoutIntensity intensity) {
  return switch (intensity) {
    WorkoutIntensity.light => 'Ringan',
    WorkoutIntensity.moderate => 'Sedang',
    WorkoutIntensity.heavy => 'Berat',
  };
}

String _formatDuration(Duration duration) {
  final hours = duration.inHours.toString().padLeft(2, '0');
  final minutes = (duration.inMinutes % 60).toString().padLeft(2, '0');
  final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
  return '$hours:$minutes:$seconds';
}

String _formatDateTime(DateTime dateTime) {
  final date =
      '${dateTime.day.toString().padLeft(2, '0')}/'
      '${dateTime.month.toString().padLeft(2, '0')}';
  final time =
      '${dateTime.hour.toString().padLeft(2, '0')}:'
      '${dateTime.minute.toString().padLeft(2, '0')}';
  return '$date, $time';
}

String _workoutIcon(String name) {
  for (final activity in WorkoutActivity.defaults) {
    if (activity.name == name) return activity.icon;
  }
  return 'fitness_center';
}

IconData _workoutIconData(String icon) => switch (icon) {
  'directions_run' => Icons.directions_run,
  'directions_walk' => Icons.directions_walk,
  'directions_bike' => Icons.directions_bike,
  'fitness_center' => Icons.fitness_center,
  'self_improvement' => Icons.self_improvement,
  'sports_tennis' => Icons.sports_tennis,
  'pool' => Icons.pool,
  _ => Icons.fitness_center,
};
