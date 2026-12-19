import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;

/// Default [FirebaseOptions] configured for the AquaPure Firebase project.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return _aquapureOptions;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
        return _aquapureOptions;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions _aquapureOptions = FirebaseOptions(
    apiKey: 'AIzaSyBxI4vA2s_7MavFPCN3sEpYji9NVW15p1M',
    appId: '1:662385007849:web:16c5f3a18ebb1908416478',
    messagingSenderId: '662385007849',
    projectId: 'aquapure-16fa3',
    authDomain: 'firebaseapp.com',
    storageBucket: 'aquapure-16fa3.firebasestorage.app',
  );
}
