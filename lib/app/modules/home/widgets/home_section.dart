import 'package:flutter/material.dart';

/// One titled block on Home. Every block uses this, so spacing, titles and
/// links always match.
class HomeSection extends StatelessWidget {
  const HomeSection({
    super.key,
    required this.title,
    required this.child,
    this.onSeeAll,
  });

  final String title;
  final Widget child;
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 16, right: 6),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        title,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                  ),
                  if (onSeeAll != null)
                    TextButton(
                      onPressed: onSeeAll,
                      child: Text(
                        'See all',
                        semanticsLabel: 'See all ${title.toLowerCase()}',
                      ),
                    ),
                ],
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

/// A sideways row that grows with its cards, so large text is never cut off.
class HomeRow extends StatelessWidget {
  const HomeRow({
    super.key,
    required this.children,
    this.gap = 12,
    this.edge = 16,
  });

  final List<Widget> children;
  final double gap;
  final double edge;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none, // keeps the shadows whole
      padding: EdgeInsets.symmetric(horizontal: edge),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (index, child) in children.indexed) ...[
            if (index > 0) SizedBox(width: gap),
            child,
          ],
        ],
      ),
    );
  }
}
