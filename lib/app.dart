import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'datos/casos_repositorio.dart';
import 'datos/sesion.dart';
import 'pantallas/bandeja.dart';
import 'pantallas/detalle_caso.dart';
import 'pantallas/formulario_caso.dart';
import 'pantallas/inicio_sesion.dart';

/// Servicios compartidos por las pantallas.
class Servicios extends InheritedWidget {
  const Servicios({super.key, required this.sesion, required this.casos, required super.child});

  final Sesion sesion;
  final CasosRepositorio casos;

  static Servicios de(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<Servicios>()!;

  @override
  bool updateShouldNotify(Servicios old) => false;
}

/// Rutas de la Figura 4 / Tabla 5 de la etapa 2 que implementa esta versión.
GoRouter crearRouter(Sesion sesion) => GoRouter(
      initialLocation: '/casos',
      refreshListenable: sesion,
      redirect: (context, state) {
        final enLogin = state.matchedLocation == '/login';
        if (!sesion.activa) return enLogin ? null : '/login'; // sin sesión, a Inicio de sesión
        if (enLogin) return '/casos';
        return null;
      },
      routes: [
        GoRoute(path: '/login', builder: (c, s) => const InicioSesion()),
        GoRoute(path: '/casos', builder: (c, s) => const Bandeja(), routes: [
          GoRoute(path: 'nuevo', builder: (c, s) => const FormularioCaso()),
          GoRoute(
            path: ':id',
            builder: (c, s) => DetalleCaso(id: s.pathParameters['id']!),
            routes: [
              GoRoute(
                path: 'editar',
                builder: (c, s) => FormularioCaso(idEditar: s.pathParameters['id']),
              ),
            ],
          ),
        ]),
      ],
    );

class GebMovilApp extends StatefulWidget {
  const GebMovilApp({super.key, required this.sesion, required this.casos});

  final Sesion sesion;
  final CasosRepositorio casos;

  @override
  State<GebMovilApp> createState() => _GebMovilAppState();
}

class _GebMovilAppState extends State<GebMovilApp> {
  late final GoRouter _router = crearRouter(widget.sesion);

  static const azul = Color(0xFF1F3864);

  @override
  Widget build(BuildContext context) {
    return Servicios(
      sesion: widget.sesion,
      casos: widget.casos,
      child: Listener(
        // Cualquier toque reinicia el cierre de sesión por inactividad.
        onPointerDown: (_) => widget.sesion.registrarActividad(),
        child: MaterialApp.router(
          title: 'GEB Móvil',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(seedColor: azul, primary: azul),
          ),
          routerConfig: _router,
        ),
      ),
    );
  }
}

/// Color fijo por estatus (decisión de diseño de la etapa 2).
Color colorEstatus(String estatus) {
  switch (estatus) {
    case 'En revisión':
      return const Color(0xFFF2C744);
    case 'Información requerida':
      return const Color(0xFFF28C28);
    case 'Autorizado':
      return const Color(0xFF2E9E5B);
    case 'Rechazado':
      return const Color(0xFFD64545);
    case 'Cerrado':
      return const Color(0xFF7A7A7A);
    default:
      return const Color(0xFF3F6FB5);
  }
}
