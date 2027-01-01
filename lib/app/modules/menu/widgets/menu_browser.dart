import 'package:flutter/material.dart' hide MenuController;
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_search_field.dart';
import '../../../core/widgets/choice_pill.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../data/models/menu_models.dart';
import '../controllers/menu_controller.dart';
import 'menu_item_tile.dart';
import '../../../core/widgets/motion.dart';

/// Search, category pills and the grouped menu list, as a sliver: only the
/// dishes near the screen are built, and only their photos load.
class MenuBrowser extends StatelessWidget {
  const MenuBrowser({super.key, required this.controller});

  final MenuController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final selectedCategory = controller.selectedCategory.value;
      final query = controller.activeQuery;
      final isFiltered =
          selectedCategory != 'all' ||
          query.isNotEmpty ||
          controller.vegetarianOnly.value;
      final visible = controller.visibleItems;

      final head = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: AppSearchField(
              controller: controller.searchController,
              hint: controller.searchHint,
              onChanged: controller.setSearch,
            ),
          ),
          if (controller.hasVegetarianItems) ...[
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ChoicePill(
                label: 'Vegetarian only',
                leading: const Icon(Icons.eco_rounded),
                selected: controller.vegetarianOnly.value,
                onTap: controller.toggleVegetarianOnly,
              ),
            ),
          ],
          const SizedBox(height: 12),
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: controller.categories.length + 1,
              separatorBuilder: (_, _) => const SizedBox(width: 7),
              itemBuilder: (context, index) {
                if (index == 0) {
                  return ChoicePill(
                    label: 'All',
                    selected: selectedCategory == 'all',
                    trailing: Text('${controller.allItems.length}'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    onTap: () => controller.selectCategory('all'),
                  );
                }

                final category = controller.categories[index - 1];
                return ChoicePill(
                  label: category.label,
                  selected: selectedCategory == category.id,
                  trailing: Text('${_itemsFor(category.id).length}'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  onTap: () => controller.selectCategory(category.id),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
        ],
      );

      Widget dish(MenuItemModel item) => Padding(
        key: ValueKey('dish-${item.id}'),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: MenuItemTile(item: item, controller: controller),
      );
      final parts = <Widget>[
        if (visible.isEmpty)
          Padding(
            key: const ValueKey('empty'),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: EmptyState(
              icon: Icons.search_off_rounded,
              title: 'Nothing matches yet',
              message: query.isNotEmpty
                  ? 'No dishes match "$query" in this menu. Try another word or browse a category.'
                  : 'This category has no available dishes right now.',
              actionLabel: 'Clear filters',
              onAction: () {
                controller.clearSearch();
                controller.selectCategory('all');
              },
            ),
          )
        else if (isFiltered) ...[
          _ListHeading(
            key: const ValueKey('results'),
            title: query.isNotEmpty
                ? 'Results for "$query"'
                : controller.selectedCategoryLabel,
            count: visible.length,
          ),
          for (final item in visible) dish(item),
        ] else
          for (final category in controller.categories)
            if (_itemsFor(category.id) case final items
                when items.isNotEmpty) ...[
              _ListHeading(
                key: ValueKey('heading-${category.id}'),
                title: category.label,
                count: items.length,
              ),
              for (final item in items) dish(item),
              SizedBox(key: ValueKey('gap-${category.id}'), height: 6),
            ],
      ];

      return SliverMainAxisGroup(
        slivers: [
          SliverToBoxAdapter(child: Reveal(index: 2, child: head)),
          // Another category fades in; typing in the search does not.
          RevealScope(
            key: ValueKey(
              '$selectedCategory-${controller.vegetarianOnly.value}',
            ),
            child: SliverList.builder(
              itemCount: parts.length,
              itemBuilder: (context, index) => Reveal(
                key: parts[index].key,
                id: parts[index].key,
                index: index + 3,
                child: parts[index],
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 4)),
        ],
      );
    });
  }

  /// In-stock dishes first, with sold-out items kept at the end of a section.
  List<MenuItemModel> _itemsFor(String categoryId) {
    final items = controller.itemsForCategory(categoryId);
    return [
      ...items.where((item) => !item.isOut),
      ...items.where((item) => item.isOut),
    ];
  }
}

class _ListHeading extends StatelessWidget {
  const _ListHeading({super.key, required this.title, required this.count});

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 17,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 15,
                height: 1.2,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.2,
                color: AppColors.foreground,
              ),
            ),
          ),
          Text(
            plural(count, 'item'),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.mutedForeground,
            ),
          ),
        ],
      ),
    );
  }
}
