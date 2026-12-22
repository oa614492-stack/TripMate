import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/itinerary_item.dart';
import '../services/itinerary_service.dart';

class ItineraryProvider extends ChangeNotifier {
  final String uid;
  final String tripId;
  final ItineraryService _service;
  StreamSubscription<List<ItineraryItem>>? _subscription;

  List<ItineraryItem> items = [];
  bool loading = true;
  String? error;

  ItineraryProvider({
    required this.uid,
    required this.tripId,
    ItineraryService? service,
  }) : _service = service ?? ItineraryService() {
    _listen();
  }

  Map<DateTime, List<ItineraryItem>> get byDay {
    final map = <DateTime, List<ItineraryItem>>{};
    for (final item in items) {
      final day = DateTime(item.date.year, item.date.month, item.date.day);
      map.putIfAbsent(day, () => []).add(item);
    }
    return map;
  }

  void _listen() {
    _subscription?.cancel();
    loading = true;
    error = null;
    _subscription = _service
        .watchItems(uid, tripId)
        .listen(
          (value) {
            items = value;
            loading = false;
            error = null;
            notifyListeners();
          },
          onError: (Object _) {
            loading = false;
            error = 'Could not load the itinerary. Check your connection.';
            notifyListeners();
          },
        );
  }

  void retry() {
    _listen();
    notifyListeners();
  }

  Future<bool> addItem(ItineraryItem item) =>
      _write(() => _service.addItem(uid, tripId, item));

  Future<bool> updateItem(ItineraryItem item) =>
      _write(() => _service.updateItem(uid, tripId, item));

  Future<bool> deleteItem(String itemId) =>
      _write(() => _service.deleteItem(uid, tripId, itemId));

  Future<bool> _write(Future<void> Function() action) async {
    try {
      await action();
    } catch (_) {
      return false;
    }
    return true;
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
