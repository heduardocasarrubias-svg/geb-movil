import 'dart:io';

import 'package:integration_test/integration_test_driver_extended.dart';

/// Guarda en `capturas/` cada captura que toma la prueba de integración.
Future<void> main() async {
  await integrationDriver(
    onScreenshot: (String nombre, List<int> bytes, [Map<String, Object?>? args]) async {
      final archivo = File('capturas/$nombre.png');
      archivo.parent.createSync(recursive: true);
      archivo.writeAsBytesSync(bytes);
      return true;
    },
  );
}
