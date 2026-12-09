// Konfigurasi klien Firebase untuk proyek prak12mobile.
// Nilai ini bukan rahasia: ia hanya menunjuk ke proyek Firebase, dan akses
// data tetap dijaga oleh Firebase Authentication serta firestore.rules.
// ignore_for_file: type=lint
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show defaultTargetPlatform, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (defaultTargetPlatform == TargetPlatform.android) return android;
    throw UnsupportedError('KampusKu hanya dikonfigurasi untuk Android.');
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDNTpwHrPLpDrTt1uannj4e8oL0X956C0w',
    appId: '1:838081576212:android:ff00be597069a92f651601',
    messagingSenderId: '838081576212',
    projectId: 'prak12mobile',
    storageBucket: 'prak12mobile.firebasestorage.app',
  );
}
