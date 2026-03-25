import 'package:flutter/material.dart';

enum ExerciseType {
  squats(
    label: 'Dřepy',
    subtitle: 'Squats',
    icon: Icons.accessibility_new,
    color: Color(0xFF4CAF50),
    dominantAxis: Axis3D.z,
    description: 'Strong vertical acceleration pattern.\nPhone in pocket, stand up and squat down.',
  ),
  pushups(
    label: 'Kliky',
    subtitle: 'Push-ups',
    icon: Icons.fitness_center,
    color: Color(0xFF2196F3),
    dominantAxis: Axis3D.x,
    description: 'Forward/back tilt with vertical component.\nPhone in pocket, do push-ups on the ground.',
  ),
  pullups(
    label: 'Shyby',
    subtitle: 'Pull-ups',
    icon: Icons.straight,
    color: Color(0xFFFF9800),
    dominantAxis: Axis3D.z,
    description: 'Vertical motion with inverted phone position.\nPhone in pocket, hang and pull up.',
  );

  const ExerciseType({
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.dominantAxis,
    required this.description,
  });

  final String label;
  final String subtitle;
  final IconData icon;
  final Color color;
  final Axis3D dominantAxis;
  final String description;
}

enum Axis3D { x, y, z }
