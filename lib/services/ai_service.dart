import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:http/http.dart' as http;

import '../models/trip_model.dart';
import 'app_config.dart';
import 'call_service.dart';

class AiService {
  static const modelName = 'gemini-3.5-flash-lite';

  // Send only the public listing information needed to recommend a trip.
  // No user profiles, IDs, private bookings, messages or expense records.
  static List<Map<String, Object>> publicCatalog(List<Trip> trips) => trips
      .where((trip) => !trip.isPast && trip.remaining > 0)
      .take(80)
      .map(
        (trip) => <String, Object>{
          'name': trip.name,
          'destination': trip.destination,
          'country': trip.country,
          'type': trip.type,
          'pricePerPersonEGP': trip.budget,
          'remainingSeats': trip.remaining,
          'startDate': trip.startDate.toIso8601String().split('T').first,
          'endDate': trip.endDate.toIso8601String().split('T').first,
        },
      )
      .toList();

  Future<String> ask({
    required List<Map<String, String>> messages,
    required List<Trip> catalog,
    required bool catalogReady,
  }) async {
    if (AppConfig.useEmulators) {
      throw StateError('AI requires the live Firebase project.');
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw const AiRequestException(401);
    final token = await user.getIdToken();
    if (token == null) throw const AiRequestException(401);
    String? appCheck;
    try {
      appCheck = await FirebaseAppCheck.instance.getToken().timeout(
        const Duration(seconds: 5),
      );
    } catch (_) {}

    final recent = messages.length > 12
        ? messages.sublist(messages.length - 12)
        : messages;
    final history = recent
        .where(
          (m) =>
              ['user', 'model'].contains(m['role']) &&
              (m['text'] ?? '').trim().isNotEmpty,
        )
        .map((m) {
          final value = m['text']!.trim();
          return {
            'role': m['role']!,
            'text': value.length > 2000 ? value.substring(0, 2000) : value,
          };
        })
        .toList();
    final response = await http
        .post(
          Uri.parse('${CallService.endpoint}/ai'),
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
            'X-Firebase-AppCheck': ?appCheck,
          },
          body: jsonEncode({
            'uid': user.uid,
            'messages': history,
            'catalog': publicCatalog(catalog),
            'catalogReady': catalogReady,
          }),
        )
        .timeout(const Duration(seconds: 58));
    if (response.statusCode != 200) {
      throw AiRequestException(response.statusCode);
    }
    final result = jsonDecode(utf8.decode(response.bodyBytes));
    final text = result['text'];
    if (text is! String || text.trim().isEmpty) {
      throw const AiRequestException(502);
    }
    return text.trim();
  }
}

class AiRequestException implements Exception {
  const AiRequestException(this.status);
  final int status;
}
