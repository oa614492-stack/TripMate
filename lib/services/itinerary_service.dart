import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/itinerary_item.dart';

class ItineraryService {
  CollectionReference<Map<String, dynamic>> _collection(
      String uid,
      String tripId,
      ) => FirebaseFirestore.instance
      .collection('users')
      .doc(uid)
      .collection('trips')
      .doc(tripId)
      .collection('itinerary');

  Stream<List<ItineraryItem>> watchItems(String uid, String tripId) =>
      _collection(uid, tripId).snapshots().map((snapshot) {
        final items = snapshot.docs
            .map((doc) => ItineraryItem.fromFirestore(doc.id, doc.data()))
            .toList();
        items.sort((a, b) {
          final byDate = a.date.compareTo(b.date);
          if (byDate != 0) return byDate;
          final at = a.timeMinutes ?? 1440;
          final bt = b.timeMinutes ?? 1440;
          return at.compareTo(bt);
        });
        return items;
      });

  Future<void> addItem(String uid, String tripId, ItineraryItem item) =>
      _collection(uid, tripId).add(item.toJson());

  Future<void> updateItem(String uid, String tripId, ItineraryItem item) =>
      _collection(uid, tripId).doc(item.id).update(item.toJson());

  Future<void> deleteItem(String uid, String tripId, String itemId) =>
      _collection(uid, tripId).doc(itemId).delete();

  Future<void> deleteAll(String uid, String tripId) async {
    final snapshot = await _collection(uid, tripId).get();
    if (snapshot.docs.isEmpty) return;
    final batch = FirebaseFirestore.instance.batch();
    for (final doc in snapshot.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }
}