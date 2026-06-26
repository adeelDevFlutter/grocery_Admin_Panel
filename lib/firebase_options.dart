import 'package:firebase_core/firebase_core.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform => web;

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyA5043CgQo6Sjq8QsQqgfYbh40C5ze06V0',
    appId: '1:720929258816:web:c8544b6f317520d69e4ea5',
    messagingSenderId: '720929258816',
    projectId: 'grocery-app-26cc7',
    authDomain: 'grocery-app-26cc7.firebaseapp.com',
    storageBucket: 'grocery-app-26cc7.firebasestorage.app',
    measurementId: 'G-R8PV7SBGNP',
  );
}
