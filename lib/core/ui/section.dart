import 'package:flutter/material.dart';

import 'context_extensions.dart';
import 'hover_surface.dart';
import 'page_body.dart';

/// A titled group. With [collapsible] the title shows and hides the content.
class Section extends StatefulWidget {
  const Section({
    super.key,
    required this.title,
    required this.children,
    this.trailing,
    this.hint,
    this.collapsible = false,
    this.initiallyOpen = true,
  });

  final String title;
  final String? trailing;
  final String? hint;
  final bool collapsible;
  final bool initiallyOpen;
  final List<Widget> children;

  @override
  State<Section> createState() => _SectionState();
}

class _SectionState extends State<Section> {
  late bool _open = !widget.collapsible || widget.initiallyOpen;

  @override
  Widget build(BuildContext context) {
    const padding = EdgeInsets.symmetric(
      horizontal: PageBody.inset,
      vertical: 4,
    );
    final title = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(widget.title, style: context.texts.titleSmall),
        if (widget.trailing case final trailing?) ...[
          const SizedBox(width: 8),
          Text(trailing, style: context.texts.bodySmall),
        ],
        if (widget.collapsible) ...[
          const SizedBox(width: 4),
          Icon(_open ? Icons.expand_less : Icons.expand_more, size: 16),
        ],
      ],
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: widget.collapsible
                ? HoverSurface(
                    padding: padding,
                    onTap: () => setState(() => _open = !_open),
                    child: title,
                  )
                : Padding(padding: padding, child: title),
          ),
          const SizedBox(height: 4),
          if (widget.hint case final hint? when _open) ...[
            PageNote(hint),
            const SizedBox(height: 6),
          ],
          if (_open) ...widget.children,
        ],
      ),
    );
  }
}
