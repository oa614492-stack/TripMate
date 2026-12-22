import 'package:flutter/material.dart';

import 'form_fields.dart';

class EditNameDialog extends StatefulWidget {
  final String initialName;
  const EditNameDialog({super.key, required this.initialName});

  @override
  State<EditNameDialog> createState() => _EditNameDialogState();
}

class _EditNameDialogState extends State<EditNameDialog> {
  final form = GlobalKey<FormState>();
  String name = '';

  void save() {
    if (!form.currentState!.validate()) return;
    form.currentState!.save();
    Navigator.of(context).pop(name);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Edit display name'),
    content: Form(
      key: form,
      child: TextFormField(
        initialValue: widget.initialName,
        validator: validateName,
        onSaved: (value) => name = value!.trim(),
        decoration: const InputDecoration(labelText: 'Name'),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancel'),
      ),
      TextButton(onPressed: save, child: const Text('Save')),
    ],
  );
}
