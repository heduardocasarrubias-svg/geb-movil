import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../modelos/caso.dart';

/// Patrón repositorio: la interfaz no habla directo con Firestore.
/// Implementa el CRUD (crear, consultar, actualizar y borrar) de la colección `casos`.
class CasosRepositorio {
  CasosRepositorio({FirebaseFirestore? db, FirebaseAuth? auth})
      : _db = db ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  CollectionReference<Map<String, dynamic>> get _casos => _db.collection('casos');

  User get _usuario {
    final u = _auth.currentUser;
    if (u == null) throw StateError('Sin sesión');
    return u;
  }

  /// READ: casos del usuario, del más reciente al más antiguo.
  /// La consulta filtra por dueño porque la regla de seguridad rechaza
  /// cualquier lectura de casos ajenos.
  Stream<List<Caso>> misCasos() {
    return _casos
        .where('creadoPor', isEqualTo: _usuario.uid)
        .snapshots()
        .map((s) {
      final lista = s.docs.map(Caso.deDocumento).toList()
        ..sort((a, b) => b.creadoEn.compareTo(a.creadoEn));
      return lista;
    });
  }

  Stream<Caso?> caso(String id) =>
      _casos.doc(id).snapshots().map((d) => d.exists ? Caso.deDocumento(d) : null);

  /// CREATE: todo caso nace con estatus "Registrado".
  Future<String> crear({
    required String folioTramite,
    required String tipo,
    required String motivo,
    required String prioridad,
  }) async {
    final u = _usuario;
    final ahora = DateTime.now();
    final ref = await _casos.add({
      'folio': generarFolio(ahora, Random.secure().nextInt(10000)),
      'folioTramite': folioTramite.trim().toUpperCase(),
      'tipo': tipo,
      'motivo': motivo.trim(),
      'prioridad': prioridad,
      'estatus': 'Registrado',
      'creadoPor': u.uid,
      'creadoPorCorreo': u.email ?? '',
      'creadoEn': FieldValue.serverTimestamp(),
      'actualizadoEn': FieldValue.serverTimestamp(),
      'historial': [
        Movimiento(estatus: 'Registrado', fecha: ahora, por: u.email ?? u.uid).aMapa(),
      ],
    });
    return ref.id;
  }

  /// UPDATE: edición de los datos del caso.
  Future<void> actualizarDatos(
    String id, {
    required String folioTramite,
    required String tipo,
    required String motivo,
    required String prioridad,
  }) {
    return _casos.doc(id).update({
      'folioTramite': folioTramite.trim().toUpperCase(),
      'tipo': tipo,
      'motivo': motivo.trim(),
      'prioridad': prioridad,
      'actualizadoEn': FieldValue.serverTimestamp(),
    });
  }

  /// UPDATE: cambio de estatus con registro en el historial.
  Future<void> cambiarEstatus(String id, String estatus) {
    final u = _usuario;
    return _casos.doc(id).update({
      'estatus': estatus,
      'actualizadoEn': FieldValue.serverTimestamp(),
      'historial': FieldValue.arrayUnion([
        Movimiento(estatus: estatus, fecha: DateTime.now(), por: u.email ?? u.uid).aMapa(),
      ]),
    });
  }

  /// DELETE.
  Future<void> borrar(String id) => _casos.doc(id).delete();
}
