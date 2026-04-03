import 'package:cloud_firestore/cloud_firestore.dart';

class UserProfile {
  final String id;
  final String name;
  final String email;
  final int points;
  final int level;
  final bool isPremium;
  final String language;
  final DateTime createdAt;

  UserProfile({
    required this.id,
    required this.name,
    required this.email,
    required this.points,
    required this.level,
    required this.isPremium,
    required this.language,
    required this.createdAt,
  });

  factory UserProfile.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return UserProfile(
      id: doc.id,
      name: (data['name'] ?? '') as String,
      email: (data['email'] ?? '') as String,
      points: (data['points'] ?? 0) as int,
      level: (data['level'] ?? 1) as int,
      isPremium: (data['isPremium'] ?? false) as bool,
      language: (data['language'] ?? 'en') as String,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'email': email,
      'points': points,
      'level': level,
      'isPremium': isPremium,
      'language': language,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  UserProfile copyWith({
    String? name,
    String? email,
    int? points,
    int? level,
    bool? isPremium,
    String? language,
  }) {
    return UserProfile(
      id: id,
      name: name ?? this.name,
      email: email ?? this.email,
      points: points ?? this.points,
      level: level ?? this.level,
      isPremium: isPremium ?? this.isPremium,
      language: language ?? this.language,
      createdAt: createdAt,
    );
  }
}
