import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/place_model.dart';

class PlacesService {
  final http.Client client;
  final String apiKey;
  final _locationCache = <String, Map<String, dynamic>>{};

  PlacesService({
    http.Client? client,
    this.apiKey = const String.fromEnvironment('GEOAPIFY_API_KEY'),
  }) : client = client ?? http.Client();

  Future<List<PlaceModel>> searchPlaces(
    String city, {
    String category = 'all',
  }) async {
    final query = city.trim();
    if (query.isEmpty) {
      throw Exception('Enter a city or destination to explore.');
    }
    if (apiKey.trim().isEmpty) {
      throw Exception('Geoapify API key is missing. Check app configuration.');
    }

    final location = await _geocode(query);
    final lat = location['lat'] as num;
    final lon = location['lon'] as num;
    final placeId = location['place_id'] as String?;
    final countryCode = location['country_code'] as String?;
    final isCountry = location['result_type'] == 'country';

    // Search a whole country when the user enters a country name.
    // Otherwise use the city boundary, or a nearby circle as a fallback.
    final filter = isCountry && countryCode != null && countryCode.isNotEmpty
        ? 'countrycode:$countryCode'
        : placeId != null && placeId.isNotEmpty
        ? 'place:$placeId'
        : 'circle:$lon,$lat,20000';

    final data = await _get('/v2/places', {
      'categories': _categoriesFor(category),
      'filter': filter,
      if (!isCountry) 'bias': 'proximity:$lon,$lat',
      'limit': '60',
      'lang': 'en',
    });
    final features = data['features'];
    if (features is! List) {
      throw const FormatException('Invalid places response.');
    }

    final places = <String, PlaceModel>{};
    for (final feature in features) {
      if (feature is! Map<String, dynamic>) continue;
      try {
        final place = PlaceModel.fromGeoapify(feature);
        places.putIfAbsent(place.id, () => place);
      } on FormatException {
        // Ignore incomplete records, not the entire search.
      }
    }
    // Keep the API's ordering rather than sorting alphabetically.
    return places.values.take(40).toList();
  }

  Future<Map<String, dynamic>> _geocode(String query) async {
    final key = query.toLowerCase();
    final cached = _locationCache[key];
    if (cached != null) return cached;

    final data = await _get('/v1/geocode/search', {
      'text': query,
      'format': 'json',
      'limit': '5',
      'lang': 'en',
      'bias': 'countrycode:none',
    });
    final results = data['results'];
    if (results is! List) {
      throw const FormatException('Invalid geocoding response.');
    }
    for (final item in results) {
      if (item is! Map<String, dynamic>) continue;
      if (item['lat'] is! num || item['lon'] is! num) continue;
      final type = item['result_type'];
      if (type != 'country' &&
          type != 'state' &&
          type != 'county' &&
          type != 'city' &&
          type != 'district' &&
          type != 'suburb' &&
          type != 'postcode') {
        continue;
      }
      _locationCache[key] = item;
      return item;
    }
    throw Exception('Destination not found. Try a city name with its country.');
  }

  Future<Map<String, dynamic>> _get(
    String path,
    Map<String, String> params,
  ) async {
    final uri = Uri.https('api.geoapify.com', path, {
      ...params,
      'apiKey': apiKey.trim(),
    });
    final response = await client
        .get(uri, headers: {'Accept': 'application/json'})
        .timeout(const Duration(seconds: 12));
    switch (response.statusCode) {
      case 200:
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        if (data is Map<String, dynamic>) return data;
        throw const FormatException('Invalid API response.');
      case 401:
      case 403:
        throw Exception('Geoapify API key is invalid or restricted.');
      case 429:
        throw Exception('Places search limit reached. Try again later.');
      default:
        throw Exception(
          'Places services are temporarily unavailable. Check your internet connection and retry.',
        );
    }
  }

  String _categoriesFor(String category) {
    switch (category) {
      case 'museum':
        return 'entertainment.museum,entertainment.culture.arts_centre,entertainment.culture.gallery';
      case 'park':
        return 'leisure.park';
      case 'restaurant':
        return 'catering.restaurant,catering.cafe';
      case 'viewpoint':
        return 'tourism.attraction.viewpoint';
      default:
        return 'tourism.sights,tourism.attraction,entertainment.museum,leisure.park,entertainment.zoo,entertainment.aquarium,entertainment.theme_park';
    }
  }

  void dispose() => client.close();
}
