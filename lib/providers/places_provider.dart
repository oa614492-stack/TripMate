import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/place_model.dart';
import '../services/places_service.dart';

class PlacesProvider extends ChangeNotifier {
  final PlacesService _service;
  PlacesProvider({PlacesService? service})
    : _service = service ?? PlacesService();

  List<PlaceModel> places = [];
  bool loading = false;
  String? error;
  String city = '';
  String category = 'all';
  int _requestId = 0;
  final _cache = <String, List<PlaceModel>>{};

  Future<void> search({String? cityName, String? selectedCategory}) async {
    if (cityName != null) city = cityName.trim();
    if (selectedCategory != null) category = selectedCategory;
    final requestId = ++_requestId;
    final key = '${city.toLowerCase()}|$category';
    if (city.isEmpty) {
      places = [];
      error = 'Enter a city or destination to explore.';
      loading = false;
      notifyListeners();
      return;
    }

    places = [];
    loading = true;
    error = null;
    notifyListeners();
    try {
      final results = await _service.searchPlaces(city, category: category);
      if (requestId != _requestId) return;
      places = results;
      _cache[key] = results;
    } catch (e) {
      if (requestId != _requestId) return;
      if (e is TimeoutException) {
        error = 'Request timed out. Please retry.';
      } else if (e is FormatException) {
        error = 'Places server returned an invalid response. Please retry.';
      } else if (e.toString().startsWith('Exception: ')) {
        error = e.toString().substring(11);
      } else {
        error = 'Could not complete the request. Check your connection and try again.';
      }
      places = _cache[key] ?? [];
    } finally {
      if (requestId == _requestId) {
        loading = false;
        notifyListeners();
      }
    }
  }

  void clear() {
    ++_requestId;
    places = [];
    city = '';
    error = null;
    loading = false;
    notifyListeners();
  }

  @override
  void dispose() {
    ++_requestId;
    _service.dispose();
    super.dispose();
  }
}
