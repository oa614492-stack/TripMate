import 'package:cloud_firestore/cloud_firestore.dart';

const tripTypes = [
  'Safari',
  'Beach',
  'Adventure',
  'Cultural',
  'City tour',
  'Nature',
  'Camping',
  'Cruise',
  'Relaxation',
  'Other',
];
const tripTypeArabic = [
  'سفاري',
  'شاطئ',
  'مغامرة',
  'ثقافية',
  'جولة مدينة',
  'طبيعة',
  'تخييم',
  'رحلة بحرية',
  'استجمام',
  'أخرى',
];

class Trip {
  final String id;
  final String name;
  final String destination;
  final String country;
  final String type;
  final String ownerId;
  final DateTime startDate;
  final DateTime endDate;
  final double budget;
  final int capacity;
  final int bookedCount;
  final String? notes;
  final DateTime? createdAt;

  const Trip({
    required this.id,
    required this.name,
    required this.destination,
    this.country = '',
    this.type = 'Other',
    this.ownerId = '',
    required this.startDate,
    required this.endDate,
    required this.budget,
    this.capacity = 0,
    this.bookedCount = 0,
    this.notes,
    this.createdAt,
  });

  String get location =>
      [destination, country].where((s) => s.isNotEmpty).join(', ');

  bool matches(String query, {String? category}) {
    if (category != null && type != category) return false;
    final index = tripTypes.indexOf(type);
    final text =
        '$name $destination $country $type ${index < 0 ? '' : tripTypeArabic[index]} ${notes ?? ''}'
            .toLowerCase();
    return query
        .toLowerCase()
        .trim()
        .split(RegExp(r'\s+'))
        .every(text.contains);
  }

  int get remaining => (capacity - bookedCount).clamp(0, capacity);

  int get days => endDate.difference(startDate).inDays + 1;

  bool get isPast {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return endDate.isBefore(today);
  }

  factory Trip.fromFirestore(String id, Map<String, dynamic> data) => Trip(
    id: id,
    name: data['name'] as String? ?? '',
    destination: data['destination'] as String? ?? '',
    country: data['country'] as String? ?? '',
    type: data['type'] as String? ?? 'Other',
    ownerId: data['ownerId'] as String? ?? '',
    startDate: (data['startDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
    endDate: (data['endDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
    budget: (data['budget'] as num?)?.toDouble() ?? 0,
    capacity: (data['capacity'] as num?)?.toInt() ?? 0,
    bookedCount: (data['bookedCount'] as num?)?.toInt() ?? 0,
    notes: data['notes'] as String?,
    createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    'destination': destination,
    'country': country,
    'type': type,
    'startDate': Timestamp.fromDate(startDate),
    'endDate': Timestamp.fromDate(endDate),
    'budget': budget,
    'capacity': capacity,
    'notes': notes,
  };

  Trip copyWith({
    String? name,
    String? destination,
    String? country,
    String? type,
    String? ownerId,
    DateTime? startDate,
    DateTime? endDate,
    double? budget,
    int? capacity,
    int? bookedCount,
    String? notes,
  }) => Trip(
    id: id,
    name: name ?? this.name,
    destination: destination ?? this.destination,
    country: country ?? this.country,
    type: type ?? this.type,
    ownerId: ownerId ?? this.ownerId,
    startDate: startDate ?? this.startDate,
    endDate: endDate ?? this.endDate,
    budget: budget ?? this.budget,
    capacity: capacity ?? this.capacity,
    bookedCount: bookedCount ?? this.bookedCount,
    notes: notes ?? this.notes,
    createdAt: createdAt,
  );
}
