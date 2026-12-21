import 'package:flutter_test/flutter_test.dart';
import 'package:tripmate/models/place_model.dart';
import 'package:tripmate/models/weather_model.dart';

void main() {
  group('PlaceModel', () {
    test('parses a named Overpass place', () {
      final place = PlaceModel.fromOverpass({
        'type': 'node', 'id': 123, 'lat': 31.2, 'lon': 29.9,
        'tags': {'name': 'Library of Alexandria', 'tourism': 'attraction'}
      });
      expect(place.id, 'node_123');
      expect(place.name, 'Library of Alexandria');
      expect(place.category, 'attraction');
      expect(place.latitude, 31.2);
    });
  });

  group('WeatherModel', () {
    test('parses current weather and daily forecast', () {
      final weather = WeatherModel.fromJson(
        city: 'Alexandria', latitude: 31.2, longitude: 29.9,
        current: {
          'temperature_2m': 24, 'apparent_temperature': 25,
          'relative_humidity_2m': 60, 'wind_speed_10m': 12,
          'weather_code': 1,
        },
        daily: {
          'time': ['2026-12-18'],
          'temperature_2m_max': [26],
          'temperature_2m_min': [18],
          'weather_code': [1],
        },
      );
      expect(weather.city, 'Alexandria');
      expect(weather.temperature, 24);
      expect(weather.forecast.single.max, 26);
      expect(weather.condition, 'Partly cloudy');
    });
  });
}
