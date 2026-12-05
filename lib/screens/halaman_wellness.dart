import 'dart:async';
import 'dart:math' as math;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/daily_progress.dart';
import '../models/health_profile.dart';
import '../providers/daily_progress_provider.dart';
import '../services/profile_service.dart';
import '../utils/app_colors.dart';
import '../widgets/app_brand_header.dart';
import '../widgets/sehatku_drawer.dart';

enum WellnessFeature { hydration, exercise, sleepMood, weekly }

enum _EvaluationPeriod { weekly, monthly }

enum _EvaluationMetric { water, exercise, sleep }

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
  _EvaluationPeriod _evaluationPeriod = _EvaluationPeriod.weekly;
  _EvaluationMetric _evaluationMetric = _EvaluationMetric.water;
  int _periodOffset = 0;
  Future<List<DailyProgress>>? _evaluationFuture;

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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadProgress();
      if (widget.feature == WellnessFeature.weekly) {
        _loadEvaluationData();
      }
    });
  }

  @override
  void dispose() {
    _stopwatch?.cancel();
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
      await context.read<DailyProgressProvider>().load(uid);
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

  Future<List<DailyProgress>> _fetchEvaluationData(String uid) async {
    final range = _selectedPeriod();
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

  void _changePeriod(int amount) {
    if (amount > 0 && _periodOffset >= 0) return;
    setState(() => _periodOffset += amount);
    _loadEvaluationData();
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: Row(
          children: [
            const AppBrandHeader(compact: true),
            const Spacer(),
            Flexible(
              child: Text(
                _title,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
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
    final percentage = DailyProgress.percentage(
      progress.today.waterMl,
      profile.targetAirMl,
    );
    return _ProgressCard(
      title: 'Air hari ini',
      value: '${progress.today.waterMl} / ${profile.targetAirMl} ml',
      percentage: percentage,
      color: AppColors.aqua,
      icon: Icons.water_drop_outlined,
      actions: [
        OutlinedButton(
          onPressed: () => _addWater(250),
          child: const Text('+250 ml'),
        ),
        OutlinedButton(
          onPressed: () => _addWater(500),
          child: const Text('+500 ml'),
        ),
      ],
    );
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
    return Column(
      children: [
        _ProgressCard(
          title: 'Tidur terakhir',
          value:
              '${_formatMinutes(progress.today.sleepMinutes)} / ${_formatMinutes(profile.targetTidurMenit)}',
          percentage: DailyProgress.percentage(
            progress.today.sleepMinutes,
            profile.targetTidurMenit,
          ),
          color: AppColors.indigo,
          icon: Icons.bedtime_outlined,
        ),
        const SizedBox(height: 16),
        Card(
          elevation: 0,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _TimePickerRow(
                  label: 'Mulai tidur',
                  value: _sleepStart.format(context),
                  onTap: () => _pickSleepTime(start: true),
                ),
                _TimePickerRow(
                  label: 'Jam bangun',
                  value: _sleepEnd.format(context),
                  onTap: () => _pickSleepTime(start: false),
                ),
                Text(
                  'Durasi: ${_formatMinutes(duration)}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _saveSleep,
                  child: const Text('Simpan tidur'),
                ),
                const Divider(height: 28),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Mood hari ini',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final mood in ['😊 Senang', '😐 Biasa', '😴 Lelah'])
                      ChoiceChip(
                        label: Text(mood),
                        selected: _mood == mood,
                        onSelected: (_) => setState(() => _mood = mood),
                      ),
                  ],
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

    return FutureBuilder<List<DailyProgress>>(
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

        final days = snapshot.data ?? const <DailyProgress>[];
        final entries = _evaluationEntries(days);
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
            for (final entry in entries)
              _EvaluationDetailCard(
                entry: entry,
                target: target,
                color: _metricColor,
                unit: _metricUnit,
              ),
          ],
        );
      },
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
      children: [
        ChoiceChip(
          avatar: const Icon(Icons.water_drop_outlined, size: 18),
          label: const Text('Air'),
          selected: _evaluationMetric == _EvaluationMetric.water,
          selectedColor: AppColors.aqua.withValues(alpha: 0.16),
          onSelected: (_) {
            setState(() => _evaluationMetric = _EvaluationMetric.water);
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
          avatar: const Icon(Icons.bedtime_outlined, size: 18),
          label: const Text('Tidur'),
          selected: _evaluationMetric == _EvaluationMetric.sleep,
          selectedColor: AppColors.indigo.withValues(alpha: 0.16),
          onSelected: (_) {
            setState(() => _evaluationMetric = _EvaluationMetric.sleep);
          },
        ),
      ],
    );
  }

  List<_EvaluationEntry> _evaluationEntries(List<DailyProgress> days) {
    if (_evaluationPeriod == _EvaluationPeriod.weekly) {
      return [
        for (final day in days)
          _EvaluationEntry(
            label: _shortDate(day.date),
            value: _metricValue(day),
          ),
      ];
    }

    final entries = <_EvaluationEntry>[];
    for (var start = 0; start < days.length; start += 7) {
      final group = days.skip(start).take(7).toList();
      final average = group.isEmpty
          ? 0.0
          : group.map(_metricValue).reduce((a, b) => a + b) / group.length;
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

  double _metricValue(DailyProgress progress) {
    return switch (_evaluationMetric) {
      _EvaluationMetric.water => progress.waterMl.toDouble(),
      _EvaluationMetric.exercise => progress.exerciseMinutes.toDouble(),
      _EvaluationMetric.sleep => progress.sleepMinutes.toDouble(),
    };
  }

  int _metricTarget(HealthProfile profile) {
    return switch (_evaluationMetric) {
      _EvaluationMetric.water => profile.targetAirMl,
      _EvaluationMetric.exercise => profile.targetOlahragaMenit,
      _EvaluationMetric.sleep => profile.targetTidurMenit,
    };
  }

  Color get _metricColor => switch (_evaluationMetric) {
    _EvaluationMetric.water => AppColors.aqua,
    _EvaluationMetric.exercise => AppColors.primaryMint,
    _EvaluationMetric.sleep => AppColors.indigo,
  };

  String get _metricUnit => switch (_evaluationMetric) {
    _EvaluationMetric.water => 'ml',
    _EvaluationMetric.exercise => 'mnt',
    _EvaluationMetric.sleep => 'jam',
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

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({
    required this.title,
    required this.value,
    required this.percentage,
    required this.color,
    required this.icon,
    this.actions = const [],
  });

  final String title;
  final String value;
  final double percentage;
  final Color color;
  final IconData icon;
  final List<Widget> actions;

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
            if (actions.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(spacing: 8, children: actions),
            ],
          ],
        ),
      ),
    );
  }
}

class _TimePickerRow extends StatelessWidget {
  const _TimePickerRow({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      trailing: TextButton(onPressed: onTap, child: Text(value)),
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
