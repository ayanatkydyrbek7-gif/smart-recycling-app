import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/recycling_location.dart';
import '../models/recycling_log.dart';
import '../models/user_profile.dart';

class FirestoreService {
  static const String usersCollection = 'Users';
  static const String logsCollection = 'RecyclingLogs';
  static const String locationsCollection = 'RecyclingLocations';

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Stream<UserProfile> userProfileStream(String uid) {
    return _db.collection(usersCollection).doc(uid).snapshots().map((doc) => UserProfile.fromDoc(doc));
  }

  Stream<List<RecyclingLog>> userLogsStream(String uid) {
    return _db
        .collection(logsCollection)
        .where('userId', isEqualTo: uid)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(RecyclingLog.fromDoc).toList());
  }

  Stream<List<RecyclingLocation>> locationsStream({String? materialFilter}) {
    Query<Map<String, dynamic>> query = _db.collection(locationsCollection);
    if (materialFilter != null && materialFilter.isNotEmpty && materialFilter != 'all') {
      query = query.where('acceptedMaterials', arrayContains: materialFilter);
    }
    return query.snapshots().map((snap) => snap.docs.map(RecyclingLocation.fromDoc).toList());
  }

  Future<void> createLog(RecyclingLog log) async {
    await _db.collection(logsCollection).add(log.toMap());
  }

  Future<void> deleteLog(String logId) async {
    await _db.collection(logsCollection).doc(logId).delete();
  }

  Future<void> updateUserPoints(String uid, int pointsDelta) async {
    final doc = _db.collection(usersCollection).doc(uid);
    await _db.runTransaction((tx) async {
      final snapshot = await tx.get(doc);
      final currentPoints = (snapshot.data()?['points'] ?? 0) as int;
      final currentLevel = (snapshot.data()?['level'] ?? 1) as int;
      final newPoints = currentPoints + pointsDelta;
      final newLevel = _calculateLevel(newPoints, currentLevel);
      tx.update(doc, {'points': newPoints, 'level': newLevel});
    });
  }

  Future<void> updatePremium(String uid, bool isPremium) async {
    await _db.collection(usersCollection).doc(uid).update({'isPremium': isPremium});
  }

  Future<void> updateUserName(String uid, String name) async {
    await _db.collection(usersCollection).doc(uid).update({'name': name});
  }

  Future<void> updateUserLanguage(String uid, String language) async {
    await _db.collection(usersCollection).doc(uid).update({'language': language});
  }

  int _calculateLevel(int points, int currentLevel) {
    final targetLevel = (points ~/ 100) + 1;
    return targetLevel > currentLevel ? targetLevel : currentLevel;
  }
}
