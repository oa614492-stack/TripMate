import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

class AppUser {
  final String uid, name, email, phone, country;
  final String? photoUrl, photoData;
  final bool sharePhone, shareCountry;
  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    this.phone = '',
    this.country = '',
    this.photoUrl,
    this.photoData,
    this.sharePhone = false,
    this.shareCountry = false,
  });
  factory AppUser.fromJson(String uid, Map<String, dynamic> json) => AppUser(
    uid: uid,
    name: json['name'] as String? ?? '',
    email: json['email'] as String? ?? '',
    phone: json['phone'] as String? ?? '',
    country: json['country'] as String? ?? '',
    photoUrl: json['photoUrl'] as String?,
    photoData: json['photoData'] as String?,
    sharePhone: json['sharePhone'] == true,
    shareCountry: json['shareCountry'] == true,
  );
  Uint8List? get avatarBytes {
    if (photoData == null || photoData!.isEmpty) return null;
    try {
      return base64Decode(photoData!);
    } on FormatException {
      return null;
    }
  }

  Map<String, dynamic> toJson() => {
    'uid': uid,
    'name': name,
    'email': email,
    'photoUrl': photoUrl,
    'photoData': photoData,
    'phone': phone,
    'country': country,
    'sharePhone': sharePhone,
    'shareCountry': shareCountry,
    'createdAt': FieldValue.serverTimestamp(),
  };
}
