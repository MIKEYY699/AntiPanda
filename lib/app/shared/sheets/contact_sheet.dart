import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/widgets/app_sheet_scaffold.dart';
import '../../services/app_state_service.dart';

/// The name and phone number the restaurant uses for an order.
class ContactSheet extends StatefulWidget {
  const ContactSheet({super.key});

  @override
  State<ContactSheet> createState() => _ContactSheetState();
}

class _ContactSheetState extends State<ContactSheet> {
  final _appState = Get.find<AppStateService>();
  late final _name = TextEditingController(text: _appState.customerName.value);
  late final _phone = TextEditingController(
    text: _appState.customerPhone.value,
  );
  bool _checked = false;

  bool get _nameValid => AppStateService.isValidName(_name.text);
  bool get _phoneValid => AppStateService.isValidPhone(_phone.text);

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  void _save() {
    if (!_nameValid || !_phoneValid) {
      setState(() => _checked = true);
      return;
    }
    _appState.updateContact(name: _name.text, phone: _phone.text);
    Get.back<void>();
  }

  @override
  Widget build(BuildContext context) {
    return AppSheetScaffold(
      title: 'Contact details',
      subtitle: 'The restaurant uses these for your order.',
      onClose: Get.back,
      footer: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton(onPressed: _save, child: const Text('Save')),
        ),
      ),
      body: Column(
        children: [
          const SizedBox(height: 8),
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.name],
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: 'Full name',
              errorText: _checked && !_nameValid ? 'Enter your name' : null,
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            autofillHints: const [AutofillHints.telephoneNumber],
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _save(),
            decoration: InputDecoration(
              labelText: 'Phone number',
              hintText: '03XX XXXXXXX',
              errorText: _checked && !_phoneValid
                  ? 'Enter a valid phone number'
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}
