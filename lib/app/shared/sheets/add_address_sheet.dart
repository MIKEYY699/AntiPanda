import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/app_feedback.dart';
import '../../core/widgets/address_icon.dart';
import '../../core/widgets/app_sheet_scaffold.dart';
import '../../core/widgets/choice_pill.dart';
import '../../data/repositories/demo_repository.dart';
import '../../data/models/address.dart';
import '../../services/app_state_service.dart';

class AddAddressSheet extends StatefulWidget {
  const AddAddressSheet({super.key, this.address});

  final AddressModel? address;

  @override
  State<AddAddressSheet> createState() => _AddAddressSheetState();
}

class _AddAddressSheetState extends State<AddAddressSheet> {
  final _formKey = GlobalKey<FormState>();
  final _lineController = TextEditingController();
  final _noteController = TextEditingController();

  String _label = 'Home';
  String _area = '';

  static const _labels = ['Home', 'Work', 'Other'];

  List<String> get _deliveryAreas =>
      Get.find<DemoRepository>().restaurants
          .expand((restaurant) => restaurant.zones)
          .map((zone) => zone.trim())
          .where((zone) => zone.isNotEmpty)
          .toSet()
          .toList()
        ..sort();

  String? _areaProblem(String? value) {
    final text = value?.trim().toLowerCase() ?? '';
    if (text.length < 3) return 'Add the delivery area.';
    final areas = _deliveryAreas;
    // Same rule as checkout. Without a menu yet, checkout does the check.
    if (areas.isEmpty ||
        areas.any((area) => text.startsWith(area.toLowerCase()))) {
      return null;
    }
    return 'No restaurant delivers there yet. Pick an area from the list.';
  }

  @override
  void dispose() {
    _lineController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    final address = widget.address;
    if (address != null) {
      _label = address.label;
      _area = address.area;
      _lineController.text = address.line;
      _noteController.text = address.note;
    }
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    final appState = Get.find<AppStateService>();
    final address = widget.address == null
        ? appState.addAddress(
            label: _label,
            line: _lineController.text,
            area: _area,
            note: _noteController.text,
          )
        : appState.updateAddress(
            id: widget.address!.id,
            label: _label,
            line: _lineController.text,
            area: _area,
            note: _noteController.text,
          );

    Get.back();
    AppFeedback.success('${address.label} address saved');
  }

  @override
  Widget build(BuildContext context) {
    final deliveryAreas = _deliveryAreas;

    return AppSheetScaffold(
      title: widget.address == null
          ? 'Add a delivery address'
          : 'Edit delivery address',
      onClose: Get.back,
      headerPadding: const EdgeInsets.fromLTRB(20, 14, 10, 0),
      bodyPadding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
      maxHeightFactor: 0.92,
      keyboardAware: true,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      body: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Used for this app only. It is saved on this device.',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.mutedForeground),
            ),
            const SizedBox(height: 20),
            const _FieldLabel('Label'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _labels
                  .map(
                    (label) => ChoicePill(
                      label: label,
                      selected: _label == label,
                      leading: AddressIcon(label),
                      onTap: () => setState(() => _label = label),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 18),
            const _FieldLabel('Street address'),
            const SizedBox(height: 8),
            TextFormField(
              controller: _lineController,
              textInputAction: TextInputAction.next,
              textCapitalization: TextCapitalization.words,
              style: const TextStyle(color: AppColors.foreground),
              scrollPadding: const EdgeInsets.only(bottom: 140),
              decoration: const InputDecoration(
                hintText: 'House / flat, street, building',
                prefixIcon: Icon(Icons.signpost_rounded, size: 20),
              ),
              validator: (value) {
                final text = value?.trim() ?? '';
                if (text.length < 5) {
                  return 'Add at least a house and street.';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            const _FieldLabel('Area'),
            const SizedBox(height: 8),
            Autocomplete<String>(
              optionsBuilder: (value) {
                final query = value.text.trim().toLowerCase();
                return deliveryAreas.where(
                  (area) => area.toLowerCase().contains(query),
                );
              },
              onSelected: (area) => _area = area,
              fieldViewBuilder:
                  (context, textController, focusNode, onFieldSubmitted) {
                    if (textController.text.isEmpty && _area.isNotEmpty) {
                      textController.text = _area;
                      textController.selection = TextSelection.fromPosition(
                        TextPosition(offset: textController.text.length),
                      );
                    }
                    return TextFormField(
                      controller: textController,
                      focusNode: focusNode,
                      textInputAction: TextInputAction.next,
                      textCapitalization: TextCapitalization.words,
                      style: const TextStyle(color: AppColors.foreground),
                      scrollPadding: const EdgeInsets.only(bottom: 140),
                      onChanged: (value) => _area = value,
                      onFieldSubmitted: (_) => onFieldSubmitted(),
                      decoration: const InputDecoration(
                        hintText: 'Choose your area',
                        prefixIcon: Icon(Icons.map_rounded, size: 20),
                      ),
                      validator: _areaProblem,
                    );
                  },
            ),
            const SizedBox(height: 6),
            Text(
              'Pick from the list, so restaurants know they can reach you.',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.mutedForeground),
            ),
            const SizedBox(height: 14),
            const _FieldLabel('Delivery note (optional)'),
            const SizedBox(height: 8),
            TextFormField(
              controller: _noteController,
              maxLines: 2,
              textCapitalization: TextCapitalization.sentences,
              style: const TextStyle(color: AppColors.foreground),
              scrollPadding: const EdgeInsets.only(bottom: 140),
              decoration: const InputDecoration(
                hintText: 'Gate colour, landmark, ring the bell…',
                prefixIcon: Icon(Icons.sticky_note_2_rounded, size: 20),
              ),
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.check_rounded, size: 19),
                label: const Text('Save address'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w800,
        color: AppColors.foreground,
      ),
    );
  }
}
