import 'package:flutter/material.dart';

import 'context_extensions.dart';

/// A clickable area with the quiet hover and selection color of the app.
class HoverSurface extends StatelessWidget {
  const HoverSurface({
    super.key,
    required this.onTap,
    required this.child,
    this.selected = false,
    this.padding = EdgeInsets.zero,
    this.radius = 8,
  });

  final VoidCallback onTap;
  final Widget child;
  final bool selected;
  final EdgeInsets padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final shape = BorderRadius.circular(radius);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? colors.surfaceContainerHighest : Colors.transparent,
        borderRadius: shape,
        child: InkWell(
          borderRadius: shape,
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}
