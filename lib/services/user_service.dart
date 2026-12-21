import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../models/app_user.dart';
import 'app_config.dart';

class UserService {
  final _users = FirebaseFirestore.instance.collection('users');
  Stream<AppUser?> watchUser(String uid) => _users
      .doc(uid)
      .snapshots()
      .map(
        (doc) =>
            doc.data() == null ? null : AppUser.fromJson(doc.id, doc.data()!),
      );
  Future<void> ensureUser(User user, {String? name}) async {
    final ref = _users.doc(user.uid);
    if (!(await ref.get()).exists) {
      await ref.set(
        AppUser(
          uid: user.uid,
          name: name ?? user.displayName ?? 'Traveler',
          email: user.email ?? '',
        ).toJson(),
      );
    }
  }

  Future<void> updateName(String uid, String name) =>
      _users.doc(uid).update({'name': name.trim()});
  Future<void> updateDetails(
    String uid, {
    required String name,
    required String phone,
    required String country,
  }) => _users.doc(uid).update({
    'name': name.trim(),
    'phone': phone.trim(),
    'country': country.trim(),
  });
  Future<void> setPrivacy(String uid, {bool? sharePhone, bool? shareCountry}) =>
      _users.doc(uid).update({
        'sharePhone': ?sharePhone,
        'shareCountry': ?shareCountry,
      });
  Future<void> uploadPhoto(
    String uid,
    Uint8List bytes,
    String contentType,
  ) async {
    if (AppConfig.storageAvailable) {
      if (bytes.length > 5 * 1024 * 1024) throw Exception('Image exceeds 5 MB');
      final ref = AppConfig.storage.ref('profiles/$uid/avatar');
      await ref.putData(bytes, SettableMetadata(contentType: contentType));
      await _users.doc(uid).update({
        'photoUrl': await ref.getDownloadURL(),
        'photoData': null,
      });
    } else {
      final data = base64Encode(bytes);
      if (data.length > 180000) throw FormatException('Image is too large');
      await _users.doc(uid).update({'photoData': data, 'photoUrl': null});
    }
  }

  Future<void> removePhoto(String uid) async {
    await _users.doc(uid).update({'photoData': null, 'photoUrl': null});
    if (AppConfig.storageAvailable) {
      try {
        await AppConfig.storage.ref('profiles/$uid/avatar').delete();
      } on FirebaseException catch (e) {
        if (e.code != 'object-not-found') rethrow;
      }
    }
  }
}
