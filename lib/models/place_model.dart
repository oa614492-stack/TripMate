class PlaceModel {
  final String id, name, category;
  final double latitude, longitude;
  final String? address;
  const PlaceModel({required this.id, required this.name, required this.category,
    required this.latitude, required this.longitude, this.address});

  factory PlaceModel.fromOverpass(Map<String, dynamic> json) {
    final tags = Map<String, dynamic>.from(json['tags'] ?? {});
    final center = json['center'] as Map<String, dynamic>?;
    final lat = (json['lat'] ?? center?['lat'] ?? 0) as num;
    final lon = (json['lon'] ?? center?['lon'] ?? 0) as num;
    final category = (tags['tourism'] ?? tags['leisure'] ?? tags['amenity'] ?? 'attraction').toString();
    final addressParts = [tags['addr:street'], tags['addr:city']]
      .where((part) => part != null && part.toString().isNotEmpty).join(', ');
    return PlaceModel(id: '${json['type']}_${json['id']}',
      name: (tags['name'] ?? 'Unnamed place').toString(), category: category,
      latitude: lat.toDouble(), longitude: lon.toDouble(),
      address: addressParts.isEmpty ? null : addressParts);
  }
  factory PlaceModel.fromFirestore(String id, Map<String, dynamic> data) => PlaceModel(
    id: id, name: data['name'] as String? ?? 'Saved place',
    category: data['category'] as String? ?? 'attraction',
    latitude: (data['latitude'] as num?)?.toDouble() ?? 0,
    longitude: (data['longitude'] as num?)?.toDouble() ?? 0,
    address: data['address'] as String?);
  Map<String, dynamic> toJson() => {'name': name, 'category': category,
    'latitude': latitude, 'longitude': longitude, 'address': address,
    'savedAt': DateTime.now().toUtc().toIso8601String()};
  String get categoryLabel {
    switch (category) {
      case 'museum': return 'Museum';
      case 'park': return 'Park';
      case 'restaurant': return 'Restaurant';
      case 'viewpoint': return 'Viewpoint';
      case 'artwork': return 'Art & culture';
      default: return 'Attraction';
    }
  }
}
