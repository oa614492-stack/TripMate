class PlaceModel {
  final String id, name, category;
  final double latitude, longitude;
  final String? address, description, openingHours;
  const PlaceModel({
    required this.id,
    required this.name,
    required this.category,
    required this.latitude,
    required this.longitude,
    this.address,
    this.description,
    this.openingHours,
  });

  factory PlaceModel.fromOverpass(Map<String, dynamic> json) {
    final tags = Map<String, dynamic>.from(json['tags'] ?? {});
    final center = json['center'] as Map<String, dynamic>?;
    final lat = json['lat'] ?? center?['lat'];
    final lon = json['lon'] ?? center?['lon'];
    if (lat is! num || lon is! num || lat.abs() > 90 || lon.abs() > 180) {
      throw const FormatException('Invalid place coordinates.');
    }
    final category =
        (tags['tourism'] ?? tags['leisure'] ?? tags['amenity'] ?? 'attraction')
            .toString();
    final addressParts = [
      tags['addr:street'],
      tags['addr:city'],
    ].where((part) => part != null && part.toString().isNotEmpty).join(', ');
    return PlaceModel(
      id: '${json['type']}_${json['id']}',
      name: (tags['name'] ?? 'Unnamed place').toString(),
      category: category,
      latitude: lat.toDouble(),
      longitude: lon.toDouble(),
      address: addressParts.isEmpty ? null : addressParts,
      description: tags['description']?.toString(),
      openingHours: tags['opening_hours']?.toString(),
    );
  }

  factory PlaceModel.fromGeoapify(Map<String, dynamic> feature) {
    final properties = feature['properties'];
    if (properties is! Map<String, dynamic>) {
      throw const FormatException('Invalid place properties.');
    }
    final name = properties['name'];
    final lat = properties['lat'];
    final lon = properties['lon'];
    final placeId = properties['place_id'];
    if (name is! String ||
        name.trim().isEmpty ||
        lat is! num ||
        lon is! num ||
        !lat.isFinite ||
        !lon.isFinite ||
        lat.abs() > 90 ||
        lon.abs() > 180 ||
        placeId is! String ||
        placeId.isEmpty) {
      throw const FormatException('Incomplete place.');
    }

    final categories = properties['categories'];
    final values = categories is List
        ? categories.whereType<String>().toList()
        : <String>[];
    bool has(String category) => values.any(
      (value) => value == category || value.startsWith('$category.'),
    );

    String category = 'attraction';
    if (has('entertainment.museum')) {
      category = 'museum';
    } else if (has('leisure.park.garden')) {
      category = 'garden';
    } else if (has('leisure.park')) {
      category = 'park';
    } else if (has('catering.restaurant')) {
      category = 'restaurant';
    } else if (has('catering.cafe')) {
      category = 'cafe';
    } else if (has('tourism.attraction.viewpoint')) {
      category = 'viewpoint';
    } else if (has('tourism.attraction.artwork')) {
      category = 'artwork';
    }

    final datasource = properties['datasource'];
    final raw = datasource is Map ? datasource['raw'] : null;
    final osmType = raw is Map ? raw['osm_type']?.toString() : null;
    final osmId = raw is Map ? raw['osm_id']?.toString() : null;
    const osmTypes = {
      'n': 'node',
      'w': 'way',
      'r': 'relation',
      'node': 'node',
      'way': 'way',
      'relation': 'relation',
    };
    // Preserve the old favorite ID whenever the original OSM ID is available.
    final id =
        osmTypes.containsKey(osmType) &&
            osmId != null &&
            RegExp(r'^\d+$').hasMatch(osmId)
        ? '${osmTypes[osmType]}_$osmId'
        : 'geo_$placeId';
    if (id.contains('/') || id.length > 1400) {
      throw const FormatException('Invalid place ID.');
    }
    String? text(dynamic value) =>
        value is String && value.trim().isNotEmpty ? value.trim() : null;
    return PlaceModel(
      id: id,
      name: name.trim(),
      category: category,
      latitude: lat.toDouble(),
      longitude: lon.toDouble(),
      address: text(properties['formatted']),
      description:
          text(properties['description']) ??
          (raw is Map ? text(raw['description']) : null),
      openingHours:
          text(properties['opening_hours']) ??
          (raw is Map ? text(raw['opening_hours']) : null),
    );
  }
  factory PlaceModel.fromFirestore(String id, Map<String, dynamic> data) =>
      PlaceModel(
        id: id,
        name: data['name'] as String? ?? 'Saved place',
        category: data['category'] as String? ?? 'attraction',
        latitude: (data['latitude'] as num?)?.toDouble() ?? 0,
        longitude: (data['longitude'] as num?)?.toDouble() ?? 0,
        address: data['address'] as String?,
        description: data['description'] as String?,
        openingHours: data['openingHours'] as String?,
      );
  Map<String, dynamic> toJson() => {
    'name': name,
    'category': category,
    'latitude': latitude,
    'longitude': longitude,
    'address': address,
    'description': description,
    'openingHours': openingHours,
    'savedAt': DateTime.now().toUtc().toIso8601String(),
  };
  String get categoryLabel {
    switch (category) {
      case 'museum':
        return 'Museum';
      case 'park':
        return 'Park';
      case 'garden':
        return 'Garden';
      case 'restaurant':
        return 'Restaurant';
      case 'cafe':
        return 'Cafe';
      case 'viewpoint':
        return 'Viewpoint';
      case 'artwork':
        return 'Art & culture';
      default:
        return 'Attraction';
    }
  }
}
