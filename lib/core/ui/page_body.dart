import 'package:flutter/material.dart';

/// A scrolling page column with a comfortable reading width.
class PageBody extends StatelessWidget {
  const PageBody({
    super.key,
    required this.children,
    this.maxWidth = defaultWidth,
  });

  final List<Widget> children;
  final double maxWidth;

  /// Space inside rows, so that row content lines up with titles and text.
  static const inset = 8.0;
  static const defaultWidth = 680.0;

  static double sidePadding(BuildContext context) =>
      _isCompact(context) ? 12 : 32;

  static bool _isCompact(BuildContext context) =>
      MediaQuery.sizeOf(context).width < 720;

  @override
  Widget build(BuildContext context) {
    final compact = _isCompact(context);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        sidePadding(context),
        compact ? 24 : 56,
        sidePadding(context),
        compact ? 32 : 64,
      ),
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ),
    );
  }
}

/// The serif title that opens a page.
class PageTitle extends StatelessWidget {
  const PageTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: PageBody.inset),
    child: Semantics(
      header: true,
      child: Text(text, style: Theme.of(context).textTheme.headlineMedium),
    ),
  );
}

/// Quiet text in line with the rows, such as the hint of an empty list.
class PageNote extends StatelessWidget {
  const PageNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: PageBody.inset,
      vertical: 6,
    ),
    child: Text(text, style: Theme.of(context).textTheme.bodySmall),
  );
}
