import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../services/auth_service.dart';
import '../services/notification_service.dart';
import '../services/app_config.dart';

class AuthProvider extends ChangeNotifier {
  final _service = AuthService();
  final notifications = NotificationService();
  late final StreamSubscription<User?> _subscription;
  User? user;
  bool ready = false;
  bool busy = false;
  String? error;
  String? get uid => user?.uid;

  AuthProvider() {
    _subscription = _service.changes.listen((value) {
      user = value;
      ready = true;
      notifyListeners();
    });
  }

  Future<bool> _run(Future<void> Function() action) async {
    if (busy) return false;
    busy = true;
    error = null;
    notifyListeners();
    try {
      await action();
      return true;
    } catch (e) {
      error = AuthService.message(e);
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<bool> login(String email, String password) =>
      _run(() => _service.login(email, password));
  Future<bool> register(String name, String email, String password) =>
      _run(() => _service.register(name, email, password));
  Future<bool> resetPassword(String email) =>
      _run(() => _service.resetPassword(email));
  Future<bool> logout() => _run(() async {
    if (user != null && !AppConfig.useEmulators) {
      try {
        await notifications
            .disable(user!.uid)
            .timeout(const Duration(seconds: 5));
      } catch (_) {
        /* Signing out must still work offline. */
      }
    }
    await _service.logout();
  });

  @override
  void dispose() {
    _subscription.cancel();
    notifications.dispose();
    super.dispose();
  }
}
