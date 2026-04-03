import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:uuid/uuid.dart';

class StorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final Uuid _uuid = const Uuid();

  Future<String> uploadRecyclingImage(File file, String uid) async {
    final fileId = _uuid.v4();
    final ref = _storage.ref().child('recycling/$uid/$fileId.jpg');
    await ref.putFile(file);
    return ref.getDownloadURL();
  }
}
