import 'package:flutter/material.dart';

import '../../../core/widgets/app_image.dart';
import 'restaurant_collection.dart';

class HomeSkeleton extends StatelessWidget {
  const HomeSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const PulseBox(
            width: 120,
            height: 10,
            borderRadius: BorderRadius.all(Radius.circular(4)),
          ),
          const SizedBox(height: 10),
          const PulseBox(
            width: 280,
            height: 30,
            borderRadius: BorderRadius.all(Radius.circular(8)),
          ),
          const SizedBox(height: 12),
          const PulseBox(
            width: 220,
            height: 12,
            borderRadius: BorderRadius.all(Radius.circular(4)),
          ),
          const SizedBox(height: 16),
          const PulseBox(
            height: 50,
            borderRadius: BorderRadius.all(Radius.circular(16)),
          ),
          const SizedBox(height: 12),
          Row(
            children: const [
              PulseBox(
                width: 100,
                height: 22,
                borderRadius: BorderRadius.all(Radius.circular(999)),
              ),
              SizedBox(width: 8),
              PulseBox(
                width: 88,
                height: 22,
                borderRadius: BorderRadius.all(Radius.circular(999)),
              ),
              SizedBox(width: 8),
              PulseBox(
                width: 80,
                height: 22,
                borderRadius: BorderRadius.all(Radius.circular(999)),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            children: const [
              PulseBox(
                width: 140,
                height: 16,
                borderRadius: BorderRadius.all(Radius.circular(5)),
              ),
              Spacer(),
              PulseBox(
                width: 54,
                height: 12,
                borderRadius: BorderRadius.all(Radius.circular(4)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 204,
            child: Row(
              children: const [
                Expanded(
                  flex: 3,
                  child: PulseBox(
                    borderRadius: BorderRadius.all(Radius.circular(22)),
                  ),
                ),
                SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: PulseBox(
                    borderRadius: BorderRadius.all(Radius.circular(20)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const PulseBox(
            width: 160,
            height: 16,
            borderRadius: BorderRadius.all(Radius.circular(5)),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const NeverScrollableScrollPhysics(),
            child: Row(
              children: const [
                PulseBox(
                  width: 96,
                  height: 38,
                  borderRadius: BorderRadius.all(Radius.circular(999)),
                ),
                SizedBox(width: 8),
                PulseBox(
                  width: 112,
                  height: 38,
                  borderRadius: BorderRadius.all(Radius.circular(999)),
                ),
                SizedBox(width: 8),
                PulseBox(
                  width: 84,
                  height: 38,
                  borderRadius: BorderRadius.all(Radius.circular(999)),
                ),
                SizedBox(width: 8),
                PulseBox(
                  width: 104,
                  height: 38,
                  borderRadius: BorderRadius.all(Radius.circular(999)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const RestaurantListSkeleton(),
        ],
      ),
    );
  }
}
