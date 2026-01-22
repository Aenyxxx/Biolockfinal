import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;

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
        throw UnsupportedError('DefaultFirebaseOptions not supported for this platform.');
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyBBxUj3tIBXGhOyVOTvv5_J6P3XHQsbSdk',
    appId: '1:625147678607:web:420fececd522c49e38c5fa',
    messagingSenderId: '625147678607',
    projectId: 'biolockv2',
    authDomain: 'biolockv2.firebaseapp.com',
    storageBucket: 'biolockv2.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBR6uH99VYD21rMi0AXj0WzH7C2v1Z5c84',
    appId: '1:625147678607:android:e977aae2e9cbcd6438c5fa',
    messagingSenderId: '625147678607',
    projectId: 'biolockv2',
    storageBucket: 'biolockv2.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyBfT70nyVWQx69zEgGfor1B4ejQzce1nHQ',
    appId: '1:625147678607:ios:99951a9a6d0a317438c5fa',
    messagingSenderId: '625147678607',
    projectId: 'biolockv2',
    storageBucket: 'biolockv2.firebasestorage.app',
    iosBundleId: 'com.example.bioLockV2',
  );

}