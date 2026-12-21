import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../services/app_config.dart';
import '../../widgets/strings.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool? enabled;
  bool busy = false;
  @override
  void initState() {
    super.initState();
    final auth = context.read<AuthProvider>();
    if (!AppConfig.useEmulators) {
      auth.notifications
          .isEnabled(auth.uid!)
          .then((v) {
            if (mounted) setState(() => enabled = v);
          })
          .catchError((Object _) {
            if (mounted) setState(() => enabled = null);
          });
    }
  }

  void toast(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.tr(message))));
    }
  }

  Future<void> run(Future<void> Function() action) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await action();
    } catch (_) {
      toast('Could not complete this request. Please retry.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> changeNotification(bool value) => run(() async {
    final auth = context.read<AuthProvider>();
    final uid = auth.uid!;
    if (value) {
      final ok = await auth.notifications.enable(uid);
      if (mounted) setState(() => enabled = ok);
      toast(
        ok ? 'Notifications enabled' : 'Notification permission not granted',
      );
    } else {
      await auth.notifications.disable(uid);
      if (mounted) setState(() => enabled = false);
      toast('Notifications disabled');
    }
  });
  Future<void> refreshNotification() => run(() async {
    final auth = context.read<AuthProvider>();
    final result = await auth.notifications.isEnabled(auth.uid!);
    if (mounted) setState(() => enabled = result);
  });
  Future<void> checkCloud() => run(() async {
    final response = await FirebaseFunctions.instanceFor(
      region: AppConfig.region,
    ).httpsCallable('profileStatus').call();
    toast(
      (response.data as Map)['ready'] == true
          ? 'Your profile is synced.'
          : 'Profile is not ready yet.',
    );
  });
  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>();
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Settings'))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (busy) const LinearProgressIndicator(),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.palette_outlined),
                    title: Text(context.tr('Appearance')),
                    trailing: DropdownButton<ThemeMode>(
                      value: theme.mode,
                      underline: const SizedBox(),
                      items: [
                        DropdownMenuItem(
                          value: ThemeMode.light,
                          child: Text(context.tr('Light')),
                        ),
                        DropdownMenuItem(
                          value: ThemeMode.dark,
                          child: Text(context.tr('Dark')),
                        ),
                        DropdownMenuItem(
                          value: ThemeMode.system,
                          child: Text(context.tr('System')),
                        ),
                      ],
                      onChanged: (v) {
                        if (v != null) theme.setMode(v);
                      },
                    ),
                  ),
                  const Divider(height: 1),
                  if (AppConfig.useEmulators)
                    ListTile(
                      leading: const Icon(Icons.notifications_off_outlined),
                      title: Text(context.tr('Notifications')),
                      subtitle: Text(
                        context.tr(
                          'Notifications require a real Firebase connection.',
                        ),
                      ),
                    )
                  else if (enabled == null)
                    ListTile(
                      leading: const Icon(Icons.notifications_outlined),
                      title: Text(context.tr('Notifications')),
                      trailing: TextButton(
                        onPressed: busy ? null : refreshNotification,
                        child: Text(context.tr('Retry')),
                      ),
                    )
                  else
                    SwitchListTile(
                      secondary: const Icon(Icons.notifications_outlined),
                      title: Text(context.tr('Notifications')),
                      value: enabled!,
                      onChanged: busy ? null : changeNotification,
                    ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.language),
                    title: Text(context.tr('Language')),
                    trailing: DropdownButton<bool>(
                      value: theme.arabic,
                      underline: const SizedBox(),
                      items: const [
                        DropdownMenuItem(value: false, child: Text('English')),
                        DropdownMenuItem(value: true, child: Text('العربية')),
                      ],
                      onChanged: (v) {
                        if (v != null) theme.setArabic(v);
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Column(
                children: [
                  if (AppConfig.functionsAvailable)
                    ListTile(
                      leading: const Icon(Icons.cloud_done_outlined),
                      title: Text(context.tr('Check profile sync')),
                      onTap: busy ? null : checkCloud,
                    ),
                  if (AppConfig.functionsAvailable) const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.info_outline),
                    title: Text(context.tr('About TripMate')),
                    onTap: () => showAboutDialog(
                      context: context,
                      applicationName: 'TripMate',
                      applicationVersion: '1.0.0',
                      applicationIcon: const Icon(
                        Icons.travel_explore,
                        size: 40,
                      ),
                      children: [
                        Text(
                          context.tr(
                            'A travel planning app for organizing trips and exploring destinations.',
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: busy
                  ? null
                  : () {
                      final auth = context.read<AuthProvider>();
                      Navigator.pop(context);
                      auth.logout();
                    },
              icon: const Icon(Icons.logout),
              label: Text(context.tr('Sign out')),
            ),
          ],
        ),
      ),
    );
  }
}
