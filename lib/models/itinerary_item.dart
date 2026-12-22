import 'package:cloud_firestore/cloud_firestore.dart';

class ItineraryItem {
  final String id;
  final String title;
  final DateTime date;
  final int? timeMinutes;
  final String? notes;
  final String? placeId;
  final String? placeName;
  final double? latitude;
  final double? longitude;

  const ItineraryItem({
    required this.id,
    required this.title,
    required this.date,
    this.timeMinutes,
    this.notes,
    this.placeId,
    this.placeName,
    this.latitude,
    this.longitude,
  });

  String? get timeLabel {
    final t = timeMinutes;
    if (t == null) return null;
    final h = (t ~/ 60).toString().padLeft(2, '0');
    final m = (t % 60).toString().padLeft(2, '0');
    return '$h:$m';
  }

  factory ItineraryItem.fromFirestore(String id, Map<String, dynamic> data) =>
      ItineraryItem(
        id: id,
        title: data['title'] as String? ?? '',
        date: (data['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
        timeMinutes: (data['timeMinutes'] as num?)?.toInt(),
        notes: data['notes'] as String?,
        placeId: data['placeId'] as String?,
        placeName: data['placeName'] as String?,
        latitude: (data['latitude'] as num?)?.toDouble(),
        longitude: (data['longitude'] as num?)?.toDouble(),
      );

  Map<String, dynamic> toJson() => {
    'title': title,
    'date': Timestamp.fromDate(date),
    'timeMinutes': timeMinutes,
    'notes': notes,
    'placeId': placeId,
    'placeName': placeName,
    'latitude': latitude,
    'longitude': longitude,
  };
}