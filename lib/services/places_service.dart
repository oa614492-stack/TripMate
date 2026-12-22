import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/place_model.dart';

class PlacesService {
  final http.Client client;
  final Map<String, List<double>> _locationCache = {};

  PlacesService({http.Client? client}) : client = client ?? http.Client();

  static const _overpassEndpoints = <String>[
    'https://overpass-api.de/api/interpreter',
    'https://overpass.kumi.systems/api/interpreter',
    'https://overpass.private.coffee/api/interpreter',
  ];

  static const _headers = <String, String>{
    'User-Agent': 'TripMateTravelPlanner/1.1 (Flutter student project)',
    'Accept': 'application/json',
  };

  Future<List<PlaceModel>> searchPlaces(
    String city, {
    String category = 'all',
  }) async {
    final query = city.trim();
    if (query.isEmpty) {
      throw const FormatException('Enter a city or destination to explore.');
    }

    List<double> coordinates;
    try {
      coordinates = await _geocode(query);
    } catch (error) {
      if (error.toString().contains('Destination not found')) rethrow;
      coordinates = await _geocodeCityFallback(query);
    }
    final lat = coordinates[0];
    final lon = coordinates[1];
    final filters = _filtersFor(category);
    final queryText =
        '''
[out:json][timeout:15];
(
${filters.map((f) => 'node(around:20000,$lat,$lon)$f;').join('\n')}
${filters.map((f) => 'way(around:20000,$lat,$lon)$f;').join('\n')}
${filters.map((f) => 'relation(around:20000,$lat,$lon)$f;').join('\n')}
);
out body center 80;
''';

    Object? lastError;
    for (final endpoint in _overpassEndpoints) {
      try {
        final uri = Uri.parse(endpoint);
        final response = await client
            .post(uri, headers: _headers, body: {'data': queryText})
            .timeout(const Duration(seconds: 18));
        if (response.statusCode != 200) {
          lastError = Exception(
            'Places server returned ${response.statusCode}.',
          );
          continue;
        }

        final decoded = jsonDecode(utf8.decode(response.bodyBytes));
        if (decoded is! Map<String, dynamic> || decoded['elements'] is! List) {
          lastError = const FormatException('Invalid places response.');
          continue;
        }

        final unique = <String, PlaceModel>{};
        for (final item in decoded['elements'] as List) {
          if (item is! Map<String, dynamic>) continue;
          try {
            final place = PlaceModel.fromOverpass(item);
            if (place.name.trim().isEmpty || place.name == 'Unnamed place') {
              continue;
            }
            unique.putIfAbsent(place.id, () => place);
          } catch (_) {
            // Skip malformed individual OSM elements.
          }
        }
        return unique.values.toList()..sort(
          (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        );
      } catch (error) {
        lastError = error;
      }
    }

    if (lastError is TimeoutException) throw lastError;
    if (lastError is FormatException) throw lastError;
    throw Exception(
      'Places services are temporarily unavailable. Check your internet connection and retry.',
    );
  }

  Future<List<double>> _geocode(String query) async {
    final key = query.toLowerCase();
    final cached = _locationCache[key];
    if (cached != null) return cached;

    final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
      'q': query,
      'format': 'jsonv2',
      'limit': '1',
      'addressdetails': '1',
    });
    final response = await client
        .get(uri, headers: _headers)
        .timeout(const Duration(seconds: 12));
    if (response.statusCode != 200) {
      throw Exception('Could not search for this destination. Please retry.');
    }

    final locations = jsonDecode(utf8.decode(response.bodyBytes));
    if (locations is! List || locations.isEmpty) {
      throw Exception(
        'Destination not found. Try a city name with its country.',
      );
    }
    final location = locations.first as Map<String, dynamic>;
    final result = <double>[
      double.parse(location['lat'].toString()),
      double.parse(location['lon'].toString()),
    ];
    _locationCache[key] = result;
    return result;
  }

  Future<List<double>> _geocodeCityFallback(String query) async {
    final uri = Uri.https('geocoding-api.open-meteo.com', '/v1/search', {
      'name': query,
      'count': '1',
      'language': 'en',
      'format': 'json',
    });
    final response = await client.get(uri).timeout(const Duration(seconds: 12));
    if (response.statusCode != 200) {
      throw Exception('Could not search for this destination. Please retry.');
    }
    final data = jsonDecode(utf8.decode(response.bodyBytes));
    final results = data['results'] as List?;
    if (results == null || results.isEmpty) {
      throw Exception('Could not search for this destination. Please retry.');
    }
    final location = results.first;
    final result = [
      (location['latitude'] as num).toDouble(),
      (location['longitude'] as num).toDouble(),
    ];
    _locationCache[query.toLowerCase()] = result;
    return result;
  }

  List<String> _filtersFor(String category) {
    switch (category) {
      case 'museum':
        return ['["tourism"="museum"]', '["amenity"="arts_centre"]'];
      case 'park':
        return ['["leisure"="park"]', '["leisure"="garden"]'];
      case 'restaurant':
        return ['["amenity"="restaurant"]', '["amenity"="cafe"]'];
      case 'viewpoint':
        return ['["tourism"="viewpoint"]'];
      default:
        return [
          '["tourism"~"attraction|museum|viewpoint|artwork|gallery|zoo|aquarium|theme_park"]',
          '["leisure"~"park|garden"]',
          '["historic"]',
          '["amenity"~"restaurant|cafe"]',
        ];
    }
  }

  void dispose() => client.close();
}
