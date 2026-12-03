# GEB Móvil

Aplicación Android para registrar, dar seguimiento y resolver **excepciones biométricas**. Es la etapa 3 del Proyecto integrador de la materia *Soluciones de programación móvil* (UVM, 2026), alumno Eduardo Esteban Casarrubias Perea.

> Todos los datos son ficticios. La app guarda solo folios; nunca nombres ni plantillas biométricas del trabajador.

## Funcionalidad (CRUD en la nube)

| Operación | Dónde | Firestore |
| --- | --- | --- |
| **Crear** | Nuevo caso (botón flotante) | `add` en `casos` con estatus *Registrado* |
| **Consultar** | Bandeja con filtros por estatus y Detalle del caso | `where('creadoPor' == uid).snapshots()` en tiempo real |
| **Actualizar** | Cambiar estatus (con historial) y Editar | `update` + `arrayUnion` en `historial` |
| **Borrar** | Botón Borrar del detalle, previa verificación de identidad | `delete` |

Además: inicio de sesión con Firebase Authentication, redirección a */login* sin sesión, cierre de sesión por 5 minutos de inactividad y verificación con huella, rostro o bloqueo del teléfono (`local_auth`) antes de borrar, autorizar o rechazar un caso.

## Tecnología

- Flutter (Dart) con Material 3 y `go_router`.
- Firebase Authentication (correo y contraseña) y Cloud Firestore (proyecto `geb-movil`, plan Spark).
- `local_auth` para la verificación biométrica en el dispositivo.
- GitHub Actions para compilar, probar y analizar en cada cambio.

## Estructura

```
lib/
  main.dart                  arranque de Firebase
  app.dart                   rutas, tema y servicios
  firebase_options.dart      configuración (la clave llega por --dart-define)
  modelos/caso.dart          modelo, catálogos y validaciones
  datos/casos_repositorio.dart   CRUD (patrón repositorio)
  datos/sesion.dart          sesión e inactividad
  seguridad/verificacion.dart    verificación antes de acciones sensibles
  pantallas/                 inicio de sesión, bandeja, formulario, detalle
firestore.rules              reglas de seguridad publicadas en Firebase
test/                        pruebas unitarias
integration_test/            prueba de extremo a extremo con capturas
scripts/                     preparación, MobSF y pruebas de reglas
```

## Pruebas de seguridad (en cada ejecución del workflow)

1. **Estáticas:** `flutter analyze` y análisis del APK con **MobSF** (Mobile Security Framework). Reporte en el artefacto `reporte-mobsf`.
2. **Dinámicas del backend:** `scripts/pruebas_reglas.py` ataca la API real de Firestore con usuarios desechables (acceso sin token, lectura y borrado de casos ajenos, suplantación, escalamiento de estatus, campos con datos personales, inyección y token alterado). Reporte en `reporte-reglas`.
3. **Dinámica de la app:** `integration_test/app_test.dart` recorre el CRUD completo en un emulador Android 14 y guarda capturas en `capturas-app`.

## Descargar el APK

En **Releases** está el `GEB-Movil.apk` de la última compilación (Android 7.0 o superior). Para instalarlo hay que permitir la instalación desde orígenes desconocidos.

## Compilar localmente

```bash
bash scripts/preparar.sh
flutter run --dart-define=FIREBASE_API_KEY=<clave de la app en Firebase>
```
