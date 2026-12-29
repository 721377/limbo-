import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'context_extensions.dart';

/// Shows [builder] once there is data. Local data loads in a moment, so there
/// is no spinner.
class AsyncView<T> extends StatelessWidget {
  const AsyncView({super.key, required this.value, required this.builder});

  final AsyncValue<T> value;
  final Widget Function(T data) builder;

  @override
  Widget build(BuildContext context) {
    if (value.hasValue) return builder(value.requireValue);
    if (value.hasError) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: SelectableText(context.l10n.loadError('${value.error}')),
        ),
      );
    }
    return const SizedBox.shrink();
  }
}
