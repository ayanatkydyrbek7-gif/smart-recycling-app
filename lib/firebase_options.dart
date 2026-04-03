import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError('Web is not configured for Firebase.');
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
      case TargetPlatform.fuchsia:
        throw UnsupportedError('This platform is not configured for Firebase.');
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDNxY9HdJuFOynTNdaZ5R-BuI9v__VqLXI',
    appId: '1:1026216064749:android:cefe0a4f5b70a900fa7ee4',
    messagingSenderId: '1026216064749',
    projectId: 'smart-recycling-app-aca93',
    storageBucket: 'smart-recycling-app-aca93.firebasestorage.app',
  );
}
