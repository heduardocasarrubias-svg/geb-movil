import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';

/// Verificación antes de acciones sensibles (RF-01): borrar un caso
/// o resolverlo (Autorizado / Rechazado).
///
/// 1. Si el teléfono tiene huella, rostro o bloqueo de pantalla, se usa
///    el diálogo del sistema (local_auth). La biometría nunca sale del
///    dispositivo: la app solo recibe "sí" o "no".
/// 2. Si el dispositivo no tiene ningún método configurado (por ejemplo,
///    un emulador), se pide una confirmación escrita.
Future<bool> verificarAccion(BuildContext context, String motivo) async {
  final auth = LocalAuthentication();
  var soportado = false;
  try {
    soportado = await auth.isDeviceSupported();
  } catch (_) {
    soportado = false;
  }

  if (soportado) {
    try {
      return await auth.authenticate(localizedReason: motivo, biometricOnly: false);
    } catch (_) {
      // Sin credenciales registradas: se usa la confirmación escrita.
    }
  }
  if (!context.mounted) return false;
  return _confirmacionEscrita(context, motivo);
}

Future<bool> _confirmacionEscrita(BuildContext context, String motivo) async {
  final control = TextEditingController();
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: const Text('Confirma la acción'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$motivo\n\nEste dispositivo no tiene huella ni bloqueo de pantalla. '
              'Escribe CONFIRMAR para continuar.'),
          const SizedBox(height: 12),
          TextField(
            key: const Key('campoConfirmar'),
            controller: control,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(border: OutlineInputBorder()),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
        FilledButton(
          key: const Key('botonConfirmar'),
          onPressed: () => Navigator.pop(c, control.text.trim().toUpperCase() == 'CONFIRMAR'),
          child: const Text('Continuar'),
        ),
      ],
    ),
  );
  return r ?? false;
}
