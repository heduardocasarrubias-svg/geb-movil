import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../app.dart';
import '../modelos/caso.dart';

/// Interfaz d) Nuevo caso (CREATE) y edición de un caso (UPDATE).
class FormularioCaso extends StatefulWidget {
  const FormularioCaso({super.key, this.idEditar});

  final String? idEditar;

  @override
  State<FormularioCaso> createState() => _FormularioCasoState();
}

class _FormularioCasoState extends State<FormularioCaso> {
  final _form = GlobalKey<FormState>();
  final _tramite = TextEditingController();
  final _motivo = TextEditingController();
  String _tipo = tiposExcepcion.first;
  String _prioridad = 'Media';
  bool _cargando = false;
  bool _guardando = false;

  bool get _editando => widget.idEditar != null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_editando && !_cargando && _tramite.text.isEmpty) {
      _cargando = true;
      Servicios.de(context).casos.caso(widget.idEditar!).first.then((c) {
        if (c == null || !mounted) return;
        setState(() {
          _tramite.text = c.folioTramite;
          _motivo.text = c.motivo;
          _tipo = c.tipo;
          _prioridad = c.prioridad;
          _cargando = false;
        });
      });
    }
  }

  @override
  void dispose() {
    _tramite.dispose();
    _motivo.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _guardando = true);
    final casos = Servicios.de(context).casos;
    final mensajero = ScaffoldMessenger.of(context);
    try {
      if (_editando) {
        await casos.actualizarDatos(widget.idEditar!,
            folioTramite: _tramite.text, tipo: _tipo, motivo: _motivo.text, prioridad: _prioridad);
        mensajero.showSnackBar(const SnackBar(content: Text('Caso actualizado')));
        if (mounted) context.pop();
      } else {
        final id = await casos.crear(
            folioTramite: _tramite.text, tipo: _tipo, motivo: _motivo.text, prioridad: _prioridad);
        mensajero.showSnackBar(const SnackBar(content: Text('Caso registrado')));
        if (mounted) context.pushReplacement('/casos/$id');
      }
    } catch (e) {
      mensajero.showSnackBar(const SnackBar(content: Text('No se pudo guardar. Revisa los datos.')));
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_editando ? 'Editar caso' : 'Nuevo caso')),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _form,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  DropdownButtonFormField<String>(
                    key: const Key('campoTipo'),
                    initialValue: _tipo,
                    decoration: const InputDecoration(
                        labelText: 'Tipo de excepción', border: OutlineInputBorder()),
                    items: [
                      for (final t in tiposExcepcion) DropdownMenuItem(value: t, child: Text(t)),
                    ],
                    onChanged: (v) => setState(() => _tipo = v ?? _tipo),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    key: const Key('campoTramite'),
                    controller: _tramite,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'Folio del trámite',
                      helperText: 'Solo el folio; sin nombre ni datos del trabajador',
                      border: OutlineInputBorder(),
                    ),
                    validator: validarFolioTramite,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    key: const Key('campoMotivo'),
                    controller: _motivo,
                    maxLines: 4,
                    maxLength: 500,
                    decoration: const InputDecoration(
                        labelText: 'Motivo de la excepción', border: OutlineInputBorder()),
                    validator: validarMotivo,
                  ),
                  const SizedBox(height: 8),
                  Text('Prioridad', style: Theme.of(context).textTheme.labelLarge),
                  const SizedBox(height: 8),
                  SegmentedButton<String>(
                    segments: [
                      for (final p in prioridades) ButtonSegment(value: p, label: Text(p)),
                    ],
                    selected: {_prioridad},
                    onSelectionChanged: (s) => setState(() => _prioridad = s.first),
                  ),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    key: const Key('botonGuardar'),
                    onPressed: _guardando ? null : _guardar,
                    icon: const Icon(Icons.save),
                    label: Text(_editando ? 'Guardar cambios' : 'Registrar caso'),
                  ),
                ],
              ),
            ),
    );
  }
}
