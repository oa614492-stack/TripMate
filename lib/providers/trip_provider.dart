import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/trip_model.dart';
import '../models/trip_booking.dart';
import '../services/trip_service.dart';

class TripProvider extends ChangeNotifier {
  final TripService _service;
  TripProvider({TripService? service}) : _service = service ?? TripService();

  StreamSubscription<List<Trip>>? _subscription;
  StreamSubscription<List<Trip>>? _catalogSubscription;
  List<Trip> catalog = [];
  StreamSubscription<List<TripBooking>>? _bookingSubscription;
  List<TripBooking> bookings = [];
  bool bookingsLoading = false;
  String? bookingError;

  TripBooking? bookingFor(String tripId) {
    for (final booking in bookings) {
      if (booking.tripId == tripId) return booking;
    }
    return null;
  }

  List<Trip> get joinedTrips =>
      catalog.where((t) => bookingFor(t.id) != null).toList();

  Future<bool> joinTrip(Trip trip, int people) =>
      _write((uid) => _service.joinTrip(uid, trip, people));
  Future<bool> cancelBooking(String tripId) =>
      _write((uid) => _service.cancelBooking(uid, tripId));

  bool catalogLoading = false;
  String? catalogError;
  String? _uid;
  List<Trip> trips = [];
  bool loading = false;
  String? error;
  String? writeError;

  List<Trip> get upcomingTrips => trips.where((t) => !t.isPast).toList();

  List<Trip> get pastTrips =>
      trips.where((t) => t.isPast).toList().reversed.toList();

  Trip? tripById(String id) {
    for (final trip in catalog) {
      if (trip.id == id) return trip;
    }
    for (final trip in trips) {
      if (trip.id == id) return trip;
    }
    return null;
  }

  void listen(String? uid) {
    if (uid == _uid) return;
    _uid = uid;
    _subscription?.cancel();
    _subscription = null;
    _catalogSubscription?.cancel();
    catalog = [];
    _bookingSubscription?.cancel();
    bookings = [];
    bookingsLoading = uid != null;
    bookingError = null;
    catalogError = null;
    catalogLoading = uid != null;
    trips = [];
    error = null;
    if (uid == null) {
      loading = false;
      notifyListeners();
      return;
    }
    loading = true;
    notifyListeners();
    _catalogSubscription = _service.watchCatalog().listen(
      (value) {
        if (_uid != uid) return;
        catalog = value;
        catalogLoading = false;
        catalogError = null;
        notifyListeners();
      },
      onError: (Object _) {
        if (_uid != uid) return;
        catalogLoading = false;
        catalogError = 'Could not load trips. Check your connection.';
        notifyListeners();
      },
    );
    _bookingSubscription = _service
        .watchBookings(uid)
        .listen(
          (value) {
            if (_uid != uid) return;
            bookings = value;
            bookingsLoading = false;
            bookingError = null;
            notifyListeners();
          },
          onError: (Object _) {
            if (_uid != uid) return;
            bookingsLoading = false;
            bookingError = 'Could not load bookings. Please retry.';
            notifyListeners();
          },
        );
    _subscription = _service
        .watchTrips(uid)
        .listen(
          (value) {
            if (_uid != uid) return;
            trips = value;
            loading = false;
            error = null;
            notifyListeners();
          },
          onError: (Object _) {
            if (_uid != uid) return;
            loading = false;
            error = 'Could not load your trips. Check your connection.';
            notifyListeners();
          },
        );
  }

  void retry() {
    final uid = _uid;
    _uid = null;
    listen(uid);
  }

  Future<bool> addTrip(Trip trip) =>
      _write((uid) => _service.addTrip(uid, trip));

  Future<bool> updateTrip(Trip trip) =>
      _write((uid) => _service.updateTrip(uid, trip));

  Future<bool> deleteTrip(String tripId) =>
      _write((uid) => _service.deleteTrip(uid, tripId));

  Future<bool> _write(Future<void> Function(String uid) action) async {
    final uid = _uid;
    if (uid == null) return false;
    writeError = null;
    try {
      await action(uid);
    } on TimeoutException {
      writeError = 'Connection slow. Check your trips before trying again.';
      return false;
    } catch (_) {
      writeError = 'Could not save your changes. Please try again.';
      return false;
    }
    return true;
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _catalogSubscription?.cancel();
    _bookingSubscription?.cancel();
    super.dispose();
  }
}
