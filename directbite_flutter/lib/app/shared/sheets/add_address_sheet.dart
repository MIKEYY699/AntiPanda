import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/app_feedback.dart';
import '../../core/widgets/choice_pill.dart';
import '../../services/app_state_service.dart';

class AddAddressSheet extends StatefulWidget {
  const AddAddressSheet({super.key});

  @override
  State<AddAddressSheet> createState() => _AddAddressSheetState();
}

class _AddAddressSheetState extends State<AddAddressSheet> {
  final _formKey = GlobalKey<FormState>();
  final _lineController = TextEditingController();
  final _areaController = TextEditingController();
  final _noteController = TextEditingController();

  String _label = 'Home';

  static const _labels = ['Home', 'Work', 'Other'];

  @override
  void dispose() {
    _lineController.dispose();
    _areaController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    final appState = Get.find<AppStateService>();
    final address = appState.addAddress(
      label: _label,
      line: _lineController.text,
      area: _areaController.text,
      note: _noteController.text,
    );

    Get.back();
    AppFeedback.success('${address.label} address saved');
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final availableHeight = MediaQuery.sizeOf(context).height - bottomInset;
    return AnimatedPadding(
      duration: const Duration(milliseconds: 150),
      curve: Curves.easeOut,
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: availableHeight * 0.92,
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
              const SizedBox(height: 10),
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 10, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Add a delivery address',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ),
                    IconButton(
                      onPressed: Get.back,
                      tooltip: 'Close',
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Used for this app only. It is saved on this device.',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: AppColors.mutedForeground,
                              ),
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
                                  leading: Icon(
                                    label == 'Home'
                                        ? Icons.home_rounded
                                        : label == 'Work'
                                            ? Icons.work_rounded
                                            : Icons.location_on_rounded,
                                  ),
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
                        TextFormField(
                          controller: _areaController,
                          textInputAction: TextInputAction.next,
                          textCapitalization: TextCapitalization.words,
                          style: const TextStyle(color: AppColors.foreground),
                          scrollPadding: const EdgeInsets.only(bottom: 140),
                          decoration: const InputDecoration(
                            hintText: 'e.g. Gulberg III, Lahore',
                            prefixIcon: Icon(Icons.map_rounded, size: 20),
                          ),
                          validator: (value) {
                            final text = value?.trim() ?? '';
                            if (text.length < 3) return 'Add the delivery area.';
                            return null;
                          },
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'The area is used to check restaurant delivery availability.',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: AppColors.mutedForeground,
                              ),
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
                ),
              ),
            ],
          ),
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



