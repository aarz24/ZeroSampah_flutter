import 'package:flutter/material.dart';
import 'responsive_content_shell.dart';

/// Scrollable forms remain usable on small displays and with large text.
class PageLayout extends StatelessWidget {
  const PageLayout({super.key, required this.children, this.maxWidth = 680});
  final List<Widget> children;
  final double maxWidth;
  @override
  Widget build(BuildContext context) => SafeArea(
    child: ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: children.length,
      itemBuilder: (context, index) => ResponsiveContentShell(
        maxWidth: maxWidth,
        child: SizedBox(width: double.infinity, child: children[index]),
      ),
    ),
  );
}

String formatRupiah(num value) =>
    'Rp${value.round().toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')}';

class InfoCard extends StatelessWidget {
  const InfoCard({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(padding: const EdgeInsets.all(16), child: child),
  );
}
