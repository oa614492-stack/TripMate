import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../widgets/auth_layout.dart';
import '../../widgets/form_fields.dart';
import '../../widgets/strings.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  final confirm = TextEditingController();

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    password.dispose();
    confirm.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (!form.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final ok = await auth.register(name.text, email.text, password.text);
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.tr(auth.error ?? 'Registration failed')),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<AuthProvider>().busy;
    return Form(
      key: form,
      child: AuthLayout(
        title: context.tr('Create account'),
        subtitle: context.tr('Your next adventure starts here.'),
        children: [
          TextFormField(
            controller: name,
            validator: (v) {
              final e = validateName(v);
              return e == null ? null : context.tr(e);
            },
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              labelText: context.tr('Name'),
              prefixIcon: const Icon(Icons.person_outline),
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: email,
            validator: (v) {
              final e = validateEmail(v);
              return e == null ? null : context.tr(e);
            },
            keyboardType: TextInputType.emailAddress,
            decoration: InputDecoration(
              labelText: context.tr('Email'),
              prefixIcon: const Icon(Icons.email_outlined),
            ),
          ),
          const SizedBox(height: 14),
          PasswordField(controller: password, validator: validatePassword),
          const SizedBox(height: 14),
          PasswordField(
            controller: confirm,
            label: context.tr('Confirm password'),
            validator: (v) =>
                v != password.text ? 'Passwords do not match' : null,
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: busy ? null : submit,
            child: Text(
              context.tr(busy ? 'Creating account…' : 'Create account'),
            ),
          ),
          TextButton(
            onPressed: busy ? null : () => Navigator.pop(context),
            child: Text(context.tr('Already have an account?')),
          ),
        ],
      ),
    );
  }
}
