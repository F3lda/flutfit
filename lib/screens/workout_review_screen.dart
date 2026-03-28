import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';

import '../models/workout_session.dart';
import '../providers/providers.dart';
import '../widgets/rep_timeline.dart';
import '../widgets/stats_overlay.dart';

class WorkoutReviewScreen extends ConsumerWidget {
  final WorkoutSession session;

  const WorkoutReviewScreen({super.key, required this.session});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A1A2E),
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () {
                      ref.read(workoutProvider.notifier).reset();
                      Navigator.of(context).popUntil((r) => r.isFirst);
                    },
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Workout Review',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const Spacer(),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: session.exerciseType.color.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      session.exerciseType.label,
                      style: TextStyle(
                        color: session.exerciseType.color,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // 3D Model Viewer
            Expanded(
              flex: 3,
              child: _ModelViewerSection(session: session),
            ),

            // Timeline
            Expanded(
              flex: 2,
              child: RepTimeline(
                session: session,
                onRepSelected: (repNumber) {
                  // Future: sync 3D animation to selected rep
                },
              ),
            ),

            // Stats
            Expanded(
              flex: 3,
              child: SingleChildScrollView(
                child: StatsOverlay(session: session),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModelViewerSection extends StatelessWidget {
  final WorkoutSession session;

  const _ModelViewerSection({required this.session});

  String get _modelAsset {
    switch (session.exerciseType) {
      case _:
        // Default model — replace with exercise-specific .glb files
        return 'assets/models/humanoid.glb';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF16213E),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white10),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // 3D Model
          ModelViewer(
            src: _modelAsset,
            alt: '3D exercise figure',
            autoPlay: true,
            autoRotate: true,
            cameraControls: true,
            backgroundColor: const Color(0xFF16213E),
            animationName: null, // plays default animation
          ),

          // Big rep count overlay
          Positioned(
            top: 12,
            right: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.repeat, color: session.exerciseType.color, size: 20),
                  const SizedBox(width: 6),
                  Text(
                    '${session.totalReps} reps',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Placeholder hint
          if (session.totalReps == 0)
            const Center(
              child: Text(
                'No reps recorded',
                style: TextStyle(color: Colors.white38, fontSize: 16),
              ),
            ),
        ],
      ),
    );
  }
}
