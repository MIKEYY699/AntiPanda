import 'package:flutter/material.dart';

import '../../../core/widgets/app_image.dart';

/// Grey shapes in the same places as the real Home content.
class HomeSkeleton extends StatelessWidget {
  const HomeSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    Widget box(double width, double height, [double radius = 8]) => SizedBox(
      width: width,
      height: height,
      child: PulseBox(borderRadius: BorderRadius.circular(radius)),
    );

    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
      children: [
        box(double.infinity, 50, 14),
        const SizedBox(height: 24),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const NeverScrollableScrollPhysics(),
          child: Row(
            children: [
              for (var i = 0; i < 6; i++) ...[
                box(60, 60, 30),
                const SizedBox(width: 20),
              ],
            ],
          ),
        ),
        const SizedBox(height: 40),
        box(double.infinity, 132, 16),
        const SizedBox(height: 32),
        Align(alignment: Alignment.centerLeft, child: box(120, 20)),
        const SizedBox(height: 16),
        for (var i = 0; i < 4; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Row(
              children: [
                box(76, 76, 14),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      box(double.infinity, 16),
                      const SizedBox(height: 10),
                      box(120, 12),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
