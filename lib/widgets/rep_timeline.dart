import 'package:flutter/material.dart';

import '../models/rep_data.dart';
import '../models/workout_session.dart';

class RepTimeline extends StatefulWidget {
  final WorkoutSession session;
  final ValueChanged<int>? onRepSelected;
  final int? activeRepNumber;
  final double? progress; // 0..1 playback progress

  const RepTimeline({
    super.key,
    required this.session,
    this.onRepSelected,
    this.activeRepNumber,
    this.progress,
  });

  @override
  State<RepTimeline> createState() => _RepTimelineState();
}

class _RepTimelineState extends State<RepTimeline> {
  int? _tappedRep;

  int? get _selectedRep => widget.activeRepNumber ?? _tappedRep;

  @override
  Widget build(BuildContext context) {
    final reps = widget.session.reps;
    if (reps.isEmpty) {
      return const SizedBox(
        height: 40,
        child: Center(
          child: Text('No reps recorded',
              style: TextStyle(color: Colors.grey)),
        ),
      );
    }

    final avgDuration = widget.session.averageRepDuration;
    final totalMs = widget.session.totalDuration.inMilliseconds.toDouble();

    return SizedBox(
      height: 60,
      child: LayoutBuilder(builder: (context, constraints) {
        final width = constraints.maxWidth - 32;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Background track
              Positioned(
                left: 0,
                right: 0,
                top: 20,
                child: Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade800,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              // Progress fill
              if (widget.progress != null)
                Positioned(
                  left: 0,
                  top: 20,
                  child: Container(
                    height: 4,
                    width: widget.progress! * width,
                    decoration: BoxDecoration(
                      color: widget.session.exerciseType.color.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),

              // Playback cursor
              if (widget.progress != null)
                Positioned(
                  left: widget.progress! * width - 1,
                  top: 14,
                  child: Container(
                    width: 2,
                    height: 16,
                    color: Colors.white.withOpacity(0.6),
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
                // Has this rep been "played" yet?
                final isPlayed = widget.progress != null &&
                    widget.progress! >= fraction;

                return Positioned(
                  left: x - (isSelected ? 10 : 6),
                  top: isSelected ? 10 : 14,
                  child: GestureDetector(
                    onTap: () {
                      setState(() => _tappedRep = rep.repNumber);
                      widget.onRepSelected?.call(rep.repNumber);
                    },
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: isSelected ? 20 : 12,
                          height: isSelected ? 20 : 12,
                          decoration: BoxDecoration(
                            color: isPlayed ? color : color.withOpacity(0.3),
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
                            style: const TextStyle(
                                fontSize: 9, color: Colors.white70),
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
}
