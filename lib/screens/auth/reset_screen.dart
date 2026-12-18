import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../widgets/auth_layout.dart';
import '../../widgets/form_fields.dart';
import '../../widgets/strings.dart';

class ResetScreen extends StatefulWidget {
  const ResetScreen({super.key});
  @override
  State<ResetScreen> createState() => _ResetScreenState();
}

class _ResetScreenState extends State<ResetScreen> {
  final form = GlobalKey<FormState>();
  final email = TextEditingController();
  @override
  void dispose() {
    email.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (!form.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final ok = await auth.resetPassword(email.text);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          context.tr(
            ok
                ? 'If an account exists, check your email for a reset link.'
                : auth.error ?? 'Please retry.',
          ),
        ),
      ),
    );
    if (ok) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<AuthProvider>().busy;
    return Form(
      key: form,
      child: AuthLayout(
        title: context.tr('Reset password'),
        subtitle: context.tr('Enter your email to receive a reset link.'),
        children: [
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
          const SizedBox(height: 24),
          FilledButton(
            onPressed: busy ? null : submit,
            child: Text(context.tr(busy ? 'Sending…' : 'Send reset link')),
          ),
        ],
      ),
    );
  }
}
