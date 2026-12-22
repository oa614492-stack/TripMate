import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../models/app_user.dart';
import '../../providers/auth_provider.dart';
import '../../services/user_service.dart';
import '../../widgets/form_fields.dart';
import '../../widgets/strings.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final service = UserService();
  bool busy = false;
  late Stream<AppUser?> profile;
  @override
  void initState() {
    super.initState();
    profile = service.watchUser(context.read<AuthProvider>().uid!);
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
    } on FormatException {
      toast('Choose a smaller image.');
    } catch (_) {
      toast('Could not complete this request. Please retry.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> edit(AppUser user) async {
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (_) => _EditProfileDialog(user: user),
    );
    if (result == null || !mounted) return;
    await run(() async {
      await service.updateDetails(
        user.uid,
        name: result['name']!,
        phone: result['phone']!,
        country: result['country']!,
      );
      toast('Profile updated');
    });
  }

  Future<void> photo(String uid) => run(() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 256,
      maxHeight: 256,
      imageQuality: 65,
    );
    if (picked == null) return;
    final name = picked.name.toLowerCase();
    final type =
        picked.mimeType ??
        (name.endsWith('.png')
            ? 'image/png'
            : name.endsWith('.webp')
            ? 'image/webp'
            : 'image/jpeg');
    if (!['image/jpeg', 'image/png', 'image/webp'].contains(type)) {
      toast('Choose a JPEG, PNG or WebP image.');
      return;
    }
    await service.uploadPhoto(uid, await picked.readAsBytes(), type);
    toast('Photo updated');
  });
  @override
  Widget build(BuildContext context) {
    final current = context.watch<AuthProvider>().user!;
    return StreamBuilder<AppUser?>(
      stream: profile,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError || snapshot.data == null) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(context.tr('Profile unavailable.')),
                TextButton(
                  onPressed: busy
                      ? null
                      : () => run(() async {
                          await service.ensureUser(current);
                          if (mounted) {
                            setState(
                              () => profile = service.watchUser(current.uid),
                            );
                          }
                        }),
                  child: Text(context.tr('Retry')),
                ),
              ],
            ),
          );
        }
        final user = snapshot.data!;
        final bytes = user.avatarBytes;
        final ImageProvider? avatar = bytes != null
            ? MemoryImage(bytes)
            : user.photoUrl != null
            ? NetworkImage(user.photoUrl!)
            : null;
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (busy) const LinearProgressIndicator(),
            const SizedBox(height: 20),
            Center(
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  CircleAvatar(
                    radius: 54,
                    foregroundImage: avatar,
                    onForegroundImageError: avatar == null ? null : (_, _) {},
                    child: const Icon(Icons.person_outline, size: 48),
                  ),
                  PositionedDirectional(
                    bottom: -2,
                    end: -5,
                    child: IconButton.filled(
                      tooltip: context.tr('Change profile photo'),
                      onPressed: busy ? null : () => photo(user.uid),
                      icon: const Icon(Icons.camera_alt_outlined),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Center(
              child: Text(
                user.name,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
            Center(child: Text(user.email, textDirection: TextDirection.ltr)),
            const SizedBox(height: 12),
            if (avatar != null)
              Center(
                child: TextButton(
                  onPressed: busy
                      ? null
                      : () => run(() async {
                          await service.removePhoto(user.uid);
                          toast('Photo removed');
                        }),
                  child: Text(context.tr('Remove photo')),
                ),
              ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    context.tr('Personal information'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                TextButton.icon(
                  onPressed: busy ? null : () => edit(user),
                  icon: const Icon(Icons.edit_outlined),
                  label: Text(context.tr('Edit profile')),
                ),
              ],
            ),
            Card(
              child: Column(
                children: [
                  _detail(Icons.person_outline, 'Name', user.name),
                  const Divider(height: 1),
                  _detail(Icons.email_outlined, 'Email', user.email),
                  const Divider(height: 1),
                  _detail(Icons.phone_outlined, 'Phone number', user.phone),
                  const Divider(height: 1),
                  _detail(Icons.public, 'Country', user.country),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _detail(IconData icon, String label, String value) => ListTile(
    leading: Icon(icon),
    title: Text(context.tr(label)),
    subtitle: Text(value.isEmpty ? context.tr('Not added') : value),
  );
}

class _EditProfileDialog extends StatefulWidget {
  final AppUser user;
  const _EditProfileDialog({required this.user});
  @override
  State<_EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends State<_EditProfileDialog> {
  final form = GlobalKey<FormState>();
  final values = <String, String>{};
  void save() {
    if (!form.currentState!.validate()) return;
    form.currentState!.save();
    Navigator.pop(context, values);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(context.tr('Edit profile')),
    content: SingleChildScrollView(
      child: Form(
        key: form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              initialValue: widget.user.name,
              maxLength: 60,
              decoration: InputDecoration(labelText: context.tr('Name')),
              validator: (v) {
                final e = validateName(v);
                return e == null ? null : context.tr(e);
              },
              onSaved: (v) => values['name'] = v!.trim(),
            ),
            TextFormField(
              initialValue: widget.user.phone,
              maxLength: 25,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: context.tr('Phone number'),
                helperText: context.tr('Optional'),
              ),
              validator: (v) {
                final phone = (v ?? '').trim();
                if (phone.isEmpty) return null;
                return RegExp(r'^\+?[0-9 ()-]{5,25}$').hasMatch(phone) &&
                        phone.replaceAll(RegExp(r'\D'), '').length >= 5
                    ? null
                    : context.tr('Enter a valid phone number');
              },
              onSaved: (v) => values['phone'] = v!.trim(),
            ),
            TextFormField(
              initialValue: widget.user.country,
              maxLength: 80,
              decoration: InputDecoration(
                labelText: context.tr('Country'),
                helperText: context.tr('Optional'),
              ),
              onSaved: (v) => values['country'] = v!.trim(),
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(context.tr('Cancel')),
      ),
      FilledButton(onPressed: save, child: Text(context.tr('Save'))),
    ],
  );
}
