import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import 'push_api.dart';

class GroupCall {
  const GroupCall(this.id, this.caller, this.video, this.createdAt);
  final String id;
  final String caller;
  final bool video;
  final DateTime createdAt;

  bool get active =>
      DateTime.now().difference(createdAt) < const Duration(minutes: 30);
  bool get ringing =>
      DateTime.now().difference(createdAt) < const Duration(seconds: 60);

  static GroupCall? fromMap(Map<String, dynamic>? data) {
    if (data == null || data['createdAt'] is! Timestamp) return null;
    return GroupCall(
      data['id'] as String,
      data['caller'] as String,
      data['video'] as bool,
      (data['createdAt'] as Timestamp).toDate(),
    );
  }
}

class CallService {
  static const endpoint = String.fromEnvironment(
    'TRIPMATE_CALLS_URL',
    defaultValue: 'https://tripmate-calls.oa614492.workers.dev',
  );

  static bool busy = false;
  final _db = FirebaseFirestore.instance;
  DocumentReference<Map<String, dynamic>> _ref(String tripId) => _db
      .collection('trips')
      .doc(tripId)
      .collection('private')
      .doc('activeCall');

  Stream<GroupCall?> watch(String tripId) =>
      _ref(tripId).snapshots().map((doc) => GroupCall.fromMap(doc.data()));

  Future<GroupCall> startOrJoin(String tripId, bool video) async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final id = _db.collection('trips').doc().id;
    final ref = _ref(tripId);
    final call = await _db.runTransaction((tx) async {
      final previous = GroupCall.fromMap((await tx.get(ref)).data());
      if (previous != null && previous.active) return previous;
      tx.set(ref, {
        'id': id,
        'caller': uid,
        'video': video,
        'createdAt': FieldValue.serverTimestamp(),
      });
      return GroupCall(id, uid, video, DateTime.now());
    });
    if (call.id == id) unawaited(PushApi.event(tripId, id, 'call'));
    return call;
  }

  Future<void> end(String tripId, GroupCall call) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (call.caller != uid) return;
    final ref = _ref(tripId);
    await _db.runTransaction((tx) async {
      final data = (await tx.get(ref)).data();
      if (data?['id'] == call.id && data?['caller'] == uid) {
        tx.delete(ref);
      }
    });
  }

  Future<({String url, String token})> token(
    String tripId,
    GroupCall call,
  ) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw StateError('Sign in first');
    final idToken = await user.getIdToken();
    if (idToken == null) throw StateError('Sign in again');
    String? appCheck;
    try {
      appCheck = await FirebaseAppCheck.instance.getToken().timeout(
        const Duration(seconds: 6),
      );
    } catch (_) {
      // Firebase enforces App Check on the server when configured.
    }
    final result = await http
        .post(
          Uri.parse('$endpoint/token'),
          headers: {
            'Authorization': 'Bearer $idToken',
            'Content-Type': 'application/json',
            'X-Firebase-AppCheck': ?appCheck,
          },
          body: jsonEncode({
            'tripId': tripId,
            'uid': user.uid,
            'callId': call.id,
          }),
        )
        .timeout(const Duration(seconds: 20));
    if (result.statusCode != 200) {
      throw StateError('Call server error: ${result.statusCode}');
    }
    final data = jsonDecode(result.body) as Map<String, dynamic>;
    return (url: data['url'] as String, token: data['token'] as String);
  }
}
