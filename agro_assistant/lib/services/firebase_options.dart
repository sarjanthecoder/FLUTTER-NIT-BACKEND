import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;

class DefaultFirebaseOptions {
  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCXK0KHqLhKVAAm5xr0ASbFKJM5IwVLeTY',
    appId: '1:762110077628:android:9d219b9d67bbecf270beb9',
    messagingSenderId: '762110077628',
    projectId: 'agri--sps-project',
    storageBucket: 'agri--sps-project.appspot.com',
  );

  static FirebaseOptions get currentPlatform => android;
}
