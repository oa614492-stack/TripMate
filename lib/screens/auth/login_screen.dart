import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../widgets/auth_layout.dart';
import '../../widgets/form_fields.dart';
import '../../widgets/strings.dart';
import 'register_screen.dart';
import 'reset_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final form = GlobalKey<FormState>();
  final email = TextEditingController();
  final password = TextEditingController();

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (!form.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final ok = await auth.login(email.text, password.text);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr(auth.error ?? 'Sign in failed'))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<AuthProvider>().busy;
    return Form(
      key: form,
      child: AuthLayout(
        title: context.tr('Welcome back'),
        subtitle: context.tr('Sign in to plan your next trip.'),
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
          const SizedBox(height: 14),
          PasswordField(
            controller: password,
            validator: (value) =>
                value == null || value.isEmpty ? 'Enter your password' : null,
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed: busy
                  ? null
                  : () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const ResetScreen()),
                    ),
              child: Text(context.tr('Forgot password?')),
            ),
          ),
          FilledButton(
            onPressed: busy ? null : submit,
            child: Text(context.tr(busy ? 'Signing in…' : 'Sign in')),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: busy
                ? null
                : () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const RegisterScreen()),
                  ),
            child: Text(context.tr('Create account')),
          ),
        ],
      ),
    );
  }
}
