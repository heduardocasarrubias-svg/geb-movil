// Prueba funcional y dinámica de extremo a extremo en un emulador Android.
// Recorre el CRUD completo contra Firebase real y toma capturas de pantalla.
import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:geb_movil/main.dart' as app;

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> esperar(WidgetTester tester, Finder f, {int segundos = 30}) async {
    final limite = DateTime.now().add(Duration(seconds: segundos));
    while (DateTime.now().isBefore(limite)) {
      await tester.pump(const Duration(milliseconds: 250));
      if (f.evaluate().isNotEmpty) return;
    }
    throw TestFailure('No apareció: $f');
  }

  Future<void> pausa(WidgetTester tester, [int ms = 1200]) async {
    final fin = DateTime.now().add(Duration(milliseconds: ms));
    while (DateTime.now().isBefore(fin)) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> captura(WidgetTester tester, String nombre) async {
    await pausa(tester, 800);
    await binding.takeScreenshot(nombre);
  }

  Future<void> registrarCaso(WidgetTester tester,
      {required String tramite, required String motivo, String prioridad = 'Media', bool capturar = false}) async {
    await tester.tap(find.byKey(const Key('botonNuevo')));
    await esperar(tester, find.byKey(const Key('campoTramite')));
    await tester.enterText(find.byKey(const Key('campoTramite')), tramite);
    await tester.enterText(find.byKey(const Key('campoMotivo')), motivo);
    await tester.tap(find.text(prioridad));
    await tester.pump();
    FocusManager.instance.primaryFocus?.unfocus();
    if (capturar) await captura(tester, '05_nuevo_caso');
    await tester.tap(find.byKey(const Key('botonGuardar')));
    await esperar(tester, find.byKey(const Key('chipEstatus')));
  }

  testWidgets('CRUD de casos de GEB Móvil', (tester) async {
    unawaited(app.main());
    if (Platform.isAndroid) await binding.convertFlutterSurfaceToImage();

    // 1. Sin sesión, cualquier ruta lleva a Inicio de sesión.
    await esperar(tester, find.byKey(const Key('botonEntrar')));
    await captura(tester, '01_inicio_sesion');

    // 2. Validación de entradas en el cliente.
    await tester.tap(find.byKey(const Key('botonEntrar')));
    await tester.pump();
    await captura(tester, '02_validacion_login');

    // 3. Alta de un usuario de prueba y entrada.
    final n = Random().nextInt(1 << 32);
    await tester.tap(find.byKey(const Key('alternarModo')));
    await tester.pump();
    await tester.enterText(find.byKey(const Key('correo')), 'prueba.ci.$n@geb-movil.test');
    await tester.enterText(find.byKey(const Key('contrasena')), 'Ci-$n-geb');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.tap(find.byKey(const Key('botonEntrar')));
    await esperar(tester, find.byKey(const Key('botonNuevo')));
    await captura(tester, '03_bandeja_vacia');

    // 4. Validación del formulario de nuevo caso.
    await tester.tap(find.byKey(const Key('botonNuevo')));
    await esperar(tester, find.byKey(const Key('botonGuardar')));
    await tester.enterText(find.byKey(const Key('campoTramite')), "1' OR '1'='1");
    await tester.tap(find.byKey(const Key('botonGuardar')));
    await tester.pump();
    FocusManager.instance.primaryFocus?.unfocus();
    await captura(tester, '04_validacion_caso');
    await tester.pageBack();
    await esperar(tester, find.byKey(const Key('botonNuevo')));

    // 5. CREATE: dos casos.
    await registrarCaso(tester,
        tramite: 'TRM-2026-0451',
        motivo: 'La huella del índice derecho no es legible en el lector del módulo.',
        prioridad: 'Alta',
        capturar: true);
    await captura(tester, '06_detalle_caso');
    await tester.pageBack();
    await esperar(tester, find.byKey(const Key('botonNuevo')));
    await registrarCaso(tester,
        tramite: 'TRM-2026-0452',
        motivo: 'El lector del módulo no responde; se registra la excepción por falla del equipo.');
    await tester.pageBack();
    await esperar(tester, find.textContaining('Todos (2)'));

    // 6. READ: bandeja con los dos casos.
    await captura(tester, '07_bandeja_con_casos');

    // 7. UPDATE: cambio de estatus.
    await tester.tap(find.textContaining('TRM-2026-0451'));
    await esperar(tester, find.byKey(const Key('chipEstatus')));
    await tester.tap(find.byKey(const ValueKey('campoEstatus-Registrado')));
    await pausa(tester, 600);
    await tester.tap(find.text('En revisión').last);
    await esperar(tester, find.byKey(const ValueKey('campoEstatus-En revisión')));
    await captura(tester, '08_estatus_actualizado');

    // 8. UPDATE: edición de datos.
    await tester.tap(find.byKey(const Key('botonEditar')));
    await esperar(tester, find.text('Guardar cambios'));
    await pausa(tester, 1500);
    await tester.enterText(find.byKey(const Key('campoMotivo')),
        'La huella del índice derecho no es legible; se anexa validación del supervisor.');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.tap(find.byKey(const Key('botonGuardar')));
    await esperar(tester, find.textContaining('validación del supervisor'));
    await captura(tester, '09_caso_editado');

    // 9. DELETE con verificación previa.
    await tester.tap(find.byKey(const Key('botonBorrar')));
    await esperar(tester, find.byKey(const Key('campoConfirmar')));
    await captura(tester, '10_verificacion_borrado');
    await tester.enterText(find.byKey(const Key('campoConfirmar')), 'CONFIRMAR');
    await tester.tap(find.byKey(const Key('botonConfirmar')));
    await esperar(tester, find.textContaining('Todos (1)'));
    await captura(tester, '11_caso_borrado');

    // 10. Limpieza: borrar el segundo caso y cerrar sesión.
    await tester.tap(find.textContaining('TRM-2026-0452'));
    await esperar(tester, find.byKey(const Key('botonBorrar')));
    await tester.tap(find.byKey(const Key('botonBorrar')));
    await esperar(tester, find.byKey(const Key('campoConfirmar')));
    await tester.enterText(find.byKey(const Key('campoConfirmar')), 'CONFIRMAR');
    await tester.tap(find.byKey(const Key('botonConfirmar')));
    await esperar(tester, find.textContaining('Todos (0)'));
    await tester.tap(find.byKey(const Key('botonSalir')));
    await esperar(tester, find.byKey(const Key('botonEntrar')));
  });
}
