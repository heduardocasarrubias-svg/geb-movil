import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// Estado de sesión. go_router lo escucha para redirigir a /login
/// cuando no hay sesión (RNF-01) y cerrar la sesión por inactividad.
class Sesion extends ChangeNotifier {
  Sesion({FirebaseAuth? auth, this.inactividad = const Duration(minutes: 5)})
      : _auth = auth ?? FirebaseAuth.instance {
    _sub = _auth.authStateChanges().listen((u) {
      _usuario = u;
      _reiniciarTemporizador();
      notifyListeners();
    });
  }

  final FirebaseAuth _auth;
  final Duration inactividad;
  late final StreamSubscription<User?> _sub;
  Timer? _temporizador;
  User? _usuario;

  bool get activa => _usuario != null;
  User? get usuario => _usuario;

  Future<void> entrar(String correo, String contrasena) =>
      _auth.signInWithEmailAndPassword(email: correo.trim(), password: contrasena);

  /// Alta de cuenta para la demostración. En producción las cuentas
  /// las daría de alta el área de sistemas (cuenta corporativa).
  Future<void> crearCuenta(String correo, String contrasena) =>
      _auth.createUserWithEmailAndPassword(email: correo.trim(), password: contrasena);

  Future<void> salir() => _auth.signOut();

  /// Cada interacción del usuario reinicia el conteo de inactividad.
  void registrarActividad() => _reiniciarTemporizador();

  void _reiniciarTemporizador() {
    _temporizador?.cancel();
    if (_usuario != null) {
      _temporizador = Timer(inactividad, salir);
    }
  }

  @override
  void dispose() {
    _temporizador?.cancel();
    _sub.cancel();
    super.dispose();
  }
}

/// Mensajes en español para los errores de Firebase Authentication.
String mensajeErrorAuth(Object e) {
  if (e is FirebaseAuthException) {
    switch (e.code) {
      case 'invalid-email':
        return 'El correo no tiene un formato válido.';
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
        return 'Correo o contraseña incorrectos.';
      case 'email-already-in-use':
        return 'Ya existe una cuenta con ese correo.';
      case 'weak-password':
        return 'La contraseña debe tener al menos 6 caracteres.';
      case 'too-many-requests':
        return 'Demasiados intentos. Espera unos minutos.';
      case 'network-request-failed':
        return 'Sin conexión. Revisa tu red.';
    }
    return 'No se pudo iniciar sesión (${e.code}).';
  }
  return 'Ocurrió un error inesperado.';
}
