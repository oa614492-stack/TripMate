class TripBooking {
  final String tripId;
  final int people;
  final double pricePerPerson;
  const TripBooking({
    required this.tripId,
    required this.people,
    required this.pricePerPerson,
  });
  double get total => people * pricePerPerson;
  factory TripBooking.fromJson(Map<String, dynamic> data) => TripBooking(
    tripId: data['tripId'] as String,
    people: data['people'] as int,
    pricePerPerson: (data['pricePerPerson'] as num).toDouble(),
  );
}
