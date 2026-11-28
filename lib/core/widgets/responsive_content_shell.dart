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
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    heightFactor: 1,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: SizedBox(width: double.infinity, child: child),
    ),
  );
}
