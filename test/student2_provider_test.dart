import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:tripmate/models/place_model.dart';
import 'package:tripmate/models/weather_model.dart';
import 'package:tripmate/providers/places_provider.dart';
import 'package:tripmate/providers/weather_provider.dart';
import 'package:tripmate/services/places_service.dart';
import 'package:tripmate/services/weather_service.dart';

class TestPlacesService extends PlacesService {
  final requests = <Completer<List<PlaceModel>>>[];

  @override
  Future<List<PlaceModel>> searchPlaces(
    String city, {
    String category = 'all',
  }) {
    final request = Completer<List<PlaceModel>>();
    requests.add(request);
    return request.future;
  }
}

class TestWeatherService extends WeatherService {
  final requests = <Completer<WeatherModel>>[];

  @override
  Future<WeatherModel> getWeather(String city) {
    final request = Completer<WeatherModel>();
    requests.add(request);
    return request.future;
  }
}

void main() {
  const museum = PlaceModel(
    id: 'node_1',
    name: 'Museum',
    category: 'museum',
    latitude: 31,
    longitude: 29,
  );
  const park = PlaceModel(
    id: 'node_2',
    name: 'Park',
    category: 'park',
    latitude: 31,
    longitude: 29,
  );

  test(
    'latest selected filter wins even when older search finishes last',
    () async {
      final service = TestPlacesService();
      final provider = PlacesProvider(service: service);
      final first = provider.search(
        cityName: 'Alexandria',
        selectedCategory: 'museum',
      );
      final second = provider.search(selectedCategory: 'park');
      service.requests[1].complete([park]);
      await second;
      service.requests[0].complete([museum]);
      await first;
      expect(provider.places.single.id, park.id);
      expect(provider.category, 'park');
      expect(provider.loading, false);
      provider.dispose();
    },
  );

  test('clearing search prevents an old result from returning', () async {
    final service = TestPlacesService();
    final provider = PlacesProvider(service: service);
    final running = provider.search(cityName: 'Alexandria');
    provider.clear();
    service.requests.single.complete([park]);
    await running;
    expect(provider.places, isEmpty);
    expect(provider.loading, false);
    provider.dispose();
  });

  test('timeout shows a readable error and retry clears it', () async {
    final service = TestPlacesService();
    final provider = PlacesProvider(service: service);
    final first = provider.search(cityName: 'Alexandria');
    service.requests.first.completeError(TimeoutException('test timeout'));
    await first;
    expect(provider.error, 'Request timed out. Please retry.');
    final retry = provider.search();
    expect(provider.error, isNull);
    service.requests.last.complete([museum]);
    await retry;
    expect(provider.places.single.id, museum.id);
    provider.dispose();
  });

  test('empty weather search invalidates pending results', () async {
    final service = TestWeatherService();
    final provider = WeatherProvider(service: service);
    final running = provider.load('Alexandria');
    await provider.load('');
    service.requests.single.complete(
      const WeatherModel(
        city: 'Alexandria',
        latitude: 31,
        longitude: 29,
        temperature: 22,
        feelsLike: 22,
        windSpeed: 4,
        humidity: 60,
        weatherCode: 0,
        forecast: [],
      ),
    );
    await running;
    expect(provider.weather, isNull);
    expect(provider.error, 'Enter a city name.');
    provider.dispose();
  });

  test('zero latitude is valid, missing coordinates are not', () {
    expect(
      PlaceModel.fromOverpass({
        'type': 'node',
        'id': 1,
        'lat': 0,
        'lon': 29,
        'tags': {'name': 'Place'},
      }).latitude,
      0,
    );
    expect(
      () => PlaceModel.fromOverpass({'type': 'node', 'id': 1}),
      throwsFormatException,
    );
  });
}
