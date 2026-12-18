import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_sheet_scaffold.dart';
import '../../../data/models/cart_models.dart';

/// Small sheet for per-line kitchen notes.
class InstructionsSheet extends StatefulWidget {
  const InstructionsSheet({
    super.key,
    required this.line,
    required this.onSave,
  });

  final CartLine line;
  final ValueChanged<String> onSave;

  @override
  State<InstructionsSheet> createState() => _InstructionsSheetState();
}

class _InstructionsSheetState extends State<InstructionsSheet> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.line.instructions);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    widget.onSave(_controller.text.trim());
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return AppSheetScaffold(
      header: _SheetHeader(
        line: widget.line,
        onClose: () => Navigator.of(context).pop(),
      ),
      bodyPadding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
      maxHeightFactor: 0.92,
      keyboardAware: true,
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _controller,
            autofocus: true,
            minLines: 3,
            maxLines: 5,
            maxLength: 160,
            textCapitalization: TextCapitalization.sentences,
            style: const TextStyle(
              fontSize: 13.5,
              height: 1.45,
              fontWeight: FontWeight.w600,
            ),
            decoration: const InputDecoration(
              hintText:
                  'Allergies, sauce on the side, no onions, ring the bell…',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              if (_controller.text.trim().isNotEmpty)
                TextButton(
                  onPressed: () {
                    _controller.clear();
                    setState(() {});
                  },
                  child: const Text('Clear note'),
                ),
              const Spacer(),
              SizedBox(
                width: 152,
                child: FilledButton(
                  onPressed: _save,
                  child: const Text('Save note'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SheetHeader extends StatelessWidget {
  const _SheetHeader({required this.line, required this.onClose});

  final CartLine line;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Add a kitchen note',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 3),
                Text(
                  line.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AppColors.mutedForeground),
                ),
              ],
            ),
          ),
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
