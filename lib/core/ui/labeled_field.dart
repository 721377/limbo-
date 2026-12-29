import 'package:flutter/material.dart';

import 'context_extensions.dart';

/// A form field with its name above it.
class LabeledField extends StatelessWidget {
  const LabeledField({super.key, required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ExcludeSemantics(child: Text(label, style: context.texts.bodySmall)),
          const SizedBox(height: 5),
          Semantics(label: label, child: child),
        ],
      ),
    );
  }
}
