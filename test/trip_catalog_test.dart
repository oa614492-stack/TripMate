import 'package:flutter_test/flutter_test.dart';
import 'package:tripmate/models/trip_model.dart';

void main() {
  final trip = Trip(
    id: '1',
    name: 'Pyramids adventure',
    destination: 'Giza, Cairo',
    country: 'Egypt',
    type: 'Safari',
    notes: 'Visit the desert',
    startDate: DateTime(2027, 1, 1),
    endDate: DateTime(2027, 1, 3),
    budget: 1500,
  );
  test('search by name, country, city, landmark, description and type', () {
    for (final query in [
      'pyramids',
      'EGYPT',
      'Cairo',
      'Giza',
      'desert',
      'Safari',
      'Cairo Egypt',
      'سفاري',
    ]) {
      expect(trip.matches(query), isTrue, reason: query);
    }
    expect(trip.matches('Paris'), isFalse);
    expect(trip.matches('Egypt', category: 'Beach'), isFalse);
    expect(trip.matches('Egypt', category: 'Safari'), isTrue);
  });
  test('trip round trip and price', () {
    final restored = Trip.fromFirestore('1', trip.toJson());
    expect(restored.country, 'Egypt');
    expect(restored.type, 'Safari');
    expect(restored.budget, 1500);
    expect(restored.days, 3);
  });
  test('capacity and booked seats calculate availability', () {
    final withCapacity = trip.copyWith(capacity: 15, bookedCount: 12);
    expect(withCapacity.remaining, 3);
    expect(withCapacity.copyWith(bookedCount: 15).remaining, 0);
    expect(withCapacity.toJson()['capacity'], 15);
    expect(withCapacity.toJson().containsKey('bookedCount'), false);
  });
}
