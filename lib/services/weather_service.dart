import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/weather_model.dart';

class WeatherService {
  final http.Client client;
  WeatherService({http.Client? client}) : client = client ?? http.Client();

  Future<WeatherModel> getWeather(String city) async {
    final cleanCity = city.trim();
    if (cleanCity.isEmpty) throw const FormatException('Enter a city name.');
    final geoUri = Uri.https('geocoding-api.open-meteo.com', '/v1/search',
      {'name': cleanCity, 'count': '1', 'language': 'en', 'format': 'json'});
    final geoResponse = await client.get(geoUri).timeout(const Duration(seconds: 12));
    if (geoResponse.statusCode != 200) throw Exception('Could not find this city. Please retry.');
    final geoJson = jsonDecode(geoResponse.body) as Map<String, dynamic>;
    final results = geoJson['results'] as List?;
    if (results == null || results.isEmpty) throw Exception('City not found. Try another name.');
    final location = results.first as Map<String, dynamic>;
    return getWeatherForCoordinates(
      city: (location['name'] ?? cleanCity).toString(),
      latitude: (location['latitude'] as num).toDouble(),
      longitude: (location['longitude'] as num).toDouble(),
    );
  }

  Future<WeatherModel> getWeatherForCoordinates({
    required String city, required double latitude, required double longitude,
  }) async {
    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': '$latitude', 'longitude': '$longitude',
      'current': 'temperature_2m,relative_humidity_2m,apparent_temperature,wind_speed_10m,weather_code',
      'daily': 'weather_code,temperature_2m_max,temperature_2m_min',
      'forecast_days': '5', 'timezone': 'auto'});
    final response = await client.get(uri).timeout(const Duration(seconds: 12));
    if (response.statusCode != 200) throw Exception('Weather service is unavailable. Please retry.');
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return WeatherModel.fromJson(city: city, latitude: latitude, longitude: longitude,
      current: data['current'] as Map<String, dynamic>, daily: data['daily'] as Map<String, dynamic>);
  }
  void dispose() => client.close();
}
