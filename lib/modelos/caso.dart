import 'package:cloud_firestore/cloud_firestore.dart';

/// Catálogos que también valida la regla de seguridad de Firestore.
const tiposExcepcion = <String>[
  'Huella no legible',
  'Dedo lesionado o amputado',
  'Falla del lector',
  'Persona con discapacidad',
  'Otro',
];

const prioridades = <String>['Alta', 'Media', 'Baja'];

const estatusCaso = <String>[
  'Registrado',
  'En revisión',
  'Información requerida',
  'Autorizado',
  'Rechazado',
  'Cerrado',
];

/// Movimiento del historial de estatus de un caso.
class Movimiento {
  const Movimiento({required this.estatus, required this.fecha, required this.por});

  final String estatus;
  final DateTime fecha;
  final String por;

  Map<String, dynamic> aMapa() => {
        'estatus': estatus,
        'fecha': Timestamp.fromDate(fecha),
        'por': por,
      };

  factory Movimiento.deMapa(Map<String, dynamic> m) => Movimiento(
        estatus: m['estatus'] as String? ?? '',
        fecha: (m['fecha'] as Timestamp?)?.toDate() ?? DateTime.now(),
        por: m['por'] as String? ?? '',
      );
}

/// Caso de excepción biométrica. Solo guarda folios y datos mínimos:
/// ningún nombre del trabajador ni plantilla biométrica (RNF-02).
class Caso {
  const Caso({
    required this.id,
    required this.folio,
    required this.folioTramite,
    required this.tipo,
    required this.motivo,
    required this.prioridad,
    required this.estatus,
    required this.creadoPor,
    required this.creadoEn,
    required this.actualizadoEn,
    this.historial = const [],
  });

  final String id;
  final String folio;
  final String folioTramite;
  final String tipo;
  final String motivo;
  final String prioridad;
  final String estatus;
  final String creadoPor;
  final DateTime creadoEn;
  final DateTime actualizadoEn;
  final List<Movimiento> historial;

  factory Caso.deDocumento(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return Caso(
      id: doc.id,
      folio: d['folio'] as String? ?? '',
      folioTramite: d['folioTramite'] as String? ?? '',
      tipo: d['tipo'] as String? ?? '',
      motivo: d['motivo'] as String? ?? '',
      prioridad: d['prioridad'] as String? ?? 'Media',
      estatus: d['estatus'] as String? ?? 'Registrado',
      creadoPor: d['creadoPor'] as String? ?? '',
      // Mientras el servidor asigna la fecha, la escritura local trae null.
      creadoEn: (d['creadoEn'] as Timestamp?)?.toDate() ?? DateTime.now(),
      actualizadoEn: (d['actualizadoEn'] as Timestamp?)?.toDate() ?? DateTime.now(),
      historial: ((d['historial'] as List?) ?? [])
          .whereType<Map<dynamic, dynamic>>()
          .map((m) => Movimiento.deMapa(Map<String, dynamic>.from(m)))
          .toList(),
    );
  }
}

/// Folio interno legible: GEB-AAAAMMDD-XXXX.
String generarFolio(DateTime fecha, int aleatorio) {
  String dos(int n) => n.toString().padLeft(2, '0');
  final sufijo = (aleatorio % 10000).toString().padLeft(4, '0');
  return 'GEB-${fecha.year}${dos(fecha.month)}${dos(fecha.day)}-$sufijo';
}

/// Validaciones del formulario; coinciden con las reglas del servidor.
String? validarFolioTramite(String? v) {
  final t = (v ?? '').trim();
  if (t.length < 4 || t.length > 30) return 'Entre 4 y 30 caracteres';
  if (!RegExp(r'^[A-Za-z0-9\-]+$').hasMatch(t)) return 'Solo letras, números y guiones';
  return null;
}

String? validarMotivo(String? v) {
  final t = (v ?? '').trim();
  if (t.length < 10) return 'Describe el motivo (mínimo 10 caracteres)';
  if (t.length > 500) return 'Máximo 500 caracteres';
  return null;
}
