import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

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
      case TargetPlatform.windows:
        return windows;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyCcAdSSdYyOh2zMkdTIJL07OT3Fh6hz8us',
    appId: '1:383551388464:web:3e6b83d35259c1bdfe66f5',
    messagingSenderId: '383551388464',
    projectId: 'dockeeper-app',
    authDomain: 'dockeeper-app.firebaseapp.com',
    storageBucket: 'dockeeper-app.firebasestorage.app',
    measurementId: 'G-8E6D7PM5NV',
  );
  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDemoKeyAndroidForDocKeeperLab4',
    appId: '1:123456789012:android:dockeeperlab4android',
    messagingSenderId: '123456789012',
    projectId: 'dockeeper-lab4',
    storageBucket: 'dockeeper-lab4.appspot.com',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyDemoKeyIosForDocKeeperLab4',
    appId: '1:123456789012:ios:dockeeperlab4ios',
    messagingSenderId: '123456789012',
    projectId: 'dockeeper-lab4',
    storageBucket: 'dockeeper-lab4.appspot.com',
    iosBundleId: 'com.example.dockeeper',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyCcAdSSdYyOh2zMkdTIJL07OT3Fh6hz8us',
    appId: '1:383551388464:web:b2ff8ebbefee066bfe66f5',
    messagingSenderId: '383551388464',
    projectId: 'dockeeper-app',
    authDomain: 'dockeeper-app.firebaseapp.com',
    storageBucket: 'dockeeper-app.firebasestorage.app',
    measurementId: 'G-51SQRJJ29H',
  );
}
