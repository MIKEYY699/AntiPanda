import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Common chrome for DirectBite bottom sheets: rounded surface, drag handle,
/// header, scrollable body and optional fixed footer.
class AppSheetScaffold extends StatelessWidget {
  const AppSheetScaffold({
    super.key,
    required this.body,
    this.header,
    this.title,
    this.subtitle,
    this.onClose,
    this.headerPadding = const EdgeInsets.fromLTRB(20, 16, 12, 8),
    this.bodyPadding = const EdgeInsets.fromLTRB(20, 4, 20, 20),
    this.footer,
    this.maxHeightFactor = 0.84,
    this.keyboardAware = false,
    this.keyboardDismissBehavior = ScrollViewKeyboardDismissBehavior.manual,
    this.showHandle = true,
    this.showHeaderDivider = false,
  });

  final Widget body;
  final Widget? header;
  final String? title;
  final String? subtitle;
  final VoidCallback? onClose;
  final EdgeInsetsGeometry headerPadding;
  final EdgeInsetsGeometry bodyPadding;
  final Widget? footer;
  final double maxHeightFactor;
  final bool keyboardAware;
  final ScrollViewKeyboardDismissBehavior keyboardDismissBehavior;
  final bool showHandle;
  final bool showHeaderDivider;

  @override
  Widget build(BuildContext context) {
    final bottomInset = keyboardAware
        ? MediaQuery.viewInsetsOf(context).bottom
        : 0.0;
    final availableHeight = MediaQuery.sizeOf(context).height - bottomInset;

    return AnimatedPadding(
      duration: keyboardAware
          ? const Duration(milliseconds: 150)
          : Duration.zero,
      curve: Curves.easeOut,
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: availableHeight * maxHeightFactor,
        ),
        decoration: const BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showHandle) ...[
                const SizedBox(height: 10),
                const _SheetHandle(),
              ],
              if (header != null)
                header!
              else if (title != null)
                _DefaultSheetHeader(
                  title: title!,
                  subtitle: subtitle,
                  onClose: onClose,
                  padding: headerPadding,
                ),
              if (showHeaderDivider) const Divider(height: 1),
              Flexible(
                child: SingleChildScrollView(
                  keyboardDismissBehavior: keyboardDismissBehavior,
                  padding: bodyPadding,
                  child: body,
                ),
              ),
              ?footer,
            ],
          ),
        ),
      ),
    );
  }
}

class _SheetHandle extends StatelessWidget {
  const _SheetHandle();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 4,
      decoration: BoxDecoration(
        color: AppColors.border,
        borderRadius: BorderRadius.circular(999),
      ),
    );
  }
}

class _DefaultSheetHeader extends StatelessWidget {
  const _DefaultSheetHeader({
    required this.title,
    required this.subtitle,
    required this.onClose,
    required this.padding,
  });

  final String title;
  final String? subtitle;
  final VoidCallback? onClose;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.headlineSmall),
                if (subtitle != null && subtitle!.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    subtitle!,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: AppColors.mutedForeground),
                  ),
                ],
              ],
            ),
          ),
          if (onClose != null)
            IconButton(
              onPressed: onClose,
              tooltip: 'Close',
              icon: const Icon(Icons.close_rounded),
            ),
        ],
      ),
    );
  }
}
