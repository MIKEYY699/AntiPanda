import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/choice_pill.dart';
import '../controllers/home_controller.dart';

/// The cuisine filter in Browse.
class CategoryStrip extends StatelessWidget {
  const CategoryStrip({super.key, required this.controller});

  final HomeController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final active = controller.activeCategory.value;
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            for (final (index, category) in controller.categories.indexed) ...[
              if (index > 0) const SizedBox(width: 8),
              _ScrolledIntoView(
                key: ValueKey(category.id),
                active: active == category.id,
                child: ChoicePill(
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
                  selected: active == category.id,
                  onTap: () => controller.selectCategory(category.id),
                ),
              ),
            ],
          ],
        ),
      );
    });
  }
}

/// Slides the row so the chosen cuisine is visible, for example after it was
/// picked on Home.
class _ScrolledIntoView extends StatefulWidget {
  const _ScrolledIntoView({
    super.key,
    required this.active,
    required this.child,
  });

  final bool active;
  final Widget child;

  @override
  State<_ScrolledIntoView> createState() => _ScrolledIntoViewState();
}

class _ScrolledIntoViewState extends State<_ScrolledIntoView> {
  @override
  void initState() {
    super.initState();
    if (widget.active) _show();
  }

  @override
  void didUpdateWidget(_ScrolledIntoView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) _show();
  }

  void _show() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final box = context.findRenderObject();
      if (box == null) return;
      // Only this row moves, not the page around it.
      Scrollable.of(context).position.ensureVisible(
        box,
        alignment: 0.5,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
