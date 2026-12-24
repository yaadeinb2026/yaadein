import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Firebase client configuration for the Yaadein project.
/// Firebase API keys identify the project; they are not server credentials.
class DefaultFirebaseOptions {
  static const _messagingSenderId = '1079128750516';
  static const _projectId = 'yaadein-d3465';
  static const _storageBucket = 'yaadein-d3465.firebasestorage.app';

  static const _androidApiKey = 'AIzaSyDu1xC3dlHZe2oOYpCjoJ4shB6ATwSAXyU';
  static const _androidAppId = '1:1079128750516:android:9b08e28d174bac19891ae1';
  static const _iosApiKey = 'AIzaSyC-ZPbGyt7IovSFdFHJyrJNiQNDccIcazo';
  static const _iosAppId = '1:1079128750516:ios:994a9a583f56fe75891ae1';
  static const _webApiKey = 'AIzaSyDJwHX2tICeILRI7S3furu32FExS3uL9Z8';
  static const _webAppId = '1:1079128750516:web:1a93a34133496cbb891ae1';
  static const _authDomain = 'yaadein-d3465.firebaseapp.com';

  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return const FirebaseOptions(
        apiKey: _webApiKey,
        appId: _webAppId,
        messagingSenderId: _messagingSenderId,
        projectId: _projectId,
        storageBucket: _storageBucket,
        authDomain: _authDomain,
      );
    }

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return const FirebaseOptions(
          apiKey: _androidApiKey,
          appId: _androidAppId,
          messagingSenderId: _messagingSenderId,
          projectId: _projectId,
          storageBucket: _storageBucket,
        );
      case TargetPlatform.iOS:
        return const FirebaseOptions(
          apiKey: _iosApiKey,
          appId: _iosAppId,
          messagingSenderId: _messagingSenderId,
          projectId: _projectId,
          storageBucket: _storageBucket,
          iosBundleId: 'com.yaadein.yaadein',
        );
      default:
        throw UnsupportedError(
          'Firebase Phone Auth is configured for Android, iOS, and web only.',
        );
    }
  }
}
