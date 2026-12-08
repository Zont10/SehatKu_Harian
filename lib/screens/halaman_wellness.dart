import 'dart:async';
import 'dart:math' as math;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/daily_progress.dart';
import '../models/food_log.dart';
import '../models/habit.dart';
import '../models/habit_progress.dart';
import '../models/health_profile.dart';
import '../providers/daily_progress_provider.dart';
import '../providers/food_log_provider.dart';
import '../providers/habit_provider.dart';
import '../services/profile_service.dart';
import '../utils/app_colors.dart';
import '../widgets/app_brand_header.dart';
import '../widgets/sehatku_drawer.dart';

enum WellnessFeature { hydration, exercise, sleepMood, weekly }

enum _EvaluationPeriod { weekly, monthly }

enum _EvaluationMetric { all, calories, water, sleep, exercise, mood }

enum _SleepStatus { less, fresh, tooMuch }

enum _MoodOption {
  happy(
    key: 'happy',
    label: 'Senang',
    asset: 'assets/images/minti_mood_senang.png',
    message: 'Wah lagi bahagia nih! Bagikan energimu yaa.',
  ),
  energetic(
    key: 'energetic',
    label: 'Semangat',
    asset: 'assets/images/minti_mood_semangat.png',
    message: 'Semangatmu kelihatan! Yuk gunakan energi positif ini.',
  ),
  neutral(
    key: 'neutral',
    label: 'Biasa',
    asset: 'assets/images/minti_mood_biasa.png',
    message: 'Hari yang tenang juga tetap berarti. Jalani perlahan ya.',
  ),
  sad(
    key: 'sad',
    label: 'Sedih',
    asset: 'assets/images/minti_mood_sedih.png',
    message: 'Tidak apa-apa merasa sedih. Kamu tidak harus menghadapi semuanya sendiri.',
  ),
  tired(
    key: 'tired',
    label: 'Lelah',
    asset: 'assets/images/minti_mood_lelah.png',
    message: 'Kelihatannya kamu butuh jeda. Istirahat sebentar juga penting.',
  ),
  stressed(
    key: 'stressed',
    label: 'Stres',
    asset: 'assets/images/minti_mood_stres.png',
    message: 'Tarik napas pelan-pelan. Yuk ambil waktu untuk menenangkan diri.',
  );

  const _MoodOption({
    required this.key,
    required this.label,
    required this.asset,
    required this.message,
  });

  final String key;
  final String label;
  final String asset;
  final String message;
}

class HalamanWellness extends StatefulWidget {
  const HalamanWellness({required this.feature, super.key});

  final WellnessFeature feature;

  @override
  State<HalamanWellness> createState() => _HalamanWellnessState();
}

class _HalamanWellnessState extends State<HalamanWellness> {
  late final Future<HealthProfile?> _futureProfile;
  Timer? _stopwatch;
  DateTime? _startedAt;
  Duration _elapsed = Duration.zero;
  TimeOfDay _sleepStart = const TimeOfDay(hour: 22, minute: 0);
  TimeOfDay _sleepEnd = const TimeOfDay(hour: 6, minute: 0);
  String? _mood;
  final _moodNoteController = TextEditingController();
  _EvaluationPeriod _evaluationPeriod = _EvaluationPeriod.weekly;
  _EvaluationMetric _evaluationMetric = _EvaluationMetric.all;
  int _periodOffset = 0;
  Future<_EvaluationData>? _evaluationFuture;
  _EvaluationPeriod _hydrationPeriod = _EvaluationPeriod.weekly;
  int _hydrationPeriodOffset = 0;
  Future<List<DailyProgress>>? _hydrationFuture;

  String get _title => switch (widget.feature) {
    WellnessFeature.hydration => 'Hidrasi & Minum Air',
    WellnessFeature.exercise => 'Pelacak Olahraga',
    WellnessFeature.sleepMood => 'Tidur & Mood Harian',
    WellnessFeature.weekly => 'Evaluasi Mingguan',
  };

  @override
  void initState() {
    super.initState();
    _futureProfile = _loadProfile();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _loadProgress();
      if (!mounted) return;
      if (widget.feature == WellnessFeature.weekly) {
        _loadEvaluationData();
      } else if (widget.feature == WellnessFeature.hydration) {
        _loadHydrationData();
      }
    });
  }

  @override
  void dispose() {
    _stopwatch?.cancel();
    _moodNoteController.dispose();
    super.dispose();
  }

  Future<HealthProfile?> _loadProfile() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;
    return ProfileService().getCachedProfile(uid);
  }

  Future<void> _loadProgress() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || !mounted) return;
    try {
      final provider = context.read<DailyProgressProvider>();
      await provider.load(uid);
      if (!mounted) return;
      final today = provider.today;
      final savedStart = _parseTimeOfDay(today.sleepStart);
      final savedEnd = _parseTimeOfDay(today.sleepEnd);
      setState(() {
        if (savedStart != null) _sleepStart = savedStart;
        if (savedEnd != null) _sleepEnd = savedEnd;
        _mood = today.mood;
        _moodNoteController.text = today.moodNote ?? '';
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Progres belum dapat dimuat.')),
      );
    }
  }

  void _loadEvaluationData() {
    if (widget.feature != WellnessFeature.weekly) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    setState(() {
      _evaluationFuture = _fetchEvaluationData(uid);
    });
  }

  ({DateTime start, DateTime end}) _selectedPeriod() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    if (_evaluationPeriod == _EvaluationPeriod.weekly) {
      final end = today.add(Duration(days: _periodOffset * 7));
      return (start: end.subtract(const Duration(days: 6)), end: end);
    }
    final end = today.add(Duration(days: _periodOffset * 30));
    return (start: end.subtract(const Duration(days: 29)), end: end);
  }

  Future<_EvaluationData> _fetchEvaluationData(String uid) async {
    final range = _selectedPeriod();
    final dailyProgress = context.read<DailyProgressProvider>();
    final foodLogsProvider = context.read<FoodLogProvider>();
    final habitProvider = context.read<HabitProvider>();
    await habitProvider.loadHabits(uid);
    final rows = await dailyProgress.getRange(
      uid,
      startDate: range.start,
      endDate: range.end,
    );
    final byDate = {for (final item in rows) item.date: item};
    final days = [
      for (
        var date = range.start;
        !date.isAfter(range.end);
        date = date.add(const Duration(days: 1))
      )
        byDate[DailyProgress.dateKey(date)] ??
            DailyProgress(date: DailyProgress.dateKey(date)),
    ];
    final foodLogs = await foodLogsProvider.getRange(
      uid,
      startDate: range.start,
      endDate: range.end,
    );
    final habitProgress = await habitProvider.getProgressRange(
      startDate: range.start,
      endDate: range.end,
    );
    final caloriesByDate = <String, double>{};
    final proteinByDate = <String, double>{};
    final foodLogsByDate = <String, List<FoodLog>>{};
    for (final log in foodLogs) {
      final date = DailyProgress.dateKey(log.loggedAt);
      caloriesByDate[date] = (caloriesByDate[date] ?? 0) + log.caloriesKcal;
      proteinByDate[date] = (proteinByDate[date] ?? 0) + log.proteinG;
      (foodLogsByDate[date] ??= []).add(log);
    }
    return _EvaluationData(
      days: days,
      caloriesByDate: caloriesByDate,
      proteinByDate: proteinByDate,
      foodLogsByDate: foodLogsByDate,
      habits: habitProvider.habits,
      habitProgress: habitProgress,
    );
  }

  void _changePeriod(int amount) {
    if (amount > 0 && _periodOffset >= 0) return;
    setState(() => _periodOffset += amount);
    _loadEvaluationData();
  }

  void _loadHydrationData() {
    if (widget.feature != WellnessFeature.hydration) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    setState(() {
      _hydrationFuture = _fetchPeriodData(
        uid,
        period: _hydrationPeriod,
        offset: _hydrationPeriodOffset,
      );
    });
  }

  ({DateTime start, DateTime end}) _rangeFor(
    _EvaluationPeriod period,
    int offset,
  ) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final length = period == _EvaluationPeriod.weekly ? 7 : 30;
    final end = today.add(Duration(days: offset * length));
    return (start: end.subtract(Duration(days: length - 1)), end: end);
  }

  Future<List<DailyProgress>> _fetchPeriodData(
    String uid, {
    required _EvaluationPeriod period,
    required int offset,
  }) async {
    final range = _rangeFor(period, offset);
    final rows = await context.read<DailyProgressProvider>().getRange(
      uid,
      startDate: range.start,
      endDate: range.end,
    );
    final byDate = {for (final item in rows) item.date: item};
    return [
      for (
        var date = range.start;
        !date.isAfter(range.end);
        date = date.add(const Duration(days: 1))
      )
        byDate[DailyProgress.dateKey(date)] ??
            DailyProgress(date: DailyProgress.dateKey(date)),
    ];
  }

  void _changeHydrationPeriod(int amount) {
    if (amount > 0 && _hydrationPeriodOffset >= 0) return;
    setState(() => _hydrationPeriodOffset += amount);
    _loadHydrationData();
  }

  Future<void> _addWater(int amount) async {
    try {
      await context.read<DailyProgressProvider>().addWater(amount);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Progres air belum tersimpan.')),
      );
    }
  }

  void _toggleStopwatch() {
    if (_stopwatch != null) {
      _stopwatch?.cancel();
      _stopwatch = null;
      final elapsed = _elapsed;
      final minutes = elapsed.inMinutes < 1 ? 1 : elapsed.inMinutes;
      context.read<DailyProgressProvider>().addExercise(minutes).catchError((
        _,
      ) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Progres olahraga belum tersimpan.')),
        );
      });
      return;
    }

    setState(() {
      _startedAt = DateTime.now();
      _elapsed = Duration.zero;
      _stopwatch = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted || _startedAt == null) return;
        setState(() => _elapsed = DateTime.now().difference(_startedAt!));
      });
    });
  }

  Future<void> _pickSleepTime({required bool start}) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: start ? _sleepStart : _sleepEnd,
      helpText: start ? 'Pilih jam mulai tidur' : 'Pilih jam bangun',
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (start) {
        _sleepStart = picked;
      } else {
        _sleepEnd = picked;
      }
    });
  }

  Future<void> _saveSleep() async {
    final duration = DailyProgress.sleepDurationMinutes(
      startMinutes: _sleepStart.hour * 60 + _sleepStart.minute,
      endMinutes: _sleepEnd.hour * 60 + _sleepEnd.minute,
    );
    if (duration == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Jam tidur dan bangun harus berbeda.')),
      );
      return;
    }

    try {
      await context.read<DailyProgressProvider>().saveSleep(
        sleepMinutes: duration,
        sleepStart: _sleepStart.format(context),
        sleepEnd: _sleepEnd.format(context),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Catatan tidur berhasil disimpan.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Catatan tidur belum tersimpan.')),
      );
    }
  }

  Future<void> _saveMood() async {
    final mood = _mood;
    if (mood == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih mood terlebih dahulu.')),
      );
      return;
    }
    try {
      await context.read<DailyProgressProvider>().saveMood(
        mood: mood,
        note: _moodNoteController.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Mood hari ini berhasil disimpan.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Mood belum dapat disimpan.')),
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
        title: Row(children: [const AppBrandHeader(compact: true)]),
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
          return _buildContent(profile);
        },
      ),
    );
  }

  Widget _buildContent(HealthProfile profile) {
    final progress = context.watch<DailyProgressProvider>();
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          _title,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 24,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        Text(switch (widget.feature) {
          WellnessFeature.hydration =>
            'Catat minum air dengan cepat sepanjang hari.',
          WellnessFeature.exercise =>
            'Mulai stopwatch dan catat durasi aktivitasmu.',
          WellnessFeature.sleepMood =>
            'Catat waktu istirahat dan cek suasana hatimu.',
          WellnessFeature.weekly =>
            'Lihat ringkasan konsistensi tujuh hari terakhir.',
        }, style: const TextStyle(color: AppColors.textSecondary)),
        const SizedBox(height: 20),
        switch (widget.feature) {
          WellnessFeature.hydration => _buildHydration(profile, progress),
          WellnessFeature.exercise => _buildExercise(profile, progress),
          WellnessFeature.sleepMood => _buildSleep(profile, progress),
          WellnessFeature.weekly => _buildEvaluation(profile),
        },
      ],
    );
  }

  Widget _buildHydration(
    HealthProfile profile,
    DailyProgressProvider progress,
  ) {
    final total = progress.today.waterMl;
    final target = profile.targetAirMl;
    final percentage = DailyProgress.percentage(total, target);
    final status = _hydrationStatus(total, target);

    return Column(
      children: [
        Card(
          elevation: 0,
          color: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(26),
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        height: 120,
                        child: Row(
                          children: [
                            Image.asset(
                              _hydrationMascot(status),
                              width: 100,
                              height: 120,
                              fit: BoxFit.contain,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AppColors.softMint,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Text(
                                  _hydrationMessage(status, total, target),
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 12,
                                    height: 1.35,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _waterButton(
                            label: '+250 ml',
                            onPressed: () => _addWater(250),
                          ),
                          _waterButton(
                            label: '+500 ml',
                            onPressed: () => _addWater(500),
                          ),
                          OutlinedButton.icon(
                            onPressed: _addCustomWater,
                            icon: const Icon(Icons.edit_outlined, size: 17),
                            label: const Text('Kustom'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.aqua,
                              side: const BorderSide(color: AppColors.aqua),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                _HydrationRing(
                  percentage: percentage,
                  total: total,
                  target: target,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        _buildHydrationStatusCard(total, target, status),
        const SizedBox(height: 16),
        _buildHydrationStatistics(profile),
      ],
    );
  }

  Widget _waterButton({
    required String label,
    required VoidCallback onPressed,
  }) {
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.aqua,
        foregroundColor: AppColors.surface,
      ),
      child: Text(label),
    );
  }

  Future<void> _addCustomWater() async {
    final amount = await showDialog<int>(
      context: context,
      builder: (_) => const _CustomWaterDialog(),
    );
    if (amount != null) await _addWater(amount);
  }

  _HydrationStatus _hydrationStatus(int total, int target) {
    if (total < target) return _HydrationStatus.thirsty;
    if (total < target * 2) return _HydrationStatus.normal;
    return _HydrationStatus.tooMuch;
  }

  String _hydrationMascot(_HydrationStatus status) {
    return switch (status) {
      _HydrationStatus.thirsty => 'assets/images/maskot_minti_haus.png',
      _HydrationStatus.normal => 'assets/images/minti_senang_tidakhaus.png',
      _HydrationStatus.tooMuch => 'assets/images/minti_kembung.png',
    };
  }

  String _hydrationMessage(_HydrationStatus status, int total, int target) {
    return switch (status) {
      _HydrationStatus.thirsty =>
        'Ayo minum lagi! Kurang ${target - total} ml buat capai targetmu hari ini.',
      _HydrationStatus.normal =>
        'Mantap! Target $target ml sudah tercapai, tubuhmu tetap segar.',
      _HydrationStatus.tooMuch =>
        'Waduh, sudah $total ml (2x lipat target)! Istirahat minum dulu ya biar nggak kembung.',
    };
  }

  Widget _buildHydrationStatusCard(
    int total,
    int target,
    _HydrationStatus activeStatus,
  ) {
    return Card(
      elevation: 0,
      color: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Mood Minti Hari Ini',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Target saat ini $target ml per hari',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                for (final status in _HydrationStatus.values)
                  Expanded(
                    child: _HydrationStatusTile(
                      status: status,
                      selected: activeStatus == status,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHydrationStatistics(HealthProfile profile) {
    final future = _hydrationFuture;
    if (future == null) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    return FutureBuilder<List<DailyProgress>>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
          );
        }
        final days = snapshot.data ?? const <DailyProgress>[];
        final entries = _hydrationEntries(days);
        final values = entries.map((entry) => entry.value).toList();
        final average = values.isEmpty
            ? 0.0
            : values.reduce((a, b) => a + b) / values.length;
        final achieved = values
            .where((value) => value >= profile.targetAirMl)
            .length;
        final range = _rangeFor(_hydrationPeriod, _hydrationPeriodOffset);

        return Card(
          elevation: 0,
          color: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Statistik Minum Minti',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    SegmentedButton<_EvaluationPeriod>(
                      segments: const [
                        ButtonSegment(
                          value: _EvaluationPeriod.weekly,
                          label: Text('Minggu'),
                        ),
                        ButtonSegment(
                          value: _EvaluationPeriod.monthly,
                          label: Text('Bulan'),
                        ),
                      ],
                      selected: {_hydrationPeriod},
                      onSelectionChanged: (selection) {
                        setState(() {
                          _hydrationPeriod = selection.first;
                          _hydrationPeriodOffset = 0;
                        });
                        _loadHydrationData();
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    IconButton(
                      onPressed: () => _changeHydrationPeriod(-1),
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Expanded(
                      child: Text(
                        '${_shortDate(DailyProgress.dateKey(range.start))} - '
                        '${_shortDate(DailyProgress.dateKey(range.end))}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _hydrationPeriodOffset < 0
                          ? () => _changeHydrationPeriod(1)
                          : null,
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
                Text(
                  'Rata-rata: ${average.round()} ml/hari  •  '
                  'Target: ${profile.targetAirMl} ml',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
                Text(
                  'Hari tercapai: $achieved/${entries.length}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.aqua,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                _EvaluationChart(
                  entries: entries,
                  target: profile.targetAirMl.toDouble(),
                  color: AppColors.aqua,
                  targetLabel: '${profile.targetAirMl} ml',
                ),
                const SizedBox(height: 12),
                for (final entry in entries)
                  _EvaluationDetailCard(
                    entry: entry,
                    target: profile.targetAirMl.toDouble(),
                    color: AppColors.aqua,
                    unit: 'ml',
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  List<_EvaluationEntry> _hydrationEntries(List<DailyProgress> days) {
    if (_hydrationPeriod == _EvaluationPeriod.weekly) {
      return [
        for (final day in days)
          _EvaluationEntry(
            label: _shortDate(day.date),
            value: day.waterMl.toDouble(),
          ),
      ];
    }

    final entries = <_EvaluationEntry>[];
    for (var start = 0; start < days.length; start += 7) {
      final group = days.skip(start).take(7).toList();
      final average = group.isEmpty
          ? 0.0
          : group.map((day) => day.waterMl.toDouble()).reduce((a, b) => a + b) /
                group.length;
      entries.add(
        _EvaluationEntry(
          label: 'Mgg ${entries.length + 1}',
          value: average,
          detail:
              '${_shortDate(group.first.date)} - '
              '${_shortDate(group.last.date)}',
        ),
      );
    }
    return entries;
  }

  Widget _buildExercise(HealthProfile profile, DailyProgressProvider progress) {
    final percentage = DailyProgress.percentage(
      progress.today.exerciseMinutes,
      profile.targetOlahragaMenit,
    );
    return Column(
      children: [
        _ProgressCard(
          title: 'Olahraga hari ini',
          value:
              '${progress.today.exerciseMinutes} / ${profile.targetOlahragaMenit} menit',
          percentage: percentage,
          color: AppColors.primaryMint,
          icon: Icons.directions_run_outlined,
        ),
        const SizedBox(height: 16),
        Card(
          elevation: 0,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Text(
                  _formatDuration(_elapsed),
                  style: const TextStyle(
                    fontSize: 42,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _toggleStopwatch,
                  icon: Icon(
                    _stopwatch == null ? Icons.play_arrow : Icons.stop,
                  ),
                  label: Text(
                    _stopwatch == null ? 'Mulai aktivitas' : 'Selesai',
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSleep(HealthProfile profile, DailyProgressProvider progress) {
    final duration = DailyProgress.sleepDurationMinutes(
      startMinutes: _sleepStart.hour * 60 + _sleepStart.minute,
      endMinutes: _sleepEnd.hour * 60 + _sleepEnd.minute,
    );
    final savedMinutes = progress.today.sleepMinutes;
    final displayMinutes = savedMinutes > 0 ? savedMinutes : duration;
    final targetMinutes = profile.targetTidurMenit > 0
        ? profile.targetTidurMenit
        : 480;
    final sleepStatus = _sleepStatus(displayMinutes);
    final selectedMood = _mood == null ? null : _moodFor(_mood);

    return Column(
      children: [
        _SleepQualityCard(
          status: sleepStatus,
          durationMinutes: displayMinutes,
          targetMinutes: targetMinutes,
          percentage: DailyProgress.percentage(displayMinutes, targetMinutes),
          hasSavedSleep: savedMinutes > 0,
        ),
        const SizedBox(height: 16),
        Card(
          elevation: 0,
          color: AppColors.surface,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Catatan Waktu Tidur',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _TimePickerCard(
                        icon: Icons.bedtime_outlined,
                        label: 'Mulai tidur',
                        value: _sleepStart.format(context),
                        onTap: () => _pickSleepTime(start: true),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _TimePickerCard(
                        icon: Icons.alarm_outlined,
                        label: 'Jam bangun',
                        value: _sleepEnd.format(context),
                        onTap: () => _pickSleepTime(start: false),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Durasi: ${_formatMinutes(duration)}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: progress.isSaving ? null : _saveSleep,
                  icon: const Icon(Icons.save_outlined),
                  label: const Text('Simpan Catatan Tidur'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          elevation: 0,
          color: AppColors.surface,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Mood Hari Ini',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                _MoodSpeechCard(mood: selectedMood),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final mood in _MoodOption.values)
                      ChoiceChip(
                        avatar: Image.asset(
                          mood.asset,
                          width: 24,
                          height: 24,
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) => const Icon(
                            Icons.sentiment_satisfied_outlined,
                            size: 18,
                          ),
                        ),
                        label: Text(mood.label),
                        selected: _mood == mood.key,
                        onSelected: (_) => setState(() => _mood = mood.key),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _moodNoteController,
                  maxLines: 2,
                  maxLength: 160,
                  decoration: const InputDecoration(
                    labelText: 'Catatan Singkat (Opsional)',
                    hintText: 'Tulis cerita singkat hari ini...',
                    alignLabelWithHint: true,
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 4),
                FilledButton.icon(
                  onPressed: progress.isSaving ? null : _saveMood,
                  icon: const Icon(Icons.save_outlined),
                  label: const Text('Simpan Mood Hari Ini'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEvaluation(HealthProfile profile) {
    final future = _evaluationFuture;
    if (future == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return FutureBuilder<_EvaluationData>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('Evaluasi belum dapat dimuat. Coba lagi nanti.'),
            ),
          );
        }

        final data = snapshot.data;
        final days = data?.days ?? const <DailyProgress>[];
        final caloriesByDate = data?.caloriesByDate ?? const <String, double>{};
        final evaluationData = data ?? const _EvaluationData.empty();
        if (_evaluationMetric == _EvaluationMetric.all) {
          return _buildOverallEvaluation(
            profile,
            evaluationData,
            _selectedPeriod(),
          );
        }
        if (_evaluationMetric == _EvaluationMetric.mood) {
          return _buildMoodDetail(profile, evaluationData, _selectedPeriod());
        }
        final entries = _evaluationEntries(days, caloriesByDate);
        final target = _metricTarget(profile).toDouble();
        final values = entries.map((entry) => entry.value).toList();
        final average = values.isEmpty
            ? 0.0
            : values.reduce((left, right) => left + right) / values.length;
        final achieved = values.where((value) => value >= target).length;
        final range = _selectedPeriod();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildPeriodSelector(),
            const SizedBox(height: 12),
            _buildMetricSelector(),
            const SizedBox(height: 16),
            _buildRecommendationCard(
              profile,
              evaluationData,
              _evaluationMetric,
            ),
            const SizedBox(height: 16),
            Card(
              elevation: 0,
              color: AppColors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        IconButton(
                          onPressed: () => _changePeriod(-1),
                          icon: const Icon(Icons.chevron_left),
                          tooltip: 'Periode sebelumnya',
                        ),
                        Expanded(
                          child: Text(
                            _periodLabel(range),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: _periodOffset < 0
                              ? () => _changePeriod(1)
                              : null,
                          icon: const Icon(Icons.chevron_right),
                          tooltip: 'Periode berikutnya',
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Rata-rata: ${_formatMetric(average)}  •  '
                      'Target: ${_formatMetric(target)}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Hari tercapai: $achieved/${entries.length}',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _metricColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _EvaluationChart(
                      entries: entries,
                      target: target,
                      color: _metricColor,
                      targetLabel: _formatMetric(target),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: _metricColor.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Garis putus-putus menunjukkan target ${_formatMetric(target)}.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: _metricColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Rincian periode',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            ..._buildMetricDetails(
              entries: entries,
              target: target,
              data: evaluationData,
              targetProtein: profile.beratBadan * 0.8,
            ),
          ],
        );
      },
    );
  }

  List<Widget> _buildMetricDetails({
    required List<_EvaluationEntry> entries,
    required double target,
    required _EvaluationData data,
    required double targetProtein,
  }) {
    if (_evaluationMetric != _EvaluationMetric.calories) {
      return [
        for (final entry in entries)
          _EvaluationDetailCard(
            entry: entry,
            target: target,
            color: _metricColor,
            unit: _metricUnit,
          ),
      ];
    }
    return [
      for (final day in data.days.reversed)
        _FoodDetailCard(
          date: _shortDate(day.date),
          calories: data.caloriesByDate[day.date] ?? 0,
          protein: data.proteinByDate[day.date] ?? 0,
          targetCalories: target,
          targetProtein: targetProtein,
        ),
    ];
  }

  Widget _buildRangeNavigator(({DateTime start, DateTime end}) range) {
    return Row(
      children: [
        IconButton(
          onPressed: () => _changePeriod(-1),
          icon: const Icon(Icons.chevron_left),
          tooltip: 'Periode sebelumnya',
        ),
        Expanded(
          child: Text(
            _periodLabel(range),
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        IconButton(
          onPressed: _periodOffset < 0 ? () => _changePeriod(1) : null,
          icon: const Icon(Icons.chevron_right),
          tooltip: 'Periode berikutnya',
        ),
      ],
    );
  }

  Widget _buildOverallEvaluation(
    HealthProfile profile,
    _EvaluationData data,
    ({DateTime start, DateTime end}) range,
  ) {
    final achieved = _overallAchievedTargets(profile, data);
    final totalTargets = data.days.length * 4;
    final score = totalTargets == 0 ? 0.0 : achieved / totalTargets;
    final habitBonus = _habitBonus(data);
    final consistencyEntries = _consistencyEntries(profile, data);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildPeriodSelector(),
        _buildRangeNavigator(range),
        _buildMetricSelector(),
        const SizedBox(height: 16),
        _OverallSummaryCard(
          score: score,
          status: totalTargets == 0 ? 'BELUM ADA DATA' : _overallStatus(score),
          statusColor: totalTargets == 0
              ? AppColors.textSecondary
              : _overallStatusColor(score),
          achieved: achieved,
          totalTargets: totalTargets,
          habitBonus: habitBonus,
          averageWater: _average(
            data.days.map((day) => day.waterMl.toDouble()),
          ),
          averageCalories: _average(
            data.days.map((day) => data.caloriesByDate[day.date] ?? 0),
          ),
          averageSleep: _average(
            data.days.map((day) => day.sleepMinutes.toDouble()),
          ),
          averageExercise: _average(
            data.days.map((day) => day.exerciseMinutes.toDouble()),
          ),
          moodSummary: _dominantMood(data.days),
        ),
        const SizedBox(height: 16),
        _buildRecommendationCard(profile, data, _EvaluationMetric.all),
        const SizedBox(height: 16),
        _EvaluationSectionCard(
          title: 'Grafik Konsistensi Harian',
          child: _EvaluationChart(
            entries: consistencyEntries,
            target: 100,
            color: AppColors.primaryMint,
            targetLabel: '100%',
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Rincian Harian',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        for (final day in data.days.reversed)
          _OverallDayCard(
            day: day,
            calories: data.caloriesByDate[day.date] ?? 0,
            achievedTargets: _achievedForDay(profile, data, day),
            habitCompleted: _habitCompletedForDay(data, day.date),
            habitTotal: data.habits.length,
          ),
      ],
    );
  }

  Widget _buildMoodDetail(
    HealthProfile profile,
    _EvaluationData data,
    ({DateTime start, DateTime end}) range,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildPeriodSelector(),
        _buildRangeNavigator(range),
        _buildMetricSelector(),
        const SizedBox(height: 16),
        _buildRecommendationCard(profile, data, _EvaluationMetric.mood),
        const SizedBox(height: 16),
        _buildMoodEvaluation(data.days),
        const SizedBox(height: 16),
        _buildMoodNotes(data.days),
      ],
    );
  }

  Widget _buildMoodNotes(List<DailyProgress> days) {
    final notes = days
        .where((day) => day.moodNote?.trim().isNotEmpty == true)
        .toList()
        .reversed;
    return _EvaluationSectionCard(
      title: 'Catatan Mood',
      child: notes.isEmpty
          ? const Text(
              'Belum ada catatan mood tertulis.',
              style: TextStyle(color: AppColors.textSecondary),
            )
          : Column(
              children: [
                for (final day in notes)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Image.asset(
                      _moodFor(day.mood).asset,
                      width: 34,
                      height: 34,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const Icon(
                        Icons.mood_outlined,
                        color: AppColors.primaryMint,
                      ),
                    ),
                    title: Text(
                      '${_shortDate(day.date)} • '
                      '${_moodFor(day.mood).label}',
                    ),
                    subtitle: Text(day.moodNote!),
                  ),
              ],
            ),
    );
  }

  Widget _buildRecommendationCard(
    HealthProfile profile,
    _EvaluationData data,
    _EvaluationMetric metric,
  ) {
    final recommendations = _recommendations(profile, data, metric);
    return _EvaluationSectionCard(
      title: metric == _EvaluationMetric.all
          ? 'Catatan Minti'
          : 'Rekomendasi Minti — ${_metricLabel(metric)}',
      icon: Icons.lightbulb_outline,
      showMinti: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final recommendation in recommendations)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text('• $recommendation'),
            ),
          const Divider(),
          const Text(
            'Saran gaya hidup umum, bukan diagnosis medis.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 11),
          ),
        ],
      ),
    );
  }

  List<String> _recommendations(
    HealthProfile profile,
    _EvaluationData data,
    _EvaluationMetric metric,
  ) {
    final days = data.days;
    if (days.isEmpty) return ['Belum ada data untuk periode ini.'];

    final sleepBelow = days
        .where((day) => day.sleepMinutes < profile.targetTidurMenit)
        .length;
    final waterBelow = days
        .where((day) => day.waterMl < profile.targetAirMl)
        .length;
    final exerciseBelow = days
        .where((day) => day.exerciseMinutes < profile.targetOlahragaMenit)
        .length;
    final averageCalories = _average(
      days.map((day) => data.caloriesByDate[day.date] ?? 0),
    );
    final averageProtein = _average(
      days.map((day) => data.proteinByDate[day.date] ?? 0),
    );
    final proteinTarget = profile.beratBadan * 0.8;
    final mood = _dominantMood(days);

    switch (metric) {
      case _EvaluationMetric.all:
        if (sleepBelow >= 3) {
          return [
            'Waktu tidur masih kurang pada $sleepBelow hari terakhir. '
                'Coba mulai tidur 30 menit lebih awal.',
          ];
        }
        if (waterBelow >= 3) {
          return [
            'Hidrasi masih di bawah target pada $waterBelow hari. '
                'Siapkan botol minum dan tambah satu gelas pada pagi hari.',
          ];
        }
        if (exerciseBelow >= 3) {
          return [
            'Olahraga belum konsisten pada $exerciseBelow hari. '
                'Coba mulai dari aktivitas ringan 10–15 menit.',
          ];
        }
        return [
          'Minggu ini hidrasi dan olahraga terlihat cukup baik. '
              'Pertahankan kebiasaan kecil yang sudah berjalan.',
        ];
      case _EvaluationMetric.calories:
        if (averageCalories == 0) {
          return ['Belum ada catatan makanan pada periode ini.'];
        }
        final notes = <String>[
          'Rata-rata asupan tercatat ${averageCalories.round()} kkal per hari.',
        ];
        final allFoodLogs = data.foodLogsByDate.values.expand((logs) => logs);
        final highestCalorieFood = allFoodLogs.isEmpty
            ? null
            : allFoodLogs.reduce(
                (left, right) =>
                    left.caloriesKcal >= right.caloriesKcal ? left : right,
              );
        if (averageCalories > profile.targetKaloriKcal * 1.1 &&
            highestCalorieFood != null) {
          notes.add(
            'Perhatikan porsi makanan dengan kalori terbesar yang tercatat, '
            'misalnya ${highestCalorieFood.name}.',
          );
        }
        if (averageProtein < proteinTarget && proteinTarget > 0) {
          notes.add(
            'Protein rata-rata ${averageProtein.round()} g masih di bawah '
            'referensi ${proteinTarget.round()} g. Pertimbangkan telur, ikan, '
            'ayam, tahu, atau tempe.',
          );
        } else {
          notes.add(
            'Pertahankan variasi sumber protein seperti ikan, telur, ayam, '
            'tahu, dan tempe.',
          );
        }
        return notes;
      case _EvaluationMetric.water:
        return [
          waterBelow == 0
              ? 'Target minum tercapai setiap hari. Pertahankan pola ini.'
              : '$waterBelow hari belum mencapai target minum. '
                    'Coba tambah satu gelas air di pagi dan siang hari.',
        ];
      case _EvaluationMetric.sleep:
        return [
          sleepBelow == 0
              ? 'Durasi tidur sudah memenuhi target pada periode ini.'
              : '$sleepBelow hari masih di bawah target tidur. '
                    'Buat rutinitas tenang sebelum tidur dan kurangi layar.',
        ];
      case _EvaluationMetric.exercise:
        return [
          exerciseBelow == 0
              ? 'Target olahraga tercapai setiap hari. Hebat, pertahankan!'
              : '$exerciseBelow hari belum mencapai target olahraga. '
                    'Tambahkan gerak ringan 10–15 menit sesuai kemampuan.',
        ];
      case _EvaluationMetric.mood:
        return [
          mood == 'Belum ada mood'
              ? 'Belum ada mood yang tercatat.'
              : 'Mood dominan periode ini: $mood.',
          'Berikan waktu istirahat dan lakukan aktivitas yang membuatmu merasa aman dan nyaman.',
        ];
    }
  }

  int _overallAchievedTargets(HealthProfile profile, _EvaluationData data) {
    return data.days.fold(
      0,
      (total, day) => total + _achievedForDay(profile, data, day),
    );
  }

  int _achievedForDay(
    HealthProfile profile,
    _EvaluationData data,
    DailyProgress day,
  ) {
    var achieved = 0;
    if (day.waterMl >= profile.targetAirMl) achieved++;
    if (day.sleepMinutes >= profile.targetTidurMenit) achieved++;
    if (day.exerciseMinutes >= profile.targetOlahragaMenit) achieved++;
    final calories = data.caloriesByDate[day.date] ?? 0;
    if (calories >= profile.targetKaloriKcal * 0.8 &&
        calories <= profile.targetKaloriKcal * 1.1) {
      achieved++;
    }
    return achieved;
  }

  double _habitBonus(_EvaluationData data) {
    if (data.habits.isEmpty || data.days.isEmpty) return 0;
    var completed = 0;
    for (final day in data.days) {
      completed += _habitCompletedForDay(data, day.date);
    }
    final total = data.days.length * data.habits.length;
    return total == 0 ? 0 : completed / total * 10;
  }

  int _habitCompletedForDay(_EvaluationData data, String date) {
    var completed = 0;
    for (final habit in data.habits) {
      if (_habitProgressForDate(data, habit, date) >= habit.target) {
        completed++;
      }
    }
    return completed;
  }

  double _habitProgressForDate(_EvaluationData data, Habit habit, String date) {
    final habitId = habit.id;
    if (habitId == null) return 0;
    for (final item in data.habitProgress) {
      if (item.habitId == habitId && item.date == date) {
        return item.progress;
      }
    }
    if (date == Habit.dateKey() && habit.progressDate == date) {
      return habit.progress;
    }
    return 0;
  }

  List<_EvaluationEntry> _consistencyEntries(
    HealthProfile profile,
    _EvaluationData data,
  ) {
    if (_evaluationPeriod == _EvaluationPeriod.monthly) {
      final entries = <_EvaluationEntry>[];
      for (var start = 0; start < data.days.length; start += 7) {
        final group = data.days.skip(start).take(7).toList();
        final values = group.map(
          (day) => _dailyConsistency(profile, data, day),
        );
        entries.add(
          _EvaluationEntry(
            label: 'Mgg ${entries.length + 1}',
            value: _average(values),
            detail:
                '${_shortDate(group.first.date)} - '
                '${_shortDate(group.last.date)}',
          ),
        );
      }
      return entries;
    }
    return [
      for (final day in data.days)
        _EvaluationEntry(
          label: _shortDate(day.date),
          value: _dailyConsistency(profile, data, day),
        ),
    ];
  }

  double _dailyConsistency(
    HealthProfile profile,
    _EvaluationData data,
    DailyProgress day,
  ) {
    var achieved = 0;
    if (day.waterMl >= profile.targetAirMl) achieved++;
    if (day.sleepMinutes >= profile.targetTidurMenit) achieved++;
    if (day.exerciseMinutes >= profile.targetOlahragaMenit) achieved++;
    final calories = data.caloriesByDate[day.date] ?? 0;
    if (calories >= profile.targetKaloriKcal * 0.8 &&
        calories <= profile.targetKaloriKcal * 1.1) {
      achieved++;
    }
    return achieved / 4 * 100;
  }

  double _average(Iterable<double> values) {
    final list = values.toList();
    if (list.isEmpty) return 0;
    return list.reduce((left, right) => left + right) / list.length;
  }

  String _dominantMood(List<DailyProgress> days) {
    final counts = <String, int>{};
    for (final day in days) {
      final mood = day.mood;
      if (mood != null && mood.isNotEmpty) {
        counts[mood] = (counts[mood] ?? 0) + 1;
      }
    }
    if (counts.isEmpty) return 'Belum ada mood';
    final dominant = counts.entries.reduce(
      (left, right) => left.value >= right.value ? left : right,
    );
    return '${_moodFor(dominant.key).label} (${dominant.value} hari)';
  }

  String _overallStatus(double score) {
    if (score >= 0.8) return 'BAIK';
    if (score >= 0.6) return 'CUKUP';
    return 'PERLU PERHATIAN';
  }

  Color _overallStatusColor(double score) {
    if (score >= 0.8) return AppColors.primaryMint;
    if (score >= 0.6) return Colors.orange;
    return AppColors.coral;
  }

  String _metricLabel(_EvaluationMetric metric) => switch (metric) {
    _EvaluationMetric.all => 'Semua',
    _EvaluationMetric.calories => 'Makanan',
    _EvaluationMetric.water => 'Minum',
    _EvaluationMetric.sleep => 'Tidur',
    _EvaluationMetric.exercise => 'Olahraga',
    _EvaluationMetric.mood => 'Mood',
  };

  Widget _buildMoodEvaluation(List<DailyProgress> days) {
    final recorded = days.where((day) => day.mood != null).toList();
    return Card(
      elevation: 0,
      color: AppColors.surface,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Mood dalam periode ini',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              recorded.isEmpty
                  ? 'Belum ada mood yang disimpan.'
                  : '${recorded.length} hari sudah memiliki catatan mood.',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            if (recorded.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final day in recorded)
                    Chip(
                      avatar: Image.asset(
                        _moodFor(day.mood).asset,
                        width: 24,
                        height: 24,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) =>
                            const Icon(Icons.mood_outlined, size: 18),
                      ),
                      label: Text(
                        '${_shortDate(day.date)}: ${_moodFor(day.mood).label}',
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPeriodSelector() {
    return SegmentedButton<_EvaluationPeriod>(
      segments: const [
        ButtonSegment(
          value: _EvaluationPeriod.weekly,
          label: Text('Mingguan'),
          icon: Icon(Icons.view_week_outlined),
        ),
        ButtonSegment(
          value: _EvaluationPeriod.monthly,
          label: Text('Bulanan'),
          icon: Icon(Icons.calendar_month_outlined),
        ),
      ],
      selected: {_evaluationPeriod},
      onSelectionChanged: (selection) {
        setState(() {
          _evaluationPeriod = selection.first;
          _periodOffset = 0;
        });
        _loadEvaluationData();
      },
    );
  }

  Widget _buildMetricSelector() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        ChoiceChip(
          avatar: const Icon(Icons.dashboard_outlined, size: 18),
          label: const Text('Semua'),
          selected: _evaluationMetric == _EvaluationMetric.all,
          selectedColor: AppColors.primaryMint.withValues(alpha: 0.16),
          onSelected: (_) {
            setState(() => _evaluationMetric = _EvaluationMetric.all);
          },
        ),
        ChoiceChip(
          avatar: const Icon(Icons.restaurant_outlined, size: 18),
          label: const Text('Makanan'),
          selected: _evaluationMetric == _EvaluationMetric.calories,
          selectedColor: AppColors.coral.withValues(alpha: 0.16),
          onSelected: (_) {
            setState(() => _evaluationMetric = _EvaluationMetric.calories);
          },
        ),
        ChoiceChip(
          avatar: const Icon(Icons.water_drop_outlined, size: 18),
          label: const Text('Minum'),
          selected: _evaluationMetric == _EvaluationMetric.water,
          selectedColor: AppColors.aqua.withValues(alpha: 0.16),
          onSelected: (_) {
            setState(() => _evaluationMetric = _EvaluationMetric.water);
          },
        ),
        ChoiceChip(
          avatar: const Icon(Icons.bedtime_outlined, size: 18),
          label: const Text('Tidur'),
          selected: _evaluationMetric == _EvaluationMetric.sleep,
          selectedColor: AppColors.indigo.withValues(alpha: 0.16),
          onSelected: (_) {
            setState(() => _evaluationMetric = _EvaluationMetric.sleep);
          },
        ),
        ChoiceChip(
          avatar: const Icon(Icons.directions_run_outlined, size: 18),
          label: const Text('Olahraga'),
          selected: _evaluationMetric == _EvaluationMetric.exercise,
          selectedColor: AppColors.primaryMint.withValues(alpha: 0.16),
          onSelected: (_) {
            setState(() => _evaluationMetric = _EvaluationMetric.exercise);
          },
        ),
        ChoiceChip(
          avatar: const Icon(Icons.mood_outlined, size: 18),
          label: const Text('Mood'),
          selected: _evaluationMetric == _EvaluationMetric.mood,
          selectedColor: AppColors.indigo.withValues(alpha: 0.16),
          onSelected: (_) {
            setState(() => _evaluationMetric = _EvaluationMetric.mood);
          },
        ),
      ],
    );
  }

  List<_EvaluationEntry> _evaluationEntries(
    List<DailyProgress> days,
    Map<String, double> caloriesByDate,
  ) {
    if (_evaluationPeriod == _EvaluationPeriod.weekly) {
      return [
        for (final day in days)
          _EvaluationEntry(
            label: _shortDate(day.date),
            value: _metricValue(day, caloriesByDate),
          ),
      ];
    }

    final entries = <_EvaluationEntry>[];
    for (var start = 0; start < days.length; start += 7) {
      final group = days.skip(start).take(7).toList();
      final average = group.isEmpty
          ? 0.0
          : group
                    .map((day) => _metricValue(day, caloriesByDate))
                    .reduce((a, b) => a + b) /
                group.length;
      entries.add(
        _EvaluationEntry(
          label: 'Mgg ${entries.length + 1}',
          value: average,
          detail:
              '${_shortDate(group.first.date)} - '
              '${_shortDate(group.last.date)}',
        ),
      );
    }
    return entries;
  }

  double _metricValue(
    DailyProgress progress,
    Map<String, double> caloriesByDate,
  ) {
    return switch (_evaluationMetric) {
      _EvaluationMetric.all => 0,
      _EvaluationMetric.water => progress.waterMl.toDouble(),
      _EvaluationMetric.exercise => progress.exerciseMinutes.toDouble(),
      _EvaluationMetric.sleep => progress.sleepMinutes.toDouble(),
      _EvaluationMetric.calories => caloriesByDate[progress.date] ?? 0,
      _EvaluationMetric.mood => progress.mood == null ? 0 : 1,
    };
  }

  int _metricTarget(HealthProfile profile) {
    return switch (_evaluationMetric) {
      _EvaluationMetric.all => 0,
      _EvaluationMetric.water => profile.targetAirMl,
      _EvaluationMetric.exercise => profile.targetOlahragaMenit,
      _EvaluationMetric.sleep => profile.targetTidurMenit,
      _EvaluationMetric.calories => profile.targetKaloriKcal,
      _EvaluationMetric.mood => 0,
    };
  }

  Color get _metricColor => switch (_evaluationMetric) {
    _EvaluationMetric.all => AppColors.primaryMint,
    _EvaluationMetric.water => AppColors.aqua,
    _EvaluationMetric.exercise => AppColors.primaryMint,
    _EvaluationMetric.sleep => AppColors.indigo,
    _EvaluationMetric.calories => AppColors.coral,
    _EvaluationMetric.mood => AppColors.indigo,
  };

  String get _metricUnit => switch (_evaluationMetric) {
    _EvaluationMetric.all => '%',
    _EvaluationMetric.water => 'ml',
    _EvaluationMetric.exercise => 'mnt',
    _EvaluationMetric.sleep => 'jam',
    _EvaluationMetric.calories => 'kkal',
    _EvaluationMetric.mood => '',
  };

  String _formatMetric(double value) {
    if (_evaluationMetric == _EvaluationMetric.sleep) {
      return _formatMinutes(value.round());
    }
    return '${value.round()} $_metricUnit';
  }

  String _periodLabel(({DateTime start, DateTime end}) range) {
    return '${_shortDate(DailyProgress.dateKey(range.start))} - '
        '${_shortDate(DailyProgress.dateKey(range.end))}';
  }

  String _shortDate(String value) {
    final date = DateTime.tryParse(value);
    if (date == null) return value;
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}';
  }
}

class _EvaluationData {
  const _EvaluationData({
    required this.days,
    required this.caloriesByDate,
    required this.proteinByDate,
    required this.foodLogsByDate,
    required this.habits,
    required this.habitProgress,
  });

  const _EvaluationData.empty()
    : days = const [],
      caloriesByDate = const {},
      proteinByDate = const {},
      foodLogsByDate = const {},
      habits = const [],
      habitProgress = const [];

  final List<DailyProgress> days;
  final Map<String, double> caloriesByDate;
  final Map<String, double> proteinByDate;
  final Map<String, List<FoodLog>> foodLogsByDate;
  final List<Habit> habits;
  final List<HabitProgress> habitProgress;
}

_SleepStatus _sleepStatus(int minutes) {
  if (minutes < 420) return _SleepStatus.less;
  if (minutes <= 540) return _SleepStatus.fresh;
  return _SleepStatus.tooMuch;
}

String _sleepAsset(_SleepStatus status) => switch (status) {
  _SleepStatus.less => 'assets/images/minti_kurang_tidur.png',
  _SleepStatus.fresh => 'assets/images/minti_tidur_segar.png',
  _SleepStatus.tooMuch => 'assets/images/minti_kebanyakan_tidur.png',
};

String _sleepMessage(_SleepStatus status, int minutes) {
  final duration = _formatMinutes(minutes);
  return switch (status) {
    _SleepStatus.less =>
      'Hoaamm... Baru tidur $duration, mataku berkantung nih! '
          'Usahakan tidur lebih awal malam ini ya.',
    _SleepStatus.fresh =>
      'Segar banget! Tidur $duration bikin tubuh dan pikiranmu siap '
          'beraktivitas penuh energi.',
    _SleepStatus.tooMuch =>
      'Waduh, tidur $duration kelamaan nih! Yuk bangun, cuci muka, '
          'dan gerak ringan biar nggak pusing.',
  };
}

_MoodOption _moodFor(String? key) => _MoodOption.values.firstWhere(
  (mood) => mood.key == key,
  orElse: () => _MoodOption.neutral,
);

TimeOfDay? _parseTimeOfDay(String? value) {
  if (value == null || value.trim().isEmpty) return null;
  final match = RegExp(
    r'^(\d{1,2}):(\d{2})(?:\s*([ap]m))?$',
    caseSensitive: false,
  ).firstMatch(value.trim());
  if (match == null) return null;

  var hour = int.tryParse(match.group(1)!) ?? -1;
  final minute = int.tryParse(match.group(2)!) ?? -1;
  final period = match.group(3)?.toUpperCase();
  if (period == 'PM' && hour < 12) hour += 12;
  if (period == 'AM' && hour == 12) hour = 0;
  if (hour < 0 || hour > 23 || minute < 0 || minute > 59) return null;
  return TimeOfDay(hour: hour, minute: minute);
}

enum _HydrationStatus { thirsty, normal, tooMuch }

class _HydrationRing extends StatelessWidget {
  const _HydrationRing({
    required this.percentage,
    required this.total,
    required this.target,
  });

  final double percentage;
  final int total;
  final int target;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 118,
      height: 118,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: 112,
            height: 112,
            child: CircularProgressIndicator(
              value: 1,
              strokeWidth: 10,
              color: AppColors.aqua.withValues(alpha: 0.12),
            ),
          ),
          SizedBox(
            width: 112,
            height: 112,
            child: CircularProgressIndicator(
              value: percentage,
              strokeWidth: 10,
              color: AppColors.aqua,
              strokeCap: StrokeCap.round,
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.water_drop, color: AppColors.aqua, size: 22),
              const SizedBox(height: 2),
              Text(
                '$total/$target',
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                '${(percentage * 100).round()}%',
                style: const TextStyle(
                  color: AppColors.aqua,
                  fontSize: 11,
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

class _HydrationStatusTile extends StatelessWidget {
  const _HydrationStatusTile({required this.status, required this.selected});

  final _HydrationStatus status;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final data = switch (status) {
      _HydrationStatus.thirsty => (
        'Haus',
        'assets/images/maskot_minti_haus.png',
      ),
      _HydrationStatus.normal => (
        'Cukup',
        'assets/images/minti_senang_tidakhaus.png',
      ),
      _HydrationStatus.tooMuch => (
        'Kembung',
        'assets/images/minti_kembung.png',
      ),
    };

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 3),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      decoration: BoxDecoration(
        color: selected
            ? AppColors.aqua.withValues(alpha: 0.12)
            : AppColors.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: selected ? AppColors.aqua : Colors.transparent,
          width: 1.5,
        ),
      ),
      child: Column(
        children: [
          Image.asset(data.$2, width: 58, height: 58, fit: BoxFit.contain),
          const SizedBox(height: 4),
          Text(
            data.$1,
            style: TextStyle(
              color: selected ? AppColors.aqua : AppColors.textSecondary,
              fontSize: 11,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _CustomWaterDialog extends StatefulWidget {
  const _CustomWaterDialog();

  @override
  State<_CustomWaterDialog> createState() => _CustomWaterDialogState();
}

class _CustomWaterDialogState extends State<_CustomWaterDialog> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final amount = int.tryParse(_controller.text.trim());
    if (amount == null || amount <= 0) {
      setState(() => _error = 'Masukkan jumlah ml lebih dari 0.');
      return;
    }
    Navigator.pop(context, amount);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Tambah air kustom'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: TextInputType.number,
        onSubmitted: (_) => _submit(),
        decoration: InputDecoration(
          labelText: 'Jumlah air (ml)',
          hintText: 'Contoh: 150',
          errorText: _error,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Tambah')),
      ],
    );
  }
}

class _EvaluationSectionCard extends StatelessWidget {
  const _EvaluationSectionCard({
    required this.title,
    required this.child,
    this.icon = Icons.insights_outlined,
    this.showMinti = false,
  });

  final String title;
  final Widget child;
  final IconData icon;
  final bool showMinti;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                if (showMinti)
                  Image.asset(
                    'assets/images/maskot_minti_sapa.png',
                    width: 30,
                    height: 30,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) =>
                        Icon(icon, color: AppColors.primaryMint),
                  )
                else
                  Icon(icon, color: AppColors.primaryMint),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

class _OverallSummaryCard extends StatelessWidget {
  const _OverallSummaryCard({
    required this.score,
    required this.status,
    required this.statusColor,
    required this.achieved,
    required this.totalTargets,
    required this.habitBonus,
    required this.averageWater,
    required this.averageCalories,
    required this.averageSleep,
    required this.averageExercise,
    required this.moodSummary,
  });

  final double score;
  final String status;
  final Color statusColor;
  final int achieved;
  final int totalTargets;
  final double habitBonus;
  final double averageWater;
  final double averageCalories;
  final double averageSleep;
  final double averageExercise;
  final String moodSummary;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'RINGKASAN KESELURUHAN',
              style: TextStyle(
                color: AppColors.primaryMint,
                fontSize: 13,
                fontWeight: FontWeight.w800,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                SizedBox(
                  width: 92,
                  height: 92,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CircularProgressIndicator(
                        value: score,
                        strokeWidth: 9,
                        color: statusColor,
                        backgroundColor: statusColor.withValues(alpha: 0.12),
                      ),
                      Text(
                        '${(score * 100).round()}%',
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          status,
                          style: TextStyle(
                            color: statusColor,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '$achieved / $totalTargets target harian tercapai',
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      const Text(
                        'Skor konsistensi harian',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                      if (habitBonus > 0) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Bonus kebiasaan tambahan +${habitBonus.toStringAsFixed(1)} poin',
                          style: const TextStyle(
                            color: AppColors.primaryMint,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 28),
            LayoutBuilder(
              builder: (context, constraints) {
                final width = (constraints.maxWidth - 8) / 2;
                return Wrap(
                  spacing: 8,
                  runSpacing: 10,
                  children: [
                    _SummaryValue(
                      width: width,
                      icon: Icons.water_drop_outlined,
                      label: 'Air',
                      value: '${(averageWater / 1000).toStringAsFixed(1)} L/hr',
                      color: AppColors.aqua,
                    ),
                    _SummaryValue(
                      width: width,
                      icon: Icons.restaurant_outlined,
                      label: 'Makan',
                      value: '${averageCalories.round()} kkal/hr',
                      color: AppColors.coral,
                    ),
                    _SummaryValue(
                      width: width,
                      icon: Icons.bedtime_outlined,
                      label: 'Tidur',
                      value: _formatMinutes(averageSleep.round()),
                      color: AppColors.indigo,
                    ),
                    _SummaryValue(
                      width: width,
                      icon: Icons.directions_run_outlined,
                      label: 'Olahraga',
                      value: '${averageExercise.round()} mnt/hr',
                      color: AppColors.primaryMint,
                    ),
                    _SummaryValue(
                      width: constraints.maxWidth,
                      icon: Icons.mood_outlined,
                      label: 'Mood dominan',
                      value: moodSummary,
                      color: AppColors.indigo,
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryValue extends StatelessWidget {
  const _SummaryValue({
    required this.width,
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final double width;
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Row(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                  ),
                ),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OverallDayCard extends StatelessWidget {
  const _OverallDayCard({
    required this.day,
    required this.calories,
    required this.achievedTargets,
    required this.habitCompleted,
    required this.habitTotal,
  });

  final DailyProgress day;
  final double calories;
  final int achievedTargets;
  final int habitCompleted;
  final int habitTotal;

  @override
  Widget build(BuildContext context) {
    final date = DateTime.tryParse(day.date);
    final dateLabel = day.date == DailyProgress.dateKey()
        ? 'Hari ini'
        : date == null
        ? day.date
        : '${date.day.toString().padLeft(2, '0')}/'
              '${date.month.toString().padLeft(2, '0')}';
    final mood = day.mood == null ? null : _moodFor(day.mood);
    final score = achievedTargets / 4;

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    dateLabel,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Text(
                  '$achievedTargets/4 target',
                  style: TextStyle(
                    color: score >= 0.75
                        ? AppColors.primaryMint
                        : AppColors.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (habitTotal > 0) ...[
                  const SizedBox(width: 8),
                  Text(
                    '+$habitCompleted kebiasaan',
                    style: const TextStyle(
                      color: AppColors.primaryMint,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
                if (mood != null) ...[
                  const SizedBox(width: 8),
                  Image.asset(
                    mood.asset,
                    width: 24,
                    height: 24,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) =>
                        const Icon(Icons.mood_outlined, size: 20),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Air ${(day.waterMl / 1000).toStringAsFixed(1)} L',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    'Makan ${calories.round()} kkal',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    'Tidur ${_formatMinutes(day.sleepMinutes)}',
                    textAlign: TextAlign.end,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FoodDetailCard extends StatelessWidget {
  const _FoodDetailCard({
    required this.date,
    required this.calories,
    required this.protein,
    required this.targetCalories,
    required this.targetProtein,
  });

  final String date;
  final double calories;
  final double protein;
  final double targetCalories;
  final double targetProtein;

  @override
  Widget build(BuildContext context) {
    final calorieProgress = DailyProgress.percentage(
      calories.round(),
      targetCalories.round(),
    );
    final proteinIsEnough = targetProtein <= 0 || protein >= targetProtein;
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              date,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: calorieProgress,
              color: AppColors.coral,
              backgroundColor: AppColors.coral.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${calories.round()} kkal',
                    style: const TextStyle(
                      color: AppColors.coral,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Text(
                  'Protein ${protein.round()} g',
                  style: TextStyle(
                    color: proteinIsEnough
                        ? AppColors.primaryMint
                        : AppColors.coral,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            if (targetProtein > 0)
              Text(
                proteinIsEnough ? 'Protein cukup' : 'Protein masih kurang',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _EvaluationEntry {
  const _EvaluationEntry({
    required this.label,
    required this.value,
    this.detail,
  });

  final String label;
  final double value;
  final String? detail;
}

class _EvaluationChart extends StatelessWidget {
  const _EvaluationChart({
    required this.entries,
    required this.target,
    required this.color,
    required this.targetLabel,
  });

  final List<_EvaluationEntry> entries;
  final double target;
  final Color color;
  final String targetLabel;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 220,
      child: CustomPaint(
        painter: _EvaluationChartPainter(
          entries: entries,
          target: target,
          color: color,
          targetLabel: targetLabel,
        ),
      ),
    );
  }
}

class _EvaluationChartPainter extends CustomPainter {
  _EvaluationChartPainter({
    required this.entries,
    required this.target,
    required this.color,
    required this.targetLabel,
  });

  final List<_EvaluationEntry> entries;
  final double target;
  final Color color;
  final String targetLabel;

  @override
  void paint(Canvas canvas, Size size) {
    if (entries.isEmpty) return;

    final values = entries.map((entry) => entry.value);
    final maxValue = math.max(target, values.reduce(math.max));
    final safeMax = maxValue <= 0 ? 1.0 : maxValue;
    const left = 12.0;
    const right = 8.0;
    const top = 12.0;
    const bottom = 182.0;
    final chartWidth = size.width - left - right;
    final chartHeight = bottom - top;
    final slotWidth = chartWidth / entries.length;
    final barWidth = math.min(24.0, slotWidth * 0.56);

    final axisPaint = Paint()
      ..color = AppColors.textSecondary.withValues(alpha: 0.25)
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(left, bottom),
      Offset(size.width - right, bottom),
      axisPaint,
    );

    final targetY = bottom - (target / safeMax) * chartHeight;
    final targetPaint = Paint()
      ..color = color.withValues(alpha: 0.7)
      ..strokeWidth = 1.5;
    for (var x = left; x < size.width - right; x += 8) {
      canvas.drawLine(
        Offset(x, targetY),
        Offset(math.min(x + 4, size.width - right), targetY),
        targetPaint,
      );
    }

    final barPaint = Paint()..color = color;
    for (var index = 0; index < entries.length; index++) {
      final entry = entries[index];
      final barHeight = (entry.value / safeMax) * chartHeight;
      final x = left + index * slotWidth + (slotWidth - barWidth) / 2;
      final rect = RRect.fromRectAndCorners(
        Rect.fromLTWH(
          x,
          bottom - barHeight,
          barWidth,
          barHeight < 2 ? 2 : barHeight,
        ),
        topLeft: const Radius.circular(6),
        topRight: const Radius.circular(6),
      );
      canvas.drawRRect(rect, barPaint);
      _drawText(
        canvas,
        entry.label,
        Offset(left + index * slotWidth + slotWidth / 2, bottom + 8),
        textAlign: TextAlign.center,
        fontSize: 10,
        color: AppColors.textSecondary,
      );
    }

    _drawText(
      canvas,
      'Target $targetLabel',
      Offset(size.width - right, math.max(0, targetY - 18)),
      textAlign: TextAlign.right,
      fontSize: 10,
      color: color,
    );
  }

  void _drawText(
    Canvas canvas,
    String text,
    Offset center, {
    required TextAlign textAlign,
    required double fontSize,
    required Color color,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: FontWeight.w600,
        ),
      ),
      textAlign: textAlign,
      textDirection: TextDirection.ltr,
    )..layout();
    final x = textAlign == TextAlign.right
        ? center.dx - painter.width
        : center.dx - painter.width / 2;
    painter.paint(canvas, Offset(x, center.dy));
  }

  @override
  bool shouldRepaint(covariant _EvaluationChartPainter oldDelegate) {
    return oldDelegate.entries != entries ||
        oldDelegate.target != target ||
        oldDelegate.color != color ||
        oldDelegate.targetLabel != targetLabel;
  }
}

class _EvaluationDetailCard extends StatelessWidget {
  const _EvaluationDetailCard({
    required this.entry,
    required this.target,
    required this.color,
    required this.unit,
  });

  final _EvaluationEntry entry;
  final double target;
  final Color color;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final percentage = DailyProgress.percentage(
      entry.value.round(),
      target.round(),
    );
    final actual = unit == 'jam'
        ? _formatMinutes(entry.value.round())
        : '${entry.value.round()} $unit';
    final targetText = unit == 'jam'
        ? _formatMinutes(target.round())
        : '${target.round()} $unit';

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.label,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (entry.detail != null)
                    Text(
                      entry.detail!,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: percentage,
                    minHeight: 6,
                    color: color,
                    backgroundColor: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  actual,
                  style: TextStyle(color: color, fontWeight: FontWeight.w800),
                ),
                Text(
                  'dari $targetText',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SleepQualityCard extends StatelessWidget {
  const _SleepQualityCard({
    required this.status,
    required this.durationMinutes,
    required this.targetMinutes,
    required this.percentage,
    required this.hasSavedSleep,
  });

  final _SleepStatus status;
  final int durationMinutes;
  final int targetMinutes;
  final double percentage;
  final bool hasSavedSleep;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: AppColors.surface,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'KUALITAS TIDUR',
              style: TextStyle(
                color: AppColors.indigo,
                fontSize: 13,
                fontWeight: FontWeight.w800,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Image.asset(
                  _sleepAsset(status),
                  width: 108,
                  height: 118,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const Icon(
                    Icons.bedtime_outlined,
                    size: 72,
                    color: AppColors.indigo,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.indigo.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      hasSavedSleep
                          ? _sleepMessage(status, durationMinutes)
                          : 'Atur waktu tidur dan bangun untuk melihat '
                                'kualitas tidurmu. Pratinjau durasi saat ini '
                                '${_formatMinutes(durationMinutes)}.',
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        height: 1.35,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${hasSavedSleep ? 'Tidur terakhir' : 'Pratinjau durasi'}: '
              '${_formatMinutes(durationMinutes)} / '
              '${_formatMinutes(targetMinutes)} '
              '(${(percentage * 100).round()}%)',
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: percentage,
              minHeight: 9,
              color: AppColors.indigo,
              backgroundColor: AppColors.indigo.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(9),
            ),
          ],
        ),
      ),
    );
  }
}

class _MoodSpeechCard extends StatelessWidget {
  const _MoodSpeechCard({required this.mood});

  final _MoodOption? mood;

  @override
  Widget build(BuildContext context) {
    final activeMood = mood ?? _MoodOption.neutral;
    final message = mood == null
        ? 'Bagaimana perasaanmu hari ini? Pilih mood untuk melihat ekspresi Minti.'
        : activeMood.message;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.softMint,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Image.asset(
            activeMood.asset,
            width: 76,
            height: 82,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => const Icon(
              Icons.mood_outlined,
              size: 40,
              color: AppColors.primaryMint,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: AppColors.textPrimary,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TimePickerCard extends StatelessWidget {
  const _TimePickerCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.indigo.withValues(alpha: 0.18)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AppColors.indigo),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({
    required this.title,
    required this.value,
    required this.percentage,
    required this.color,
    required this.icon,
  });

  final String title;
  final String value;
  final double percentage;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              backgroundColor: color.withValues(alpha: 0.12),
              foregroundColor: color,
              child: Icon(icon),
            ),
            const SizedBox(height: 12),
            Text(title, style: const TextStyle(color: AppColors.textSecondary)),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: percentage,
              minHeight: 8,
              color: color,
              backgroundColor: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            const SizedBox(height: 6),
            Text('${(percentage * 100).round()}% tercapai'),
          ],
        ),
      ),
    );
  }
}

String _formatDuration(Duration duration) {
  final hours = duration.inHours.toString().padLeft(2, '0');
  final minutes = (duration.inMinutes % 60).toString().padLeft(2, '0');
  final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
  return '$hours:$minutes:$seconds';
}

String _formatMinutes(int minutes) {
  final hours = minutes ~/ 60;
  final remainder = minutes % 60;
  if (hours == 0) return '$remainder mnt';
  if (remainder == 0) return '$hours jam';
  return '$hours jam $remainder mnt';
}
