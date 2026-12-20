import 'package:flutter/foundation.dart';
import '../models/weather_model.dart';
import '../services/weather_service.dart';

class WeatherProvider extends ChangeNotifier {
  final WeatherService _service;
  WeatherProvider({WeatherService? service}) : _service = service ?? WeatherService();
  WeatherModel? weather;
  bool loading = false;
  String? error;
  String city = 'Alexandria';

  Future<void> load(String value) async {
    city = value.trim(); loading = true; error = null; notifyListeners();
    try { weather = await _service.getWeather(city); }
    catch (e) { error = e.toString().replaceFirst('Exception: ', ''); }
    finally { loading = false; notifyListeners(); }
  }
  Future<void> loadCoordinates({required String city, required double latitude, required double longitude}) async {
    this.city = city;
    loading = true; error = null; notifyListeners();
    try {
      weather = await _service.getWeatherForCoordinates(city: city, latitude: latitude, longitude: longitude);
    } catch (e) {
      error = e.toString().replaceFirst('Exception: ', '');
    } finally {
      loading = false; notifyListeners();
    }
  }

  @override
  void dispose() { _service.dispose(); super.dispose(); }
}
