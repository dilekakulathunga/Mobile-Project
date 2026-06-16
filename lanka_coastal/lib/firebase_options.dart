import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Default [FirebaseOptions] for use with your Firebase apps.
///
/// Example:
/// ```dart
/// import 'firebase_options.dart';
/// // ...
/// await Firebase.initializeApp(
///   options: DefaultFirebaseOptions.currentPlatform,
/// );
/// ```
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyD4pzam4FPvvIocdW56h-MGoRj9Nd5duqM',
    appId: '1:357952218191:android:f57b5986260411ac90763a',
    messagingSenderId: '357952218191',
    projectId: 'beach-app-b1d7b',
    storageBucket: 'beach-app-b1d7b.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyBg6Mahz-3kB1XindRL7mbwXtgLCJlxJq4',
    appId: '1:357952218191:ios:dd45fbd0a1f4dc1490763a',
    messagingSenderId: '357952218191',
    projectId: 'beach-app-b1d7b',
    storageBucket: 'beach-app-b1d7b.firebasestorage.app',
    iosBundleId: 'com.lankacoastal.lankaCoastal',
  );

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyD4pzam4FPvvIocdW56h-MGoRj9Nd5duqM',
    appId: '1:357952218191:web:d2e67a4d5e6f7a8b9c0d1e',
    messagingSenderId: '357952218191',
    projectId: 'beach-app-b1d7b',
    authDomain: 'beach-app-b1d7b.firebaseapp.com',
    storageBucket: 'beach-app-b1d7b.firebasestorage.app',
  );
}
