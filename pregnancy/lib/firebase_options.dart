// File generated for Sehat Maa Firebase setup.
// Android values taken from android/app/google-services.json
// (project: pregnancy-app-755ca).
// For iOS/Web, run: flutterfire configure

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static const bool isConfigured = true;

  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
        return windows;
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for linux.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyB1tjNZSIfo-mrI0cDy9V7-rqoJT3eDJPc',
    appId: '1:34544923206:android:fb13ee8c8732e9f01cd047',
    messagingSenderId: '34544923206',
    projectId: 'pregnancy-app-755ca',
    storageBucket: 'pregnancy-app-755ca.firebasestorage.app',
  );

  // Same Firebase project — add a Web app in Console for dedicated web keys.
  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyB1tjNZSIfo-mrI0cDy9V7-rqoJT3eDJPc',
    appId: '1:34544923206:android:fb13ee8c8732e9f01cd047',
    messagingSenderId: '34544923206',
    projectId: 'pregnancy-app-755ca',
    authDomain: 'pregnancy-app-755ca.firebaseapp.com',
    storageBucket: 'pregnancy-app-755ca.firebasestorage.app',
  );

  // Add an iOS app in Firebase Console, then replace these or run flutterfire configure.
  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyB1tjNZSIfo-mrI0cDy9V7-rqoJT3eDJPc',
    appId: '1:34544923206:android:fb13ee8c8732e9f01cd047',
    messagingSenderId: '34544923206',
    projectId: 'pregnancy-app-755ca',
    storageBucket: 'pregnancy-app-755ca.firebasestorage.app',
    iosBundleId: 'com.example.pregnancy',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyB1tjNZSIfo-mrI0cDy9V7-rqoJT3eDJPc',
    appId: '1:34544923206:android:fb13ee8c8732e9f01cd047',
    messagingSenderId: '34544923206',
    projectId: 'pregnancy-app-755ca',
    storageBucket: 'pregnancy-app-755ca.firebasestorage.app',
    iosBundleId: 'com.example.pregnancy',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyB1tjNZSIfo-mrI0cDy9V7-rqoJT3eDJPc',
    appId: '1:34544923206:android:fb13ee8c8732e9f01cd047',
    messagingSenderId: '34544923206',
    projectId: 'pregnancy-app-755ca',
    storageBucket: 'pregnancy-app-755ca.firebasestorage.app',
  );
}
