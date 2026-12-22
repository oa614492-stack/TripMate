import 'package:firebase_auth/firebase_auth.dart';

import 'user_service.dart';

class AuthService {
  final auth = FirebaseAuth.instance;
  final users = UserService();
  Stream<User?> get changes => auth.authStateChanges();

  Future<void> register(String name, String email, String password) async {
    final result = await auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    try {
      await result.user!.updateDisplayName(name.trim());
      await users.ensureUser(result.user!, name: name.trim());
    } catch (_) {
      await auth.signOut();
      rethrow;
    }
  }

  Future<void> login(String email, String password) async {
    final result = await auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    try {
      await users.ensureUser(result.user!);
    } catch (_) {
      await auth.signOut();
      rethrow;
    }
  }

  Future<void> resetPassword(String email) =>
      auth.sendPasswordResetEmail(email: email.trim());
  Future<void> logout() => auth.signOut();

  static String message(Object error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'invalid-email':
          return 'Enter a valid email address.';
        case 'invalid-credential':
        case 'wrong-password':
        case 'user-not-found':
          return 'Email or password is incorrect.';
        case 'email-already-in-use':
          return 'Email already registered. Try signing in.';
        case 'weak-password':
          return 'Choose a stronger password.';
        case 'network-request-failed':
          return 'No internet connection. Please retry.';
        case 'too-many-requests':
          return 'Too many attempts. Try again later.';
        case 'user-disabled':
          return 'This account is disabled.';
      }
    }
    return 'Could not complete the request. Check your connection and try again.';
  }
}
