import 'package:firebase_storage/firebase_storage.dart';

class AppConfig {
  static const useEmulators = bool.fromEnvironment('USE_FIREBASE_EMULATORS');
  static const host = String.fromEnvironment(
    'FIREBASE_EMULATOR_HOST',
    defaultValue: '127.0.0.1',
  );
  static const cloudStorage = bool.fromEnvironment('ENABLE_CLOUD_STORAGE');
  static const cloudFunctions = bool.fromEnvironment('ENABLE_CLOUD_FUNCTIONS');
  static const region = 'europe-west1';
  static bool get storageAvailable => useEmulators || cloudStorage;
  static bool get functionsAvailable => useEmulators || cloudFunctions;
  static FirebaseStorage get storage => useEmulators
      ? FirebaseStorage.instanceFor(bucket: 'gs://demo-tripmate.appspot.com')
      : FirebaseStorage.instance;
}
