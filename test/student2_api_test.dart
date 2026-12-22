import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tripmate/services/places_service.dart';
import 'package:tripmate/services/weather_service.dart';

void main() {
  test('places fallback uses another server after HTTP failure', () async {
    int overpassCalls = 0;
    final service = PlacesService(
      client: MockClient((request) async {
        if (request.url.host == 'nominatim.openstreetmap.org') {
          return http.Response('[{"lat":"31.2","lon":"29.9"}]', 200);
        }
        overpassCalls++;
        if (overpassCalls == 1) return http.Response('', 503);
        expect(request.bodyFields['data'], contains('out body center'));
        return http.Response(
          jsonEncode({
            'elements': [
              {
                'type': 'node',
                'id': 123,
                'lat': 31.2,
                'lon': 29.9,
                'tags': {'name': 'Museum', 'tourism': 'museum'},
              },
            ],
          }),
          200,
        );
      }),
    );
    final places = await service.searchPlaces('Alexandria', category: 'museum');
    expect(overpassCalls, 2);
    expect(places.single.id, 'node_123');
    service.dispose();
  });

  test('valid empty place result does not retry every server', () async {
    int overpassCalls = 0;
    final service = PlacesService(
      client: MockClient((request) async {
        if (request.url.host == 'nominatim.openstreetmap.org') {
          return http.Response('[{"lat":"31.2","lon":"29.9"}]', 200);
        }
        overpassCalls++;
        return http.Response('{"elements":[]}', 200);
      }),
    );
    expect(await service.searchPlaces('Alexandria'), isEmpty);
    expect(overpassCalls, 1);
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
