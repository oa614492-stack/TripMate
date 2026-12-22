import 'package:cloud_firestore/cloud_firestore.dart';

class GroupService {
  final _db = FirebaseFirestore.instance;
  DocumentReference<Map<String, dynamic>> _trip(String id) =>
      _db.collection('trips').doc(id);

  Stream<QuerySnapshot<Map<String, dynamic>>> messages(String tripId) =>
      _trip(tripId)
          .collection('messages')
          .orderBy('createdAt', descending: true)
          .limit(100)
          .snapshots();

  Stream<QuerySnapshot<Map<String, dynamic>>> participants(String tripId) =>
      _trip(tripId).collection('participants').snapshots();

  // Only the name and avatar are shared with fellow group members.
  Future<String> publishProfile(String tripId, String uid) async {
    final profile = (await _db.collection('users').doc(uid).get()).data();
    final name = profile?['name'] as String? ?? 'Traveler';
    if (profile != null) {
      await _trip(tripId).collection('participants').doc(uid).set({
        'name': name,
        'photoUrl': profile['photoUrl'],
        'photoData': profile['photoData'],
      });
    }
    return name;
  }

  Future<void> send(String tripId, String uid, String text) async {
    final clean = text.trim();
    if (clean.isEmpty) return;
    final name = await publishProfile(tripId, uid);
    await _trip(tripId).collection('messages').add({
      'uid': uid,
      'name': name,
      'text': clean.length > 1000 ? clean.substring(0, 1000) : clean,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<String> callRoom(String tripId) {
    final ref = _trip(tripId).collection('private').doc('call');
    return _db.runTransaction((tx) async {
      final doc = await tx.get(ref);
      if (doc.exists) return doc.data()!['room'] as String;
      final room = 'TripMate-${_db.collection('trips').doc().id}';
      tx.set(ref, {'room': room});
      return room;
    });
  }
}
