import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/place_model.dart';

class PlacesService {
  final http.Client client;
  final Map<String, List<double>> _locationCache = {};
  PlacesService({http.Client? client}) : client = client ?? http.Client();

  Future<List<PlaceModel>> searchPlaces(String city, {String category = 'all'}) async {
    final query = city.trim();
    if (query.isEmpty) throw const FormatException('Enter a city to explore.');
    final cacheKey = query.toLowerCase();
    var coordinates = _locationCache[cacheKey];
    if (coordinates == null) {
      final geoUri = Uri.https('nominatim.openstreetmap.org', '/search',
        {'q': query, 'format': 'jsonv2', 'limit': '1'});
      final geoResponse = await client.get(geoUri, headers: _headers)
        .timeout(const Duration(seconds: 15));
      if (geoResponse.statusCode != 200) throw Exception('Location search is unavailable. Please retry.');
      final locations = jsonDecode(geoResponse.body) as List;
      if (locations.isEmpty) throw Exception('We could not find this city. Try another name.');
      final location = locations.first as Map<String, dynamic>;
      coordinates = [double.parse(location['lat'].toString()),
        double.parse(location['lon'].toString())];
      _locationCache[cacheKey] = coordinates;
    }
    final lat = coordinates[0];
    final lon = coordinates[1];
    final filter = switch (category) {
      'museum' => '["tourism"="museum"]',
      'park' => '["leisure"="park"]',
      'restaurant' => '["amenity"="restaurant"]',
      'viewpoint' => '["tourism"="viewpoint"]',
      _ => '["tourism"~"attraction|museum|viewpoint|artwork"]',
    };
    final queryText = '[out:json][timeout:20];(node(around:8000,$lat,$lon)$filter;way(around:8000,$lat,$lon)$filter;relation(around:8000,$lat,$lon)$filter;);out center tags 35;';
    final uri = Uri.https('overpass.private.coffee', '/api/interpreter', {'data': queryText});
    final response = await client.get(uri, headers: _headers).timeout(const Duration(seconds: 25));
    if (response.statusCode != 200) throw Exception('Places service is busy. Please retry in a moment.');
    final contentType = (response.headers['content-type'] ?? '').toLowerCase();

    if (!contentType.contains('json')) {
      final preview = response.body.length > 300
          ? response.body.substring(0, 300)
          : response.body;

      throw FormatException(
        'Overpass returned non-JSON response: $preview',
      );
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final elements = data['elements'] as List? ?? [];
    final places = elements.map((item) => PlaceModel.fromOverpass(item as Map<String, dynamic>))
      .where((place) => place.name != 'Unnamed place').toList();
    final unique = <String, PlaceModel>{};
    for (final place in places) { unique.putIfAbsent(place.id, () => place); }
    return unique.values.toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }
  static const _headers = {'User-Agent': 'TripMateTravelPlanner/1.0 (student project)', 'Accept': 'application/json'};
  void dispose() => client.close();
}
