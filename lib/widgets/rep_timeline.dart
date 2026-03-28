import 'package:flutter/material.dart';

import '../models/rep_data.dart';
import '../models/workout_session.dart';

class RepTimeline extends StatefulWidget {
  final WorkoutSession session;
  final ValueChanged<int>? onRepSelected;

  const RepTimeline({
    super.key,
    required this.session,
    this.onRepSelected,
  });

  @override
  State<RepTimeline> createState() => _RepTimelineState();
}

class _RepTimelineState extends State<RepTimeline> {
  int? _selectedRep;

  @override
  Widget build(BuildContext context) {
    final reps = widget.session.reps;
    if (reps.isEmpty) {
      return const SizedBox(
        height: 60,
        child: Center(child: Text('No reps recorded')),
      );
    }

    final avgDuration = widget.session.averageRepDuration;
    final totalMs = widget.session.totalDuration.inMilliseconds.toDouble();

    return SingleChildScrollView(
      child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            'Timeline',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 80,
          child: LayoutBuilder(builder: (context, constraints) {
            final width = constraints.maxWidth - 32; // padding
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Stack(
                children: [
                  // Background track
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 25,
                    child: Container(
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  // Rep markers
                  ...reps.map((rep) {
                    final posMs = rep.timestamp
                        .difference(widget.session.startTime)
                        .inMilliseconds;
                    final fraction =
                        totalMs > 0 ? (posMs / totalMs).clamp(0.0, 1.0) : 0.0;
                    final x = fraction * width;
                    final color = _repColor(rep, avgDuration);
                    final isSelected = _selectedRep == rep.repNumber;

                    return Positioned(
                      left: x - (isSelected ? 10 : 7),
                      top: isSelected ? 14 : 18,
                      child: GestureDetector(
                        onTap: () {
                          setState(() => _selectedRep = rep.repNumber);
                          widget.onRepSelected?.call(rep.repNumber);
                        },
                        child: Column(
                          children: [
                            Container(
                              width: isSelected ? 20 : 14,
                              height: isSelected ? 20 : 14,
                              decoration: BoxDecoration(
                                color: color,
                                shape: BoxShape.circle,
                                border: isSelected
                                    ? Border.all(color: Colors.white, width: 2)
                                    : null,
                                boxShadow: isSelected
                                    ? [
                                        BoxShadow(
                                          color: color.withOpacity(0.5),
                                          blurRadius: 6,
                                        )
                                      ]
                                    : null,
                              ),
                            ),
                            if (isSelected)
                              Text(
                                '#${rep.repNumber}',
                                style: const TextStyle(fontSize: 10),
                              ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
            );
          }),
        ),
        // Legend
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              _legendDot(Colors.green, 'Consistent'),
              const SizedBox(width: 12),
              _legendDot(Colors.orange, 'Slowing'),
              const SizedBox(width: 12),
              _legendDot(Colors.red, 'Slow'),
            ],
          ),
        ),
      ],
    ),
    );
  }

  Color _repColor(RepData rep, Duration avgDuration) {
    if (rep.repNumber <= 1 || avgDuration == Duration.zero) {
      return Colors.green;
    }
    switch (rep.paceRelativeTo(avgDuration)) {
      case RepPace.consistent:
        return Colors.green;
      case RepPace.slowing:
        return Colors.orange;
      case RepPace.significantlySlower:
        return Colors.red;
    }
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
      ],
    );
  }
}
