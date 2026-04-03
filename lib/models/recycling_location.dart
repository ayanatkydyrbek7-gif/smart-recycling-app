import 'package:cloud_firestore/cloud_firestore.dart';

class RecyclingLocation {
  final String id;
  final String name;
  final double latitude;
  final double longitude;
  final List<String> acceptedMaterials;

  RecyclingLocation({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.acceptedMaterials,
  });

  factory RecyclingLocation.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return RecyclingLocation(
      id: doc.id,
      name: (data['name'] ?? '') as String,
      latitude: (data['latitude'] ?? 0).toDouble(),
      longitude: (data['longitude'] ?? 0).toDouble(),
      acceptedMaterials: (data['acceptedMaterials'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}
