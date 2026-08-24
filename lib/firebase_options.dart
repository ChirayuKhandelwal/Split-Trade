import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    // We are using the configuration you provided.
    // Note: If you run on Android Emulator and face a configuration crash,
    // please register an Android app in your Firebase Console and replace the appId here.
    return const FirebaseOptions(
      apiKey: 'AIzaSyBe2fU5ntp_4kyv6T7J3fgWg9X6D36nuPY',
      appId: '1:77164422097:web:0d352a1f8b4b96bb46f6f0',
      messagingSenderId: '77164422097',
      projectId: 'splittrade01',
      authDomain: 'splittrade01.firebaseapp.com',
      storageBucket: 'splittrade01.firebasestorage.app',
    );
  }
}
