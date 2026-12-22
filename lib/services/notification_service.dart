// Token-based FCM remains enabled in the Android app; the new FID mode is not used.
// ignore_for_file: deprecated_member_use

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'push_api.dart';

class NotificationService {
  FirebaseMessaging get messaging => FirebaseMessaging.instance;
  StreamSubscription<String>? refresh;
  String? token;
  List<String> _groups = [];
  String? _groupUid;
  Future<void> _pending = Future.value();

  void setGroups(String uid, Iterable<String> groups) {
    final next = groups.toSet().toList()..sort();
    if (_groupUid == uid && next.join(',') == _groups.join(',')) return;
    _groupUid = uid;
    _groups = next;
    _sync(uid);
  }

  void _sync(String uid) {
    _pending = _pending.then((_) async {
      final value = token;
      if (value == null ||
          _groupUid != uid ||
          FirebaseAuth.instance.currentUser?.uid != uid) {
        return;
      }
      await PushApi.send('/push/register', {
        'token': value,
        'groups': _groups.take(30).toList(),
      });
    });
  }

  DocumentReference<Map<String, dynamic>> _device(String uid, String value) =>
      FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('devices')
          .doc(value);

  Future<bool> enable(String uid) async {
    final permission = await messaging.requestPermission();
    if (permission.authorizationStatus == AuthorizationStatus.denied) {
      return false;
    }
    await messaging.setAutoInitEnabled(true);
    final value = await messaging.getToken();
    if (value == null || FirebaseAuth.instance.currentUser?.uid != uid) {
      return false;
    }
    await _device(
      uid,
      value,
    ).set({'token': value, 'updatedAt': FieldValue.serverTimestamp()});
    await _listen(uid, value);
    return true;
  }

  Future<bool> isEnabled(String uid) async {
    if (!messaging.isAutoInitEnabled) return false;
    final permission = await messaging.getNotificationSettings();
    if (permission.authorizationStatus == AuthorizationStatus.denied ||
        permission.authorizationStatus == AuthorizationStatus.notDetermined) {
      return false;
    }
    final value = await messaging.getToken();
    if (value == null || FirebaseAuth.instance.currentUser?.uid != uid) {
      return false;
    }
    final exists = (await _device(uid, value).get()).exists;
    if (exists && FirebaseAuth.instance.currentUser?.uid == uid) {
      await _listen(uid, value);
    }
    return exists;
  }

  Future<void> _listen(String uid, String value) async {
    token = value;
    _sync(uid);
    await refresh?.cancel();
    refresh = messaging.onTokenRefresh.listen((next) async {
      if (FirebaseAuth.instance.currentUser?.uid != uid) return;
      try {
        if (token != null && next != token) {
          await PushApi.send('/push/unregister', {'token': token!});
          await _device(uid, token!).delete();
        }
        await _device(
          uid,
          next,
        ).set({'token': next, 'updatedAt': FieldValue.serverTimestamp()});
        token = next;
        _sync(uid);
      } catch (_) {
        /* Retry by enabling notifications again. */
      }
    });
  }

  Future<void> disable(String uid) async {
    await refresh?.cancel();
    refresh = null;
    final value =
        token ??
        (messaging.isAutoInitEnabled ? await messaging.getToken() : null);
    token = null;
    if (value != null) {
      // Delete the FCM token even if the push backend is unavailable.
      unawaited(PushApi.send('/push/unregister', {'token': value}));
    }
    await messaging.setAutoInitEnabled(false);
    await messaging.deleteToken();
    if (value != null) await _device(uid, value).delete();
    token = null;
  }

  void dispose() {
    refresh?.cancel();
  }
}
