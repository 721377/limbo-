import 'package:flutter/material.dart';

/// The round checkbox of a task, in the color of its project.
class CheckCircle extends StatefulWidget {
  const CheckCircle({
    super.key,
    required this.done,
    required this.color,
    required this.tooltip,
    required this.onTap,
  });

  final bool done;
  final Color color;
  final String tooltip;
  final VoidCallback onTap;

  @override
  State<CheckCircle> createState() => _CheckCircleState();
}

class _CheckCircleState extends State<CheckCircle> {
  bool _hovered = false;

  double get _fill {
    if (widget.done) return 1;
    return _hovered ? 0.18 : 0;
  }

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: widget.tooltip,
      child: Semantics(
        checked: widget.done,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onTap,
            // The space around the circle is clickable too.
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 120),
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.color.withValues(alpha: _fill),
                  border: Border.all(color: widget.color, width: 1.5),
                ),
                child: widget.done || _hovered
                    ? Icon(
                        Icons.check_rounded,
                        size: 13,
                        color: widget.done
                            ? Theme.of(context).colorScheme.surface
                            : widget.color,
                      )
                    : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
