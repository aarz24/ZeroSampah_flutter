import 'package:flutter/material.dart';

/// Constrains feed and form width without limiting text scaling or content height.
class ResponsiveContentShell extends StatelessWidget {
  const ResponsiveContentShell({
    super.key,
    required this.child,
    this.maxWidth = 680,
  });
  final Widget child;
  final double maxWidth;
  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: child,
    ),
  );
}
