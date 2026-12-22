import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/trip_model.dart';
import '../models/trip_booking.dart';

class TripService {
  final _db = FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> _collection(String uid) =>
      _db.collection('users').doc(uid).collection('trips');
  CollectionReference<Map<String, dynamic>> get _catalog =>
      _db.collection('trips');

  Stream<List<Trip>> watchTrips(String uid) => _collection(uid)
      .orderBy('startDate')
      .snapshots()
      .map(
        (snapshot) => snapshot.docs
            .map(
              (doc) =>
                  Trip.fromFirestore(doc.id, doc.data()).copyWith(ownerId: uid),
            )
            .toList(),
      );

  Stream<List<Trip>> watchCatalog() => _catalog
      .orderBy('startDate')
      .snapshots()
      .map(
        (snapshot) => snapshot.docs
            .map((doc) => Trip.fromFirestore(doc.id, doc.data()))
            .toList(),
      );

  CollectionReference<Map<String, dynamic>> get _bookings =>
      _db.collection('tripBookings');

  Stream<List<TripBooking>> watchBookings(String uid) => _bookings
      .where('uid', isEqualTo: uid)
      .snapshots()
      .map(
        (snapshot) => snapshot.docs
            .map((doc) => TripBooking.fromJson(doc.data()))
            .toList(),
      );

  Future<void> joinTrip(String uid, Trip trip, int people) async {
    final listing = _catalog.doc(trip.id);
    final booking = _bookings.doc('${trip.id}_$uid');
    await _db.runTransaction((tx) async {
      final snapshot = await tx.get(listing);
      if (!snapshot.exists) throw StateError('Trip not found');
      final current = Trip.fromFirestore(snapshot.id, snapshot.data()!);
      if (current.ownerId == uid ||
          current.isPast ||
          people < 1 ||
          people > current.remaining ||
          current.budget != trip.budget) {
        throw StateError('Trip availability or price changed');
      }
      tx.set(booking, {
        'tripId': trip.id,
        'uid': uid,
        'ownerId': current.ownerId,
        'people': people,
        'pricePerPerson': current.budget,
        'createdAt': FieldValue.serverTimestamp(),
      });
      tx.update(listing, {'bookedCount': current.bookedCount + people});
    });
  }

  Future<void> cancelBooking(String uid, String tripId) async {
    final listing = _catalog.doc(tripId);
    final booking = _bookings.doc('${tripId}_$uid');
    await _db.runTransaction((tx) async {
      final snapshot = await tx.get(listing);
      final reservation = await tx.get(booking);
      if (!snapshot.exists || !reservation.exists) {
        throw StateError('Booking not found');
      }
      final trip = Trip.fromFirestore(snapshot.id, snapshot.data()!);
      final people = TripBooking.fromJson(reservation.data()!).people;
      tx.delete(booking);
      tx.update(listing, {'bookedCount': trip.bookedCount - people});
    });
  }

  Future<void> addTrip(String uid, Trip trip) async {
    final own = _collection(uid).doc();
    final data = {...trip.toJson(), 'createdAt': FieldValue.serverTimestamp()};
    final batch = _db.batch();
    batch.set(own, data);
    batch.set(_catalog.doc(own.id), {
      ...data,
      'ownerId': uid,
      'bookedCount': 0,
    });
    await batch.commit();
  }

  Future<void> updateTrip(String uid, Trip trip) async {
    final own = _collection(uid).doc(trip.id);
    final listing = _catalog.doc(trip.id);
    await _db.runTransaction((tx) async {
      final existing = await tx.get(own);
      final shared = await tx.get(listing);
      final count = (shared.data()?['bookedCount'] as int?) ?? 0;
      if (trip.capacity < count) {
        throw StateError('Capacity below booked places');
      }
      tx.update(own, trip.toJson());
      tx.set(listing, {
        ...trip.toJson(),
        'ownerId': uid,
        'createdAt': existing.data()!['createdAt'],
        'bookedCount': count,
      });
    });
  }

  Future<void> deleteTrip(String uid, String tripId) async {
    final own = _collection(uid).doc(tripId);
    final batch = _db.batch();
    for (final collection in ['itinerary', 'expenses']) {
      final children = await own.collection(collection).get();
      for (final child in children.docs) {
        batch.delete(child.reference);
      }
    }
    // A legacy trip may not have a catalog entry.
    final shared = await _catalog.doc(tripId).get();
    if (shared.exists) batch.delete(shared.reference);
    batch.delete(own);
    await batch.commit();
  }
}
