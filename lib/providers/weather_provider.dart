import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/weather_model.dart';
import '../services/weather_service.dart';

class WeatherProvider extends ChangeNotifier {
  final WeatherService _service;
  WeatherProvider({WeatherService? service})
    : _service = service ?? WeatherService();

  WeatherModel? weather;
  bool loading = false;
  String? error;
  String city = '';
  int _requestId = 0;

  Future<void> load(String value) async {
    final query = value.trim();
    final requestId = ++_requestId;
    if (query.isEmpty) {
      city = '';
      weather = null;
      error = 'Enter a city name.';
      loading = false;
      notifyListeners();
      return;
    }
    city = query;
    weather = null;
    loading = true;
    error = null;
    notifyListeners();
    try {
      final result = await _service.getWeather(query);
      if (requestId != _requestId) return;
      weather = result;
    } catch (e) {
      if (requestId != _requestId) return;
      if (e is TimeoutException) {
        error = 'Request timed out. Please retry.';
      } else if (e is FormatException) {
        error = 'Could not complete the request. Check your connection and try again.';
      } else if (e.toString().startsWith('Exception: ')) {
        error = e.toString().substring(11);
      } else {
        error = 'Could not complete the request. Check your connection and try again.';
      }
    } finally {
      if (requestId == _requestId) {
        loading = false;
        notifyListeners();
      }
    }
  }

  Future<void> loadCoordinates({
    required String city,
    required double latitude,
    required double longitude,
  }) async {
    final requestId = ++_requestId;
    this.city = city;
    weather = null;
    loading = true;
    error = null;
    notifyListeners();
    try {
      final result = await _service.getWeatherForCoordinates(
        city: city,
        latitude: latitude,
        longitude: longitude,
      );
      if (requestId != _requestId) return;
      weather = result;
    } catch (e) {
      if (requestId != _requestId) return;
      if (e is TimeoutException) {
        error = 'Request timed out. Please retry.';
      } else if (e is FormatException) {
        error = 'Could not complete the request. Check your connection and try again.';
      } else if (e.toString().startsWith('Exception: ')) {
        error = e.toString().substring(11);
      } else {
        error = 'Could not complete the request. Check your connection and try again.';
      }
    } finally {
      if (requestId == _requestId) {
        loading = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    ++_requestId;
    _service.dispose();
    super.dispose();
  }
}
