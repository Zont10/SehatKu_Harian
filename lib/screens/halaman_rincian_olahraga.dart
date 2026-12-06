import 'package:material_ui/material_ui.dart';

import '../models/workout_session.dart';
import '../utils/app_colors.dart';
import '../widgets/app_brand_header.dart';

class HalamanRincianOlahraga extends StatelessWidget {
  const HalamanRincianOlahraga({
    required this.session,
    required this.targetMinutes,
    super.key,
  });

  final WorkoutSession session;
  final int targetMinutes;

  @override
  Widget build(BuildContext context) {
    final targetPercentage = targetMinutes <= 0
        ? 0
        : ((session.durationMinutes / targetMinutes) * 100).round();
    final caloriesPerMinute = session.durationSeconds == 0
        ? 0
        : session.caloriesKcal / (session.durationSeconds / 60);
    final isOutdoor = session.category == WorkoutCategory.outdoor;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: const AppBrandHeader(compact: true),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Container(
              color: AppColors.softMint,
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Image.asset(
                    'assets/images/maskot_minti_semangat.png',
                    width: 92,
                    height: 92,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Mantap! Sesi olahragamu berhasil disimpan 🎉',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            session.activityName,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 26,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Selesai ${_formatDateTime(session.completedAt)} • '
            '${_categoryLabel(session.category)}',
            style: const TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.35,
            children: [
              _ResultCard(
                icon: Icons.timer_outlined,
                label: 'Durasi',
                value: _formatMinutes(session.durationSeconds),
                color: AppColors.primaryMint,
              ),
              _ResultCard(
                icon: Icons.local_fire_department_outlined,
                label: 'Kalori estimasi',
                value: '${session.caloriesKcal} kkal',
                color: AppColors.coral,
              ),
              _ResultCard(
                icon: Icons.speed_outlined,
                label: 'Laju bakar',
                value: '${caloriesPerMinute.toStringAsFixed(1)} kkal/mnt',
                color: AppColors.aqua,
              ),
              _ResultCard(
                icon: Icons.tune_outlined,
                label: 'Intensitas',
                value: _intensityLabel(session.intensity),
                color: AppColors.indigo,
              ),
              _ResultCard(
                icon: Icons.flag_outlined,
                label: 'Target olahraga',
                value: '$targetPercentage%',
                color: AppColors.primaryMint,
              ),
              _ResultCard(
                icon: isOutdoor
                    ? Icons.location_off_outlined
                    : Icons.home_outlined,
                label: isOutdoor ? 'Jarak & kecepatan' : 'Kategori',
                value: isOutdoor ? 'GPS belum aktif' : 'Indoor',
                color: AppColors.textSecondary,
              ),
            ],
          ),
          const SizedBox(height: 20),
          Card(
            elevation: 0,
            color: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Tren estimasi kalori',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Perkiraan kalori kumulatif selama sesi latihan.',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 190,
                    child: CustomPaint(
                      painter: _WorkoutTrendPainter(
                        calories: session.caloriesKcal,
                        color: AppColors.coral,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color),
            const Spacer(),
            Text(
              label,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 11,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              value,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _formatMinutes(int seconds) {
  final minutes = seconds ~/ 60;
  final remaining = seconds % 60;
  if (minutes == 0) return '$remaining dtk';
  return '$minutes mnt ${remaining.toString().padLeft(2, '0')} dtk';
}

String _intensityLabel(WorkoutIntensity intensity) {
  return switch (intensity) {
    WorkoutIntensity.light => 'Ringan',
    WorkoutIntensity.moderate => 'Sedang',
    WorkoutIntensity.heavy => 'Berat',
  };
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

String _categoryLabel(WorkoutCategory category) {
  return switch (category) {
    WorkoutCategory.outdoor => 'Outdoor',
    WorkoutCategory.indoor => 'Indoor',
    WorkoutCategory.custom => 'Kustom',
  };
}

class _WorkoutTrendPainter extends CustomPainter {
  _WorkoutTrendPainter({required this.calories, required this.color});

  final int calories;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 8.0;
    const right = 8.0;
    const top = 12.0;
    const bottom = 158.0;
    final width = size.width - left - right;
    final height = bottom - top;
    final values = [0.0, 0.22, 0.45, 0.7, 0.86, 1.0];
    final points = [
      for (var index = 0; index < values.length; index++)
        Offset(
          left + width * index / (values.length - 1),
          bottom - height * values[index],
        ),
    ];

    final gridPaint = Paint()
      ..color = AppColors.textSecondary.withValues(alpha: 0.16)
      ..strokeWidth = 1;
    for (var index = 0; index < 4; index++) {
      final y = top + height * index / 3;
      canvas.drawLine(
        Offset(left, y),
        Offset(size.width - right, y),
        gridPaint,
      );
    }

    final linePaint = Paint()
      ..color = color
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final point in points.skip(1)) {
      path.lineTo(point.dx, point.dy);
    }
    canvas.drawPath(path, linePaint);

    final dotPaint = Paint()..color = color;
    for (final point in points) {
      canvas.drawCircle(point, 4, dotPaint);
    }

    _drawText(
      canvas,
      '0',
      Offset(left, bottom + 10),
      TextAlign.left,
      AppColors.textSecondary,
    );
    _drawText(
      canvas,
      '$calories kkal',
      Offset(size.width - right, top - 2),
      TextAlign.right,
      color,
    );
  }

  void _drawText(
    Canvas canvas,
    String text,
    Offset offset,
    TextAlign align,
    Color color,
  ) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
      textAlign: align,
      textDirection: TextDirection.ltr,
    )..layout();
    final x = align == TextAlign.right ? offset.dx - painter.width : offset.dx;
    painter.paint(canvas, Offset(x, offset.dy));
  }

  @override
  bool shouldRepaint(covariant _WorkoutTrendPainter oldDelegate) {
    return oldDelegate.calories != calories || oldDelegate.color != color;
  }
}
