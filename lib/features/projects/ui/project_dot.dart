import 'package:flutter/material.dart';

/// A project's color. Projects in limbo have a [hollow] dot.
class ProjectDot extends StatelessWidget {
  const ProjectDot({
    super.key,
    required this.color,
    this.size = 9,
    this.hollow = false,
  });

  final int color;
  final double size;
  final bool hollow;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: hollow ? null : Color(color),
      border: hollow ? Border.all(color: Color(color), width: 1.5) : null,
    ),
  );
}
