import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tripmate/services/places_service.dart';
import 'package:tripmate/services/weather_service.dart';

http.Response location({String type = 'city'}) => http.Response(
  jsonEncode({
    'results': [
      {
        'lat': 31.2,
        'lon': 29.9,
        'place_id': 'boundary',
        'country_code': 'eg',
        'result_type': type,
      },
    ],
  }),
  200,
);

Map<String, dynamic> museum() => {
  'properties': {
    'name': 'Museum',
    'lat': 31.2,
    'lon': 29.9,
    'place_id': 'geo123',
    'formatted': 'Alexandria, Egypt',
    'categories': ['entertainment.museum'],
    'datasource': {
      'raw': {'osm_type': 'n', 'osm_id': 123},
    },
  },
};

void main() {
  test(
    'city search filters by boundary, preserves favorite IDs and deduplicates',
    () async {
      var geocodeCalls = 0;
      final service = PlacesService(
        apiKey: 'test',
        client: MockClient((request) async {
          expect(request.url.host, 'api.geoapify.com');
          expect(request.url.queryParameters['apiKey'], 'test');
          if (request.url.path == '/v1/geocode/search') {
            geocodeCalls++;
            expect(request.url.queryParameters['text'], 'Alexandria, Egypt');
            return location();
          }
          expect(request.url.path, '/v2/places');
          expect(request.url.queryParameters['filter'], 'place:boundary');
          expect(
            request.url.queryParameters['categories'],
            contains('entertainment.museum'),
          );
          return http.Response(
            jsonEncode({
              'features': [
                museum(),
                museum(),
                {'properties': {}},
              ],
            }),
            200,
          );
        }),
      );
      final places = await service.searchPlaces(
        'Alexandria, Egypt',
        category: 'museum',
      );
      expect(places.single.id, 'node_123');
      expect(places.single.category, 'museum');
      expect(places.single.address, 'Alexandria, Egypt');
      await service.searchPlaces('Alexandria, Egypt', category: 'museum');
      expect(geocodeCalls, 1);
      service.dispose();
    },
  );

  test('country search filters the country, not a small radius', () async {
    final service = PlacesService(
      apiKey: 'test',
      client: MockClient((request) async {
        if (request.url.path == '/v1/geocode/search') {
          return location(type: 'country');
        }
        expect(request.url.queryParameters['filter'], 'countrycode:eg');
        expect(request.url.queryParameters['categories'], 'leisure.park');
        expect(request.url.queryParameters.containsKey('bias'), false);
        return http.Response('{"features":[]}', 200);
      }),
    );
    expect(await service.searchPlaces('Egypt', category: 'park'), isEmpty);
    service.dispose();
  });

  test('missing key avoids making a request', () async {
    final service = PlacesService(
      apiKey: '',
      client: MockClient((_) async {
        fail('API must not be called without key');
      }),
    );
    await expectLater(service.searchPlaces('Cairo'), throwsException);
    service.dispose();
  });

  test('invalid JSON is an error, not empty results', () async {
    final service = PlacesService(
      apiKey: 'test',
      client: MockClient((request) async {
        if (request.url.path == '/v1/geocode/search') return location();
        return http.Response('<html>error</html>', 200);
      }),
    );
    await expectLater(service.searchPlaces('Cairo'), throwsFormatException);
    service.dispose();
  });

  test('rate limit is reported without retrying every server', () async {
    var calls = 0;
    final service = PlacesService(
      apiKey: 'test',
      client: MockClient((request) async {
        calls++;
        if (request.url.path == '/v1/geocode/search') return location();
        return http.Response('{}', 429);
      }),
    );
    await expectLater(
      service.searchPlaces('Cairo'),
      throwsA(predicate((e) => e.toString().contains('limit reached'))),
    );
    expect(calls, 2);
    service.dispose();
  });

  test(
    'weather city not found is handled without requesting forecast',
    () async {
      final service = WeatherService(
        client: MockClient((request) async {
          expect(request.url.host, 'geocoding-api.open-meteo.com');
          return http.Response('{}', 200);
        }),
      );
      await expectLater(service.getWeather('NotARealCity'), throwsException);
      service.dispose();
    },
  );
}
