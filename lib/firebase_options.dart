import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError(
        'DefaultFirebaseOptions have not been configured for web',
      );
    }
    
    if (defaultTargetPlatform == TargetPlatform.android) {
      return android;
    } else if (defaultTargetPlatform == TargetPlatform.windows) {
      return windows;
    }
    
    throw UnsupportedError(
      'DefaultFirebaseOptions are not supported for this platform: $defaultTargetPlatform',
    );
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAPgRPhL2gRA9y6sPZGCEOKCtZwNx1tmjk',
    appId: '1:877834413460:android:74518a91a20dcb6790db81',
    messagingSenderId: '877834413460',
    projectId: 'spotja-76ef0',
    storageBucket: 'spotja-76ef0.firebasestorage.app',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyAPgRPhL2gRA9y6sPZGCEOKCtZwNx1tmjk',
    appId: '1:877834413460:android:74518a91a20dcb6790db81',
    messagingSenderId: '877834413460',
    projectId: 'spotja-76ef0',
    storageBucket: 'spotja-76ef0.firebasestorage.app',
  );
}
