import 'package:flutter_test/flutter_test.dart';
import 'package:tripmate/models/place_model.dart';

void main() {
  group('PlaceModel', () {
    test('creates a stable OpenStreetMap ID for a node', () {
      final place = PlaceModel.fromOverpass({
        'type': 'node',
        'id': 12345,
        'lat': 48.8584,
        'lon': 2.2945,
        'tags': {
          'name': 'Eiffel Tower',
          'tourism': 'attraction',
          'addr:city': 'Paris',
        },
      });

      expect(place.id, 'node_12345');
      expect(place.name, 'Eiffel Tower');
      expect(place.latitude, 48.8584);
      expect(place.longitude, 2.2945);
    });

    test('uses the center coordinates for a way', () {
      final place = PlaceModel.fromOverpass({
        'type': 'way',
        'id': 987,
        'center': {'lat': 41.8902, 'lon': 12.4922},
        'tags': {'name': 'Colosseum', 'historic': 'yes'},
      });

      expect(place.id, 'way_987');
      expect(place.latitude, 41.8902);
      expect(place.longitude, 12.4922);
    });
  });
}
