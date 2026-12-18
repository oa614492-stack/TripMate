import 'package:flutter/material.dart';

import 'strings.dart';

String? validateEmail(String? value) {
  if (value == null ||
      !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value.trim())) {
    return 'Enter a valid email';
  }
  return null;
}

String? validateName(String? value) {
  final length = value?.trim().length ?? 0;
  return length < 1 || length > 60
      ? 'Enter a name between 1 and 60 characters'
      : null;
}

String? validatePassword(String? value) =>
    (value?.length ?? 0) < 8 ? 'Use at least 8 characters' : null;

class PasswordField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final String? Function(String?) validator;
  const PasswordField({
    super.key,
    required this.controller,
    this.label = 'Password',
    required this.validator,
  });
  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool hidden = true;
  @override
  Widget build(BuildContext context) => TextFormField(
    controller: widget.controller,
    obscureText: hidden,
    validator: (v) {
      final e = widget.validator(v);
      return e == null ? null : context.tr(e);
    },
    decoration: InputDecoration(
      labelText: context.tr(widget.label),
      prefixIcon: const Icon(Icons.lock_outline),
      suffixIcon: IconButton(
        icon: Icon(
          hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
        ),
        onPressed: () => setState(() => hidden = !hidden),
      ),
    ),
  );
}
