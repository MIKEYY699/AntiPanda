import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/app_sheet_scaffold.dart';
import '../../../core/widgets/quantity_stepper.dart';
import '../../../data/models/cart_models.dart';
import '../../../data/models/menu_models.dart';
import '../../../core/widgets/motion.dart';

/// Bottom sheet used to pick required options and quantity for a menu item.
class CustomizeSheet extends StatefulWidget {
  const CustomizeSheet({super.key, required this.item});

  final MenuItemModel item;

  @override
  State<CustomizeSheet> createState() => _CustomizeSheetState();
}

class _CustomizeSheetState extends State<CustomizeSheet> {
  final Map<String, Set<String>> _selected = {};
  final TextEditingController _instructionsController = TextEditingController();
  int _quantity = 1;
  String? _error;

  @override
  void initState() {
    super.initState();
    for (final group in widget.item.modifiers) {
      _selected[group.id] = <String>{};
      if (group.required &&
          !group.multiple &&
          group.options.isNotEmpty &&
          widget.item.modifiers.isNotEmpty) {
        _selected[group.id]!.add(group.options.first.id);
      }
    }
  }

  @override
  void dispose() {
    _instructionsController.dispose();
    super.dispose();
  }

  List<CartModifier> get _selectedModifiers {
    final result = <CartModifier>[];
    for (final group in widget.item.modifiers) {
      final ids = _selected[group.id] ?? <String>{};
      for (final option in group.options) {
        if (ids.contains(option.id)) {
          result.add(
            CartModifier(
              groupLabel: group.label,
              id: option.id,
              optionLabel: option.label,
              price: option.price,
            ),
          );
        }
      }
    }
    return result;
  }

  int get _extra =>
      _selectedModifiers.fold(0, (sum, modifier) => sum + modifier.price);

  int get _unitPrice => widget.item.effectivePrice + _extra;

  int get _total => _unitPrice * _quantity;
  int get _maxQuantity {
    final stockLeft = widget.item.stockLeft;
    if (widget.item.isLow && stockLeft != null) {
      return stockLeft.clamp(1, 10).toInt();
    }
    return 10;
  }

  void _toggle(ModifierGroup group, ModifierOption option) {
    final ids = _selected.putIfAbsent(group.id, () => <String>{});
    if (group.multiple) {
      if (!ids.remove(option.id)) ids.add(option.id);
    } else if (ids.contains(option.id)) {
      if (!group.required) ids.remove(option.id);
    } else {
      ids
        ..clear()
        ..add(option.id);
    }
    setState(() => _error = null);
  }

  void _addToCart() {
    for (final group in widget.item.modifiers) {
      if (group.options.isEmpty) continue;
      if (group.required && (_selected[group.id]?.isEmpty ?? true)) {
        setState(() => _error = 'Choose an option for ${group.label}.');
        return;
      }
    }

    Navigator.of(context).pop(
      CustomizeResult(
        modifiers: _selectedModifiers,
        quantity: _quantity,
        instructions: _instructionsController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppSheetScaffold(
      header: _header(context),
      showHeaderDivider: true,
      bodyPadding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      footer: _footer(),
      maxHeightFactor: 0.9,
      keyboardAware: true,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final group in widget.item.modifiers) ...[
            _GroupHeader(group: group),
            const SizedBox(height: 8),
            for (final option in group.options) ...[
              _OptionTile(
                option: option,
                selected: _selected[group.id]?.contains(option.id) ?? false,
                multiple: group.multiple,
                onTap: () => _toggle(group, option),
              ),
              const SizedBox(height: 7),
            ],
            const SizedBox(height: 13),
          ],
          if (widget.item.isLow && widget.item.stockLeft != null) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.warningSoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Only ${widget.item.stockLeft} left today.',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: AppColors.foreground,
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          _instructionsField(),
          const SizedBox(height: 4),
        ],
      ),
    );
  }

  Widget _header(BuildContext context) {
    final item = widget.item;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 10, 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppImage(
            url: item.image,
            alt: item.alt,
            width: 58,
            height: 58,
            borderRadius: BorderRadius.circular(15),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: TextStyle(
                    fontSize: 17,
                    height: 1.22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                    color: AppColors.foreground,
                  ),
                ),
                if (item.description.trim().isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    item.description,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      height: 1.4,
                      fontWeight: FontWeight.w500,
                      color: AppColors.mutedForeground,
                    ),
                  ),
                ],
                const SizedBox(height: 5),
                Row(
                  children: [
                    Text(
                      money(item.effectivePrice),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                    if (item.hasPromo) ...[
                      const SizedBox(width: 6),
                      Text(
                        money(item.price),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.mutedForeground,
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            tooltip: 'Close',
            icon: const Icon(Icons.close_rounded),
          ),
        ],
      ),
    );
  }

  Widget _instructionsField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Special instructions',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.foreground,
                ),
              ),
            ),
            Text(
              'Optional',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: AppColors.mutedForeground,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _instructionsController,
          minLines: 1,
          maxLines: 2,
          maxLength: 140,
          textCapitalization: TextCapitalization.sentences,
          style: const TextStyle(
            fontSize: 13,
            height: 1.4,
            fontWeight: FontWeight.w600,
          ),
          decoration: const InputDecoration(
            hintText: 'Allergies, sauce on the side, extra napkins…',
            counterText: '',
          ),
        ),
      ],
    );
  }

  Widget _footer() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      decoration: BoxDecoration(
        color: AppColors.card,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_error != null) ...[
            Row(
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  size: 16,
                  color: AppColors.destructive,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _error!,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.destructive,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
          Row(
            children: [
              QuantityStepper(
                value: _quantity,
                max: _maxQuantity,
                onChanged: (value) => setState(() => _quantity = value),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'Total',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.mutedForeground,
                      ),
                    ),
                    LiveText(
                      money(_total),
                      style: TextStyle(
                        fontSize: 18,
                        height: 1.15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.foreground,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _addToCart,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.shopping_bag_outlined,
                    size: 18,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: LiveText(
                      _quantity == 1
                          ? 'Add to cart · ${money(_total)}'
                          : 'Add $_quantity to cart · ${money(_total)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GroupHeader extends StatelessWidget {
  const _GroupHeader({required this.group});

  final ModifierGroup group;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            group.label,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: AppColors.foreground,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (group.required)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'Required',
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.1,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              )
            else
              Text(
                'Optional',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: AppColors.mutedForeground,
                ),
              ),
            const SizedBox(height: 2),
            Text(
              group.multiple ? 'Choose any' : 'Choose one',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.mutedForeground,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.option,
    required this.selected,
    required this.multiple,
    required this.onTap,
  });

  final ModifierOption option;
  final bool selected;
  final bool multiple;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final icon = selected
        ? (multiple
              ? Icons.check_box_rounded
              : Icons.radio_button_checked_rounded)
        : (multiple
              ? Icons.check_box_outline_blank_rounded
              : Icons.radio_button_off_rounded);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            color: selected ? AppColors.primarySoft : AppColors.card,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
              width: selected ? 1.4 : 1,
            ),
          ),
          child: Row(
            children: [
              Pop(
                child: Icon(
                  icon,
                  key: ValueKey(selected),
                  size: 19,
                  color: selected
                      ? AppColors.primary
                      : AppColors.mutedForeground,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  option.label,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.25,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    color: AppColors.foreground,
                  ),
                ),
              ),
              if (option.price != 0) ...[
                const SizedBox(width: 8),
                Text(
                  option.price > 0
                      ? '+ ${money(option.price)}'
                      : '- ${money(option.price.abs())}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
