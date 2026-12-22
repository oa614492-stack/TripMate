import 'dart:convert';

import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import 'app_config.dart';

class PushApi {
  static const endpoint = String.fromEnvironment(
    'TRIPMATE_CALLS_URL',
    defaultValue: 'https://tripmate-calls.oa614492.workers.dev',
  );

  static Future<bool> send(String path, Map<String, Object> data) async {
    if (AppConfig.useEmulators) return false;
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return false;
      final token = await user.getIdToken();
      if (token == null) return false;
      String? check;
      try {
        check = await FirebaseAppCheck.instance.getToken().timeout(
          const Duration(seconds: 3),
        );
      } catch (_) {}
      if (FirebaseAuth.instance.currentUser?.uid != user.uid) return false;
      final response = await http
          .post(
            Uri.parse('$endpoint$path'),
            headers: {
              'Authorization': 'Bearer $token',
              'Content-Type': 'application/json',
              'X-Firebase-AppCheck': ?check,
            },
            body: jsonEncode({...data, 'uid': user.uid}),
          )
          .timeout(const Duration(seconds: 25));
      return response.statusCode == 200;
    } catch (_) {
      // Push delivery must never prevent sending a chat or joining a call.
      return false;
    }
  }

  static Future<bool> event(String tripId, String eventId, String kind) =>
      send('/push/event', {'tripId': tripId, 'eventId': eventId, 'kind': kind});
}
