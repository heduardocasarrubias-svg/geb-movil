import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../app.dart';
import '../modelos/caso.dart';
import '../seguridad/verificacion.dart';

/// Interfaz e) Detalle del caso: READ de un caso, cambio de estatus
/// (UPDATE), edición y borrado (DELETE) con verificación previa.
class DetalleCaso extends StatelessWidget {
  const DetalleCaso({super.key, required this.id});

  final String id;

  static const _requierenVerificacion = {'Autorizado', 'Rechazado'};

  String _fecha(DateTime f) =>
      '${f.day.toString().padLeft(2, '0')}/${f.month.toString().padLeft(2, '0')}/${f.year} '
      '${f.hour.toString().padLeft(2, '0')}:${f.minute.toString().padLeft(2, '0')}';

  Future<void> _cambiarEstatus(BuildContext context, Caso caso, String nuevo) async {
    final casos = Servicios.de(context).casos;
    final mensajero = ScaffoldMessenger.of(context);
    if (_requierenVerificacion.contains(nuevo)) {
      final ok = await verificarAccion(context, 'Verifica tu identidad para marcar el caso como $nuevo');
      if (!ok) return;
    }
    try {
      await casos.cambiarEstatus(caso.id, nuevo);
      mensajero.showSnackBar(SnackBar(content: Text('Estatus: $nuevo')));
    } catch (_) {
      mensajero.showSnackBar(const SnackBar(content: Text('No se pudo cambiar el estatus.')));
    }
  }

  Future<void> _borrar(BuildContext context, Caso caso) async {
    final casos = Servicios.de(context).casos;
    final mensajero = ScaffoldMessenger.of(context);
    final ok = await verificarAccion(context, 'Verifica tu identidad para borrar el caso ${caso.folio}');
    if (!ok) return;
    try {
      await casos.borrar(caso.id);
      mensajero.showSnackBar(SnackBar(content: Text('Caso ${caso.folio} borrado')));
      if (context.mounted) context.go('/casos');
    } catch (_) {
      mensajero.showSnackBar(const SnackBar(content: Text('No se pudo borrar el caso.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Caso?>(
      stream: Servicios.de(context).casos.caso(id),
      builder: (context, snap) {
        final caso = snap.data;
        return Scaffold(
          appBar: AppBar(
            title: Text(caso?.folio ?? 'Caso'),
            actions: [
              if (caso != null) ...[
                IconButton(
                  key: const Key('botonEditar'),
                  tooltip: 'Editar',
                  icon: const Icon(Icons.edit),
                  onPressed: () => context.push('/casos/$id/editar'),
                ),
                IconButton(
                  key: const Key('botonBorrar'),
                  tooltip: 'Borrar',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _borrar(context, caso),
                ),
              ],
            ],
          ),
          body: snap.hasError
              ? const Center(child: Text('No tienes acceso a este caso.'))
              : caso == null
                  ? Center(
                      child: snap.connectionState == ConnectionState.waiting
                          ? const CircularProgressIndicator()
                          : const Text('El caso ya no existe.'))
                  : ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        Row(children: [
                          Chip(
                            key: const Key('chipEstatus'),
                            label: Text(caso.estatus, style: const TextStyle(color: Colors.white)),
                            backgroundColor: colorEstatus(caso.estatus),
                          ),
                          const SizedBox(width: 8),
                          Chip(label: Text('Prioridad ${caso.prioridad}')),
                        ]),
                        const SizedBox(height: 8),
                        _dato(context, 'Tipo de excepción', caso.tipo),
                        _dato(context, 'Folio del trámite', caso.folioTramite),
                        _dato(context, 'Motivo', caso.motivo),
                        _dato(context, 'Registrado', _fecha(caso.creadoEn)),
                        _dato(context, 'Última actualización', _fecha(caso.actualizadoEn)),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<String>(
                          key: ValueKey('campoEstatus-${caso.estatus}'),
                          initialValue: caso.estatus,
                          decoration: const InputDecoration(
                            labelText: 'Cambiar estatus',
                            helperText: 'Autorizar o rechazar pide verificar tu identidad',
                            border: OutlineInputBorder(),
                          ),
                          items: [
                            for (final e in estatusCaso) DropdownMenuItem(value: e, child: Text(e)),
                          ],
                          onChanged: (v) {
                            if (v != null && v != caso.estatus) _cambiarEstatus(context, caso, v);
                          },
                        ),
                        const SizedBox(height: 24),
                        Text('Historial', style: Theme.of(context).textTheme.titleMedium),
                        for (final m in caso.historial.reversed)
                          ListTile(
                            dense: true,
                            leading: Icon(Icons.circle, size: 12, color: colorEstatus(m.estatus)),
                            title: Text(m.estatus),
                            subtitle: Text('${_fecha(m.fecha)} · ${m.por}'),
                          ),
                      ],
                    ),
        );
      },
    );
  }

  Widget _dato(BuildContext context, String etiqueta, String valor) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(etiqueta, style: Theme.of(context).textTheme.labelMedium),
            Text(valor, style: Theme.of(context).textTheme.bodyLarge),
          ],
        ),
      );
}
