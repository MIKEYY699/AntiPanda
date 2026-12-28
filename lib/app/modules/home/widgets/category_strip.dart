import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/choice_pill.dart';
import '../../../core/widgets/section_header.dart';
import '../controllers/home_controller.dart';

class CategoryStrip extends StatelessWidget {
  const CategoryStrip({
    super.key,
    required this.controller,
    this.showHeader = true,
  });

  final HomeController controller;
  final bool showHeader;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final categories = controller.categories;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showHeader)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: const SectionHeader(
                title: 'Browse by craving',
                subtitle: 'Pick a cuisine to filter restaurants',
              ),
            ),
          if (showHeader) const SizedBox(height: 12),
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: categories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final category = categories[index];
                return ChoicePill(
                  label: category.label,
                  leading: ClipOval(
                    child: AppImage(
                      url: category.imageUrl,
                      width: 22,
                      height: 22,
                      borderRadius: BorderRadius.zero,
                    ),
                  ),
                  trailing: Text('${category.count}'),
                  selected: controller.activeCategory.value == category.id,
                  onTap: () => controller.selectCategory(category.id),
                );
              },
            ),
          ),
        ],
      );
    });
  }
}
