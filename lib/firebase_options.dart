// Konfigurasi klien Firebase untuk proyek kampusku-kelompok4.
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
    apiKey: 'AIzaSyCWQQ0q8qQS0GJK0-ylXM6iy0i-rOXWCvQ',
    appId: '1:988836441398:android:15b93a838e5797c3a5d797',
    messagingSenderId: '988836441398',
    projectId: 'kampusku-kelompok4',
    storageBucket: 'kampusku-kelompok4.firebasestorage.app',
  );
}
