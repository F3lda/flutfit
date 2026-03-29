import 'package:flutter/material.dart';

import '../models/workout_session.dart';

class StatsOverlay extends StatelessWidget {
  final WorkoutSession session;

  const StatsOverlay({super.key, required this.session});

  @override
  Widget build(BuildContext context) {
    final avgMs = session.averageRepDuration.inMilliseconds;
    final fastest = session.fastestRep;
    final slowest = session.slowestRep;

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.75),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${session.exerciseType.label} — Results',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _StatTile(
                label: 'Total Reps',
                value: '${session.totalReps}',
                icon: Icons.repeat,
                color: session.exerciseType.color,
              ),
              _StatTile(
                label: 'Duration',
                value: _formatDuration(session.totalDuration),
                icon: Icons.timer,
                color: Colors.blueAccent,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _StatTile(
                label: 'Avg / Rep',
                value: avgMs > 0 ? '${(avgMs / 1000).toStringAsFixed(1)}s' : '-',
                icon: Icons.speed,
                color: Colors.tealAccent,
              ),
              _StatTile(
                label: 'Avg Intensity',
                value: session.averagePeakAcceleration.toStringAsFixed(1),
                icon: Icons.bolt,
                color: Colors.amberAccent,
              ),
            ],
          ),
          if (fastest != null && slowest != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                _StatTile(
                  label: 'Fastest',
                  value:
                      '${(fastest.durationFromPrevious.inMilliseconds / 1000).toStringAsFixed(1)}s',
                  icon: Icons.flash_on,
                  color: Colors.greenAccent,
                ),
                _StatTile(
                  label: 'Slowest',
                  value:
                      '${(slowest.durationFromPrevious.inMilliseconds / 1000).toStringAsFixed(1)}s',
                  icon: Icons.hourglass_bottom,
                  color: Colors.redAccent,
                ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          _TempoGraph(session: session),
        ],
      ),
    );
  }

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes;
    final seconds = d.inSeconds % 60;
    return '${minutes}m ${seconds}s';
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Row(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  label,
                  style: TextStyle(
                    color: Colors.grey.shade400,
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

/// Simple tempo graph showing rep duration over time (fatigue curve).
class _TempoGraph extends StatelessWidget {
  final WorkoutSession session;

  const _TempoGraph({required this.session});

  @override
  Widget build(BuildContext context) {
    final reps = session.reps;
    if (reps.length < 2) return const SizedBox.shrink();

    // Skip first rep (no duration)
    final durations = reps.skip(1).map((r) => r.durationFromPrevious.inMilliseconds.toDouble()).toList();
    final maxDur = durations.reduce((a, b) => a > b ? a : b);
    final minDur = durations.reduce((a, b) => a < b ? a : b);
    final range = maxDur - minDur;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Tempo (fatigue curve)',
          style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
        ),
        const SizedBox(height: 4),
        SizedBox(
          height: 60,
          child: CustomPaint(
            size: const Size(double.infinity, 60),
            painter: _TempoGraphPainter(
              durations: durations,
              minDur: minDur,
              range: range,
              color: session.exerciseType.color,
            ),
          ),
        ),
      ],
    );
  }
}

class _TempoGraphPainter extends CustomPainter {
  final List<double> durations;
  final double minDur;
  final double range;
  final Color color;

  _TempoGraphPainter({
    required this.durations,
    required this.minDur,
    required this.range,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (durations.isEmpty) return;

    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final dotPaint = Paint()..color = color;

    final path = Path();
    for (var i = 0; i < durations.length; i++) {
      final x = durations.length > 1
          ? (i / (durations.length - 1)) * size.width
          : size.width / 2;
      final normalized = range > 0 ? (durations[i] - minDur) / range : 0.5;
      final y = size.height - (normalized * size.height * 0.8 + size.height * 0.1);

      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }

      canvas.drawCircle(Offset(x, y), 3, dotPaint);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
