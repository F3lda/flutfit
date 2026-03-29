import 'dart:math';

import 'package:flutter/material.dart';

import '../models/exercise_type.dart';

/// Animated stick-figure widget that shows realistic exercise movements.
/// Replaces the 3D GLB model viewer with hand-crafted 2D animations for
/// squats, push-ups, and pull-ups.
class ExerciseAnimationWidget extends StatefulWidget {
  final ExerciseType exerciseType;
  final Color? accentColor;

  const ExerciseAnimationWidget({
    super.key,
    required this.exerciseType,
    this.accentColor,
  });

  @override
  State<ExerciseAnimationWidget> createState() =>
      ExerciseAnimationWidgetState();
}

class ExerciseAnimationWidgetState extends State<ExerciseAnimationWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Play the animation once. [speed] scales playback rate.
  Future<void> play({double speed = 1.0}) async {
    _controller.duration = Duration(
      milliseconds: (2000 / speed).round(),
    );
    if (_controller.value >= 1.0) {
      _controller.value = 0.0;
    }
    _controller.forward();
  }

  /// Pause at current frame.
  Future<void> pause() async {
    _controller.stop();
  }

  /// Reset to standing pose.
  Future<void> resetToStart() async {
    _controller.stop();
    _controller.value = 0.0;
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.accentColor ?? widget.exerciseType.color;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return CustomPaint(
          painter: _ExercisePainter(
            exerciseType: widget.exerciseType,
            progress: _controller.value,
            color: color,
          ),
          size: Size.infinite,
        );
      },
    );
  }
}

/// Draws a stick figure performing the given exercise at the given progress
/// (0.0 = start/standing, 0.5 = bottom of movement, 1.0 = back to start).
class _ExercisePainter extends CustomPainter {
  final ExerciseType exerciseType;
  final double progress;
  final Color color;

  _ExercisePainter({
    required this.exerciseType,
    required this.progress,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    switch (exerciseType) {
      case ExerciseType.squats:
        _drawSquat(canvas, size);
      case ExerciseType.pushups:
        _drawPushup(canvas, size);
      case ExerciseType.pullups:
        _drawPullup(canvas, size);
    }
  }

  /// Eased progress: 0→1→0 over the animation, with smooth ease in/out.
  double get _bend {
    // Convert linear 0→1 progress to 0→1→0 with sinusoidal easing
    return sin(progress * pi);
  }

  Paint get _limbPaint => Paint()
    ..color = Colors.white
    ..strokeWidth = 4.0
    ..strokeCap = StrokeCap.round
    ..style = PaintingStyle.stroke;

  Paint get _jointPaint => Paint()
    ..color = color
    ..style = PaintingStyle.fill;

  void _drawHead(Canvas canvas, Offset center, double radius) {
    canvas.drawCircle(center, radius, Paint()..color = Colors.white);
    canvas.drawCircle(
        center, radius, Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);
  }

  void _drawJoint(Canvas canvas, Offset pos) {
    canvas.drawCircle(pos, 3, _jointPaint);
  }

  // ──────────────────────── SQUAT ────────────────────────
  // Side view: figure stands, bends knees, lowers torso.
  void _drawSquat(Canvas canvas, Size size) {
    final t = _bend; // 0 = standing, 1 = full squat
    final cx = size.width * 0.5;
    final ground = size.height * 0.88;
    final headR = size.width * 0.045;

    // Foot position (stays on ground)
    final footY = ground;
    final footBackX = cx - size.width * 0.06;
    final footFrontX = cx + size.width * 0.06;

    // Knee bend angle: 0 (straight) to ~100 degrees
    final kneeAngle = t * 1.75; // radians

    // Thigh length and shin length proportional to figure
    final thighLen = size.height * 0.18;
    final shinLen = size.height * 0.18;

    // Shin is roughly vertical but tilts forward slightly in squat
    final shinAngle = -pi / 2 + t * 0.3; // slight forward lean of shin

    // Knee position (from foot, going up along shin)
    final kneeX = cx + shinLen * cos(shinAngle);
    final kneeY = footY + shinLen * sin(shinAngle);

    // Hip position (from knee, going up along thigh with knee bend)
    final thighAngle = shinAngle - pi + kneeAngle;
    final hipX = kneeX + thighLen * cos(thighAngle);
    final hipY = kneeY + thighLen * sin(thighAngle);

    // Torso: tilts forward during squat
    final torsoLen = size.height * 0.22;
    final torsoLean = t * 0.45; // forward lean in radians
    final shoulderX = hipX + torsoLen * sin(torsoLean);
    final shoulderY = hipY - torsoLen * cos(torsoLean);

    // Head
    final headX = shoulderX + (headR + 2) * sin(torsoLean);
    final headY = shoulderY - headR - 4;

    // Arms: extend forward for balance during squat
    final armLen = size.height * 0.14;
    final armAngle = -pi / 2 + t * 1.2; // arms go from down to forward
    final forearmLen = size.height * 0.12;

    final elbowX = shoulderX + armLen * cos(armAngle);
    final elbowY = shoulderY + armLen * sin(armAngle);
    // Forearms follow similar angle (arms mostly straight during squat balance)
    final handX = elbowX + forearmLen * cos(armAngle + t * 0.3);
    final handY = elbowY + forearmLen * sin(armAngle + t * 0.3);

    final paint = _limbPaint;

    // Ground line
    canvas.drawLine(
      Offset(size.width * 0.2, ground + 2),
      Offset(size.width * 0.8, ground + 2),
      Paint()
        ..color = Colors.white24
        ..strokeWidth = 1,
    );

    // Legs (draw both as one since side view)
    canvas.drawLine(Offset(cx, footY), Offset(kneeX, kneeY), paint);
    canvas.drawLine(Offset(kneeX, kneeY), Offset(hipX, hipY), paint);

    // Feet
    canvas.drawLine(
      Offset(footBackX, footY),
      Offset(footFrontX, footY),
      paint,
    );

    // Torso
    canvas.drawLine(Offset(hipX, hipY), Offset(shoulderX, shoulderY), paint);

    // Arms
    canvas.drawLine(Offset(shoulderX, shoulderY), Offset(elbowX, elbowY), paint);
    canvas.drawLine(Offset(elbowX, elbowY), Offset(handX, handY), paint);

    // Joints
    _drawJoint(canvas, Offset(kneeX, kneeY));
    _drawJoint(canvas, Offset(hipX, hipY));
    _drawJoint(canvas, Offset(shoulderX, shoulderY));
    _drawJoint(canvas, Offset(elbowX, elbowY));

    // Head
    _drawHead(canvas, Offset(headX, headY), headR);
  }

  // ──────────────────────── PUSH-UP ────────────────────────
  // Side view: body horizontal, arms push body up and down.
  void _drawPushup(Canvas canvas, Size size) {
    final t = _bend; // 0 = up position, 1 = down position
    final ground = size.height * 0.75;
    final headR = size.width * 0.035;

    // Feet stay fixed on the right side
    final toeX = size.width * 0.78;
    final toeY = ground;

    // Body length
    final bodyLen = size.width * 0.45;

    // In up position, arms are straight; in down position, arms are bent.
    // The body angle changes slightly (lower in down position)
    final armStraightLen = size.height * 0.18;
    final handY = ground; // hands stay on the ground

    // Hand position (left side)
    final handX = size.width * 0.25;

    // Shoulder height from ground depends on arm bend
    final shoulderHeight = armStraightLen * (1.0 - t * 0.55);

    // Body angle: from hand to toe, body is roughly a straight plank
    final shoulderX = handX;
    final shoulderY = handY - shoulderHeight;

    // Hip position along the body line
    final bodyAngle = atan2(toeY - shoulderY, toeX - shoulderX);
    final hipDist = bodyLen * 0.55;
    final hipX = shoulderX + hipDist * cos(bodyAngle);
    final hipY = shoulderY + hipDist * sin(bodyAngle);

    // Feet/ankle - near the toe
    final ankleX = toeX - size.width * 0.04;
    final ankleY = toeY;

    // Knee - midpoint between hip and ankle, slightly above body line for straight plank
    final kneeX = (hipX + ankleX) / 2;
    final kneeY = (hipY + ankleY) / 2 - size.height * 0.01;

    // Elbow - bent during down position
    final elbowBend = t * 0.9; // how much elbow bends
    final elbowX = handX + (shoulderX - handX) * 0.5;
    final elbowY = shoulderY + (handY - shoulderY) * 0.5 -
        elbowBend * size.height * 0.02;

    // Head - in front of shoulders along body line
    final headAngle = bodyAngle - pi; // opposite direction from body
    final neckX = shoulderX + headR * 0.5 * cos(headAngle);
    final neckY = shoulderY + headR * 0.5 * sin(headAngle);
    final headX = neckX - headR * 1.3;
    final headY = neckY - headR * 0.5;

    final paint = _limbPaint;

    // Ground line
    canvas.drawLine(
      Offset(size.width * 0.1, ground + 2),
      Offset(size.width * 0.9, ground + 2),
      Paint()
        ..color = Colors.white24
        ..strokeWidth = 1,
    );

    // Arms: hand → elbow → shoulder
    canvas.drawLine(Offset(handX, handY), Offset(elbowX, elbowY), paint);
    canvas.drawLine(Offset(elbowX, elbowY), Offset(shoulderX, shoulderY), paint);

    // Torso: shoulder → hip
    canvas.drawLine(Offset(shoulderX, shoulderY), Offset(hipX, hipY), paint);

    // Legs: hip → knee → ankle → toe
    canvas.drawLine(Offset(hipX, hipY), Offset(kneeX, kneeY), paint);
    canvas.drawLine(Offset(kneeX, kneeY), Offset(ankleX, ankleY), paint);
    canvas.drawLine(Offset(ankleX, ankleY), Offset(toeX, toeY), paint);

    // Joints
    _drawJoint(canvas, Offset(elbowX, elbowY));
    _drawJoint(canvas, Offset(shoulderX, shoulderY));
    _drawJoint(canvas, Offset(hipX, hipY));
    _drawJoint(canvas, Offset(kneeX, kneeY));
    _drawJoint(canvas, Offset(ankleX, ankleY));

    // Head
    _drawHead(canvas, Offset(headX, headY), headR);

    // Hands on ground indicator
    canvas.drawCircle(
      Offset(handX, handY),
      3,
      Paint()..color = color.withOpacity(0.7),
    );
  }

  // ──────────────────────── PULL-UP ────────────────────────
  // Front view: hanging from a bar, pulling up.
  void _drawPullup(Canvas canvas, Size size) {
    final t = _bend; // 0 = hanging, 1 = pulled up
    final cx = size.width * 0.5;
    final headR = size.width * 0.045;

    // Bar at top
    final barY = size.height * 0.15;
    final barWidth = size.width * 0.5;

    // Hands grip the bar
    final leftHandX = cx - size.width * 0.1;
    final rightHandX = cx + size.width * 0.1;
    final handY = barY;

    // Body rises during pull-up
    final pullUpDist = size.height * 0.25;
    final bodyDrop = pullUpDist * (1.0 - t);

    // Shoulder position
    final shoulderSpread = size.width * 0.09;
    final shoulderY = barY + size.height * 0.08 + bodyDrop;
    final leftShoulderX = cx - shoulderSpread;
    final rightShoulderX = cx + shoulderSpread;

    // Elbows
    final armBend = t; // 0 = straight, 1 = fully bent
    final elbowSpread = shoulderSpread + size.width * 0.05 * (1 - armBend);
    final elbowY = handY + (shoulderY - handY) * 0.5 +
        (1 - armBend) * size.height * 0.03;
    final leftElbowX = cx - elbowSpread;
    final rightElbowX = cx + elbowSpread;

    // Hip
    final hipY = shoulderY + size.height * 0.2;
    final hipSpread = size.width * 0.04;

    // Knees - slight bend when pulling up
    final kneeBend = t * 0.3;
    final kneeY = hipY + size.height * 0.16;
    final kneeSpread = hipSpread + size.width * 0.01;
    final kneeBackShift = kneeBend * size.width * 0.04;

    // Feet
    final footY = kneeY + size.height * 0.15;
    final footSpread = kneeSpread - size.width * 0.005;

    final paint = _limbPaint;

    // Bar
    canvas.drawLine(
      Offset(cx - barWidth / 2, barY),
      Offset(cx + barWidth / 2, barY),
      Paint()
        ..color = Colors.white54
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round,
    );

    // Bar supports
    final supportPaint = Paint()
      ..color = Colors.white30
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(cx - barWidth / 2, barY),
      Offset(cx - barWidth / 2, barY - size.height * 0.06),
      supportPaint,
    );
    canvas.drawLine(
      Offset(cx + barWidth / 2, barY),
      Offset(cx + barWidth / 2, barY - size.height * 0.06),
      supportPaint,
    );

    // Left arm: hand → elbow → shoulder
    canvas.drawLine(Offset(leftHandX, handY), Offset(leftElbowX, elbowY), paint);
    canvas.drawLine(
        Offset(leftElbowX, elbowY), Offset(leftShoulderX, shoulderY), paint);

    // Right arm: hand → elbow → shoulder
    canvas.drawLine(
        Offset(rightHandX, handY), Offset(rightElbowX, elbowY), paint);
    canvas.drawLine(
        Offset(rightElbowX, elbowY), Offset(rightShoulderX, shoulderY), paint);

    // Torso (left + right side to show width)
    canvas.drawLine(
        Offset(leftShoulderX, shoulderY), Offset(cx - hipSpread, hipY), paint);
    canvas.drawLine(
        Offset(rightShoulderX, shoulderY), Offset(cx + hipSpread, hipY), paint);
    // Shoulder line
    canvas.drawLine(
        Offset(leftShoulderX, shoulderY), Offset(rightShoulderX, shoulderY),
        paint);
    // Hip line
    canvas.drawLine(
        Offset(cx - hipSpread, hipY), Offset(cx + hipSpread, hipY), paint);

    // Left leg: hip → knee → foot
    canvas.drawLine(
        Offset(cx - hipSpread, hipY),
        Offset(cx - kneeSpread - kneeBackShift, kneeY),
        paint);
    canvas.drawLine(
        Offset(cx - kneeSpread - kneeBackShift, kneeY),
        Offset(cx - footSpread, footY),
        paint);

    // Right leg: hip → knee → foot
    canvas.drawLine(
        Offset(cx + hipSpread, hipY),
        Offset(cx + kneeSpread - kneeBackShift, kneeY),
        paint);
    canvas.drawLine(
        Offset(cx + kneeSpread - kneeBackShift, kneeY),
        Offset(cx + footSpread, footY),
        paint);

    // Joints
    _drawJoint(canvas, Offset(leftElbowX, elbowY));
    _drawJoint(canvas, Offset(rightElbowX, elbowY));
    _drawJoint(canvas, Offset(leftShoulderX, shoulderY));
    _drawJoint(canvas, Offset(rightShoulderX, shoulderY));
    _drawJoint(canvas, Offset(cx - hipSpread, hipY));
    _drawJoint(canvas, Offset(cx + hipSpread, hipY));
    _drawJoint(canvas, Offset(cx - kneeSpread - kneeBackShift, kneeY));
    _drawJoint(canvas, Offset(cx + kneeSpread - kneeBackShift, kneeY));

    // Hands gripping bar
    canvas.drawCircle(Offset(leftHandX, handY), 4, _jointPaint);
    canvas.drawCircle(Offset(rightHandX, handY), 4, _jointPaint);

    // Head
    final headY = shoulderY - headR - 4;
    _drawHead(canvas, Offset(cx, headY), headR);
  }

  @override
  bool shouldRepaint(covariant _ExercisePainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.exerciseType != exerciseType ||
      oldDelegate.color != color;
}
