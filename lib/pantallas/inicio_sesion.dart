import 'package:flutter/material.dart';

import '../app.dart';
import '../datos/sesion.dart';

/// Interfaz a) Inicio de sesión.
class InicioSesion extends StatefulWidget {
  const InicioSesion({super.key});

  @override
  State<InicioSesion> createState() => _InicioSesionState();
}

class _InicioSesionState extends State<InicioSesion> {
  final _form = GlobalKey<FormState>();
  final _correo = TextEditingController();
  final _contrasena = TextEditingController();
  bool _crear = false;
  bool _ocupado = false;
  bool _oculta = true;
  String? _error;

  @override
  void dispose() {
    _correo.dispose();
    _contrasena.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _ocupado = true;
      _error = null;
    });
    final sesion = Servicios.de(context).sesion;
    try {
      if (_crear) {
        await sesion.crearCuenta(_correo.text, _contrasena.text);
      } else {
        await sesion.entrar(_correo.text, _contrasena.text);
      }
      // go_router redirige a /casos cuando la sesión cambia.
    } catch (e) {
      setState(() => _error = mensajeErrorAuth(e));
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(Icons.fingerprint, size: 72, color: tema.colorScheme.primary),
                  const SizedBox(height: 8),
                  Text('GEB Móvil',
                      textAlign: TextAlign.center, style: tema.textTheme.headlineMedium),
                  Text('Gestión de excepciones biométricas',
                      textAlign: TextAlign.center, style: tema.textTheme.bodyMedium),
                  const SizedBox(height: 32),
                  TextFormField(
                    key: const Key('correo'),
                    controller: _correo,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    decoration: const InputDecoration(
                        labelText: 'Correo corporativo', border: OutlineInputBorder()),
                    validator: (v) => (v ?? '').contains('@') ? null : 'Escribe tu correo',
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    key: const Key('contrasena'),
                    controller: _contrasena,
                    obscureText: _oculta,
                    decoration: InputDecoration(
                      labelText: 'Contraseña',
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        tooltip: _oculta ? 'Mostrar' : 'Ocultar',
                        icon: Icon(_oculta ? Icons.visibility : Icons.visibility_off),
                        onPressed: () => setState(() => _oculta = !_oculta),
                      ),
                    ),
                    validator: (v) => (v ?? '').length >= 6 ? null : 'Mínimo 6 caracteres',
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(_error!, style: TextStyle(color: tema.colorScheme.error)),
                  ],
                  const SizedBox(height: 24),
                  FilledButton(
                    key: const Key('botonEntrar'),
                    onPressed: _ocupado ? null : _enviar,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: _ocupado
                          ? const SizedBox(
                              height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                          : Text(_crear ? 'Crear cuenta' : 'Entrar'),
                    ),
                  ),
                  TextButton(
                    key: const Key('alternarModo'),
                    onPressed: () => setState(() => _crear = !_crear),
                    child: Text(_crear ? 'Ya tengo cuenta' : 'Crear cuenta de prueba'),
                  ),
                  const SizedBox(height: 16),
                  Text('Uso interno. No captures nombres ni datos personales del trabajador; '
                      'usa solo folios.',
                      textAlign: TextAlign.center, style: tema.textTheme.bodySmall),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
