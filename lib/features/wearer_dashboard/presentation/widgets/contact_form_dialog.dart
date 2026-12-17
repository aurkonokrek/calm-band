import 'package:material_ui/material_ui.dart';

import '../../../../domain/entities/emergency_contact.dart';

/// Modal dialog for creating or editing a prototype [EmergencyContact].
class ContactFormDialog extends StatefulWidget {
  const ContactFormDialog({
    super.key,
    this.existingContact,
    required this.nextPriorityOrder,
  });

  final EmergencyContact? existingContact;
  final int nextPriorityOrder;

  @override
  State<ContactFormDialog> createState() => _ContactFormDialogState();
}

class _ContactFormDialogState extends State<ContactFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _relationshipController;
  late bool _isPrimary;
  late bool _canReceiveAutomaticPanicAlerts;
  late bool _canReceiveManualSos;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingContact;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _phoneController = TextEditingController(text: existing?.phoneNumber ?? '');
    _relationshipController = TextEditingController(
      text: existing?.relationship ?? '',
    );
    _isPrimary = existing?.isPrimary ?? false;
    _canReceiveAutomaticPanicAlerts =
        existing?.canReceiveAutomaticPanicAlerts ?? true;
    _canReceiveManualSos = existing?.canReceiveManualSos ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _relationshipController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final existing = widget.existingContact;
    final contact = EmergencyContact(
      id: existing?.id ?? 'contact-${DateTime.now().microsecondsSinceEpoch}',
      name: _nameController.text.trim(),
      phoneNumber: _phoneController.text.trim(),
      relationship: _relationshipController.text.trim(),
      priorityOrder: existing?.priorityOrder ?? widget.nextPriorityOrder,
      isPrimary: _isPrimary,
      canReceiveAutomaticPanicAlerts: _canReceiveAutomaticPanicAlerts,
      canReceiveManualSos: _canReceiveManualSos,
    );

    Navigator.of(context).pop(contact);
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existingContact != null;

    return AlertDialog(
      title: Text(
        isEditing ? 'Edit Emergency Contact' : 'Add Emergency Contact',
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Full Name'),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Enter a contact name'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phoneController,
                decoration: const InputDecoration(labelText: 'Phone Number'),
                keyboardType: TextInputType.phone,
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Enter a phone number'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _relationshipController,
                decoration: const InputDecoration(
                  labelText: 'Relationship (e.g., Spouse, Parent)',
                ),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Enter a relationship'
                    : null,
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Primary Contact'),
                value: _isPrimary,
                onChanged: (value) => setState(() => _isPrimary = value),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Automatic Panic Alerts'),
                value: _canReceiveAutomaticPanicAlerts,
                onChanged: (value) =>
                    setState(() => _canReceiveAutomaticPanicAlerts = value),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Manual SOS Alerts'),
                value: _canReceiveManualSos,
                onChanged: (value) =>
                    setState(() => _canReceiveManualSos = value),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(isEditing ? 'Save' : 'Add'),
        ),
      ],
    );
  }
}
