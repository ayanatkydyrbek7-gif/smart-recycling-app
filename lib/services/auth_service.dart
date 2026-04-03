import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../models/user_profile.dart';
import 'firestore_service.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  Stream<User?> authState() => _auth.authStateChanges();

  Future<UserCredential> signInWithEmail(String email, String password) async {
    return _auth.signInWithEmailAndPassword(email: email, password: password);
  }

  Future<UserCredential> registerWithEmail(String name, String email, String password) async {
    final cred = await _auth.createUserWithEmailAndPassword(email: email, password: password);
    await _createUserProfile(cred.user!, name);
    return cred;
  }

  Future<UserCredential> signInWithGoogle() async {
    final account = await _googleSignIn.signIn();
    if (account == null) {
      throw FirebaseAuthException(code: 'google-sign-in-cancelled', message: 'Sign in cancelled');
    }
    final auth = await account.authentication;
    final credential = GoogleAuthProvider.credential(
      accessToken: auth.accessToken,
      idToken: auth.idToken,
    );
    final userCred = await _auth.signInWithCredential(credential);

    if (userCred.additionalUserInfo?.isNewUser == true) {
      await _createUserProfile(userCred.user!, userCred.user?.displayName ?? 'Eco User');
    }

    return userCred;
  }

  Future<void> signOut() async {
    await _googleSignIn.signOut();
    await _auth.signOut();
  }

  Future<void> _createUserProfile(User user, String name) async {
    final profile = UserProfile(
      id: user.uid,
      name: name,
      email: user.email ?? '',
      points: 0,
      level: 1,
      isPremium: false,
      language: 'en',
      createdAt: DateTime.now(),
    );

    final doc = _db.collection(FirestoreService.usersCollection).doc(user.uid);
    await doc.set(profile.toMap(), SetOptions(merge: true));
  }
}
