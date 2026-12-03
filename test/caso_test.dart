import 'package:flutter_test/flutter_test.dart';
import 'package:geb_movil/modelos/caso.dart';

void main() {
  group('Folio interno', () {
    test('tiene el formato GEB-AAAAMMDD-XXXX', () {
      expect(generarFolio(DateTime(2026, 12, 3), 42), 'GEB-20261203-0042');
    });
    test('el sufijo nunca pasa de 4 dígitos', () {
      expect(generarFolio(DateTime(2026, 1, 5), 123456), 'GEB-20260105-3456');
    });
  });

  group('Validación de entradas (igual que las reglas de Firestore)', () {
    test('folio del trámite válido', () {
      expect(validarFolioTramite('TRM-2026-0001'), isNull);
    });
    test('folio del trámite demasiado corto', () {
      expect(validarFolioTramite('A1'), isNotNull);
    });
    test('folio del trámite con caracteres no permitidos (inyección)', () {
      expect(validarFolioTramite("1' OR '1'='1"), isNotNull);
      expect(validarFolioTramite('<script>'), isNotNull);
    });
    test('motivo con menos de 10 caracteres', () {
      expect(validarMotivo('corto'), isNotNull);
    });
    test('motivo de más de 500 caracteres', () {
      expect(validarMotivo('x' * 501), isNotNull);
    });
    test('motivo válido', () {
      expect(validarMotivo('La huella del índice derecho no es legible en el lector.'), isNull);
    });
  });

  test('los catálogos coinciden con las reglas del servidor', () {
    expect(estatusCaso.first, 'Registrado');
    expect(estatusCaso, hasLength(6));
    expect(prioridades, ['Alta', 'Media', 'Baja']);
    expect(tiposExcepcion, contains('Falla del lector'));
  });
}
