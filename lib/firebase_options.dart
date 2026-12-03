import 'package:firebase_core/firebase_core.dart';

/// Configuración del proyecto de Firebase `geb-movil`.
///
/// La clave de API no se guarda en el repositorio: se inyecta al compilar con
/// `--dart-define=FIREBASE_API_KEY=...` desde un secreto de GitHub Actions.
/// La seguridad de los datos no depende de esta clave sino de las reglas de
/// Firestore (ver `firestore.rules`) y de Firebase Authentication.
class DefaultFirebaseOptions {
  static const _apiKey = String.fromEnvironment('FIREBASE_API_KEY');

  static FirebaseOptions get currentPlatform {
    if (_apiKey.isEmpty) {
      throw StateError('Falta FIREBASE_API_KEY. Compila con --dart-define=FIREBASE_API_KEY=...');
    }
    return const FirebaseOptions(
      apiKey: _apiKey,
      appId: '1:955943665694:android:0f013fc597f51b53ad2e0f',
      messagingSenderId: '955943665694',
      projectId: 'geb-movil',
      storageBucket: 'geb-movil.firebasestorage.app',
    );
  }
}
