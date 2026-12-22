import 'package:flutter_test/flutter_test.dart';
import 'package:tripmate/models/trip_model.dart';
import 'package:tripmate/services/ai_service.dart';

void main() {
  test('AI catalog contains only available public listings', () {
    final future = DateTime.now().add(const Duration(days: 10));
    final past = DateTime.now().subtract(const Duration(days: 10));
    Trip trip(String name, DateTime date, int capacity, int booked) => Trip(
      id: 'hidden-id',
      name: name,
      destination: 'Cairo',
      country: 'Egypt',
      type: 'Nature',
      ownerId: 'private-owner',
      notes: 'private notes must not be included',
      startDate: date,
      endDate: date,
      budget: 150,
      capacity: capacity,
      bookedCount: booked,
    );
    final result = AiService.publicCatalog([
      trip('Available', future, 15, 2),
      trip('Full', future, 15, 15),
      trip('Past', past, 15, 0),
    ]);
    expect(result, hasLength(1));
    expect(result.first['name'], 'Available');
    expect(result.first['remainingSeats'], 13);
    expect(result.first['pricePerPersonEGP'], 150);
    expect(result.first.containsKey('ownerId'), isFalse);
    expect(result.first.containsKey('notes'), isFalse);
    expect(result.first.containsKey('id'), isFalse);
  });
}
