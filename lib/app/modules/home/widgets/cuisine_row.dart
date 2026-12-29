import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_text.dart';
import '../../../core/widgets/app_image.dart';
import '../controllers/home_controller.dart';
import 'home_section.dart';

/// Cuisine shortcuts. Each opens Browse showing only that cuisine.
class CuisineRow extends StatelessWidget {
  const CuisineRow({super.key, required this.controller});

  final HomeController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final cuisines = controller.homeCuisines;
      if (cuisines.isEmpty) return const SizedBox.shrink();
      return HomeRow(
        gap: 4,
        // The pictures are 8 narrower than their tap area on each side.
        edge: 8,
        children: [
          for (final cuisine in cuisines)
            InkWell(
              onTap: () => controller.browseCuisine(cuisine.id),
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                width: 76,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    children: [
                      AppImage(
                        url: cuisine.imageUrl,
                        width: 60,
                        height: 60,
                        borderRadius: BorderRadius.circular(30),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        cuisine.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: AppText.name.copyWith(fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      );
    });
  }
}
