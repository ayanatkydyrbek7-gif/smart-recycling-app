import 'package:cloud_firestore/cloud_firestore.dart';

class RecyclingLog {
  final String id;
  final String userId;
  final String imageUrl;
  final String wasteType;
  final double confidence;
  final DateTime timestamp;

  RecyclingLog({
    required this.id,
    required this.userId,
    required this.imageUrl,
    required this.wasteType,
    required this.confidence,
    required this.timestamp,
  });

  factory RecyclingLog.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return RecyclingLog(
      id: doc.id,
      userId: (data['userId'] ?? '') as String,
      imageUrl: (data['imageUrl'] ?? '') as String,
      wasteType: (data['wasteType'] ?? '') as String,
      confidence: (data['confidence'] ?? 0.0).toDouble(),
      timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'imageUrl': imageUrl,
      'wasteType': wasteType,
      'confidence': confidence,
      'timestamp': Timestamp.fromDate(timestamp),
    };
  }
}
