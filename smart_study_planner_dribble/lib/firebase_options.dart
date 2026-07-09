import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.android:
        return android;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not configured for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyAtWqP_aYAEhG2aUQxGjLMzEvVFocK4DJQ',
    appId: '1:724130600010:web:a2d2663395f3cec2bdc2b3',
    messagingSenderId: '724130600010',
    projectId: 'kolboth-study-planner',
    authDomain: 'kolboth-study-planner.firebaseapp.com',
    storageBucket: 'kolboth-study-planner.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyCycAVvwVUApLXyy6-r2sNYOOQzeCSftVQ',
    appId: '1:724130600010:ios:b786b4188d59d842bdc2b3',
    messagingSenderId: '724130600010',
    projectId: 'kolboth-study-planner',
    storageBucket: 'kolboth-study-planner.firebasestorage.app',
    iosBundleId: 'com.kolboth.smartstudyplanner',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'PASTE_ANDROID_API_KEY_HERE',
    appId: 'YOUR_ANDROID_APP_ID',
    messagingSenderId: '724130600010',
    projectId: 'kolboth-study-planner',
    storageBucket: 'kolboth-study-planner.firebasestorage.app',
  );
}
